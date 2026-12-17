"""
Part IV, step 5 - evidence for the query and ORM optimizations.

Runs the queries behind the main pages twice: written the naive ORM way, and
the way the app runs them. For each it counts the SQL statements sent to
MySQL and times them (median of several runs, network included), then shows
the optimized SQL and MySQL's plan for it.

    python manage.py query_report            # summary table + plans
    python manage.py query_report --repeat 7
"""
import statistics
import time

from django.conf import settings
from django.core.management.base import BaseCommand
from django.db import connections
from django.db.models import Exists, OuterRef
from django.test.utils import CaptureQueriesContext

from maintenance.models import (Buildingrisksummary, Repairrequest, VFlaggedBuildings, Workorder,
                                Workorderassignment)

OPEN_WO = ["Open", "Scheduled", "In progress", "On hold"]
TECH = "technician"


# --- 1. Coordinator: latest 50 open requests with building and unit (index P5)
def requests_naive():
    rows = Repairrequest.objects.filter(requeststatus="Open", workorderid__isnull=True) \
                                .order_by("-submittedat")[:50]
    return [(r.requestid, r.unitid.buildingid.streetaddress, r.unitid.unitnumber) for r in rows]


def requests_qs():
    return (Repairrequest.objects.select_related("unitid__buildingid")
            .filter(requeststatus="Open", workorderid__isnull=True).order_by("-submittedat")[:50])


def requests_optimized():
    return [(r.requestid, r.unitid.buildingid.streetaddress, r.unitid.unitnumber) for r in requests_qs()]


# --- 2. Technician: my open jobs with building and unit (connection app_technician)
def jobs_naive():
    rows = Workorderassignment.objects.using(TECH).filter(
        technicianid=settings.TECHNICIAN_ID, workorderid__wostatus__in=OPEN_WO)
    out = []
    for a in rows:
        wo = a.workorderid
        out.append((wo.workorderid, wo.buildingid.streetaddress, wo.unitid.unitnumber if wo.unitid_id else None))
    return out


def jobs_qs():
    return (Workorderassignment.objects.using(TECH)
            .select_related("workorderid__buildingid", "workorderid__unitid")
            .filter(technicianid=settings.TECHNICIAN_ID, workorderid__wostatus__in=OPEN_WO))


def jobs_optimized():
    out = []
    for a in jobs_qs():
        wo = a.workorderid
        out.append((wo.workorderid, wo.buildingid.streetaddress, wo.unitid.unitnumber if wo.unitid_id else None))
    return out


# --- 3. Risk queue: flagged buildings without an open work order (rule BR5)
def queue_naive():
    rows = Buildingrisksummary.objects.filter(risklevel__in=["High", "Medium"]).order_by("-failureprobability")
    return [b.buildingid_id for b in rows
            if not Workorder.objects.filter(buildingid=b.buildingid_id, wostatus__in=OPEN_WO).exists()]


def queue_qs():
    open_wo = Workorder.objects.filter(buildingid=OuterRef("buildingid"), wostatus__in=OPEN_WO)
    return (Buildingrisksummary.objects.filter(risklevel__in=["High", "Medium"])
            .annotate(has_open_wo=Exists(open_wo)).filter(has_open_wo=False)
            .order_by("-failureprobability"))


def queue_optimized():
    return [b.buildingid_id for b in queue_qs()]


# --- 4. Denormalization: the queue's counts read from BuildingRiskSummary (P6)
#        versus computed live from the base tables each time the page opens
LIVE_SQL = """
SELECT f.BuildingID, f.FailureProbability, f.RiskLevel,
       (SELECT COUNT(*) FROM CityViolation v
         WHERE v.BuildingID = f.BuildingID AND v.ViolationStatus = 'Open' AND v.ViolationClass = 'C'),
       (SELECT COUNT(*) FROM RepairRequest r JOIN Unit u ON u.UnitID = r.UnitID
         WHERE u.BuildingID = f.BuildingID AND r.RequestStatus = 'Open'),
       (SELECT COUNT(*) FROM WorkOrder w
         WHERE w.BuildingID = f.BuildingID AND w.WOStatus IN ('Open','Scheduled','In progress','On hold'))
FROM v_flagged_buildings f
WHERE f.RiskLevel IN ('High', 'Medium')
ORDER BY f.FailureProbability DESC"""


def summary_live():
    with connections["default"].cursor() as cur:
        cur.execute(LIVE_SQL)
        return cur.fetchall()


def summary_table():
    return list(Buildingrisksummary.objects.filter(risklevel__in=["High", "Medium"])
                .order_by("-failureprobability")
                .values_list("buildingid", "failureprobability", "risklevel", "openclasscviolations",
                             "openrepairrequests", "openworkorders"))


# --- 5. Building page: last 10 work orders of one building (index P2)
def history_qs(building_id):
    return Workorder.objects.filter(buildingid=building_id).order_by("-createdat")[:10]


CASES = [
    ("Coordinator: 50 open requests", "default",
     ("naive: no select_related", requests_naive), ("app: select_related (JOIN)", requests_optimized)),
    ("Technician: my open jobs", TECH,
     ("naive: no select_related", jobs_naive), ("app: select_related (JOIN)", jobs_optimized)),
    ("Risk queue: no open work order", "default",
     ("naive: one EXISTS query per building", queue_naive), ("app: Exists() subquery", queue_optimized)),
    ("Risk queue counts", "default",
     ("live: counted from base tables", summary_live), ("app: BuildingRiskSummary", summary_table)),
]


def measure(alias, fn, repeat):
    conn = connections[alias]
    with CaptureQueriesContext(conn) as ctx:
        rows = fn()
    n = len(ctx.captured_queries)
    times = []
    for _ in range(repeat):
        t = time.perf_counter()
        fn()
        times.append((time.perf_counter() - t) * 1000)
    return n, statistics.median(times), len(rows)


def explain(qs):
    try:
        return qs.explain(format="tree")
    except Exception:          # older servers: classic table format
        return qs.explain()


class Command(BaseCommand):
    help = "Query counts, timings and plans for the main pages (Part IV step 5)."

    def add_arguments(self, parser):
        parser.add_argument("--repeat", type=int, default=5)

    def handle(self, *args, **opts):
        r = opts["repeat"]
        out = self.stdout.write
        out(f"Database: {connections['default'].settings_dict['HOST']} / {connections['default'].settings_dict['NAME']}")
        out(f"Logins: default = {connections['default'].settings_dict['USER']}, "
            f"technician = {connections[TECH].settings_dict['USER']}   (median of {r} runs, network included)\n")
        out(f"{'Page / query':<34}{'Version':<40}{'rows':>6}{'queries':>9}{'ms':>9}")
        out("-" * 98)
        for title, alias, (n1, f1), (n2, f2) in CASES:
            for name, fn in ((n1, f1), (n2, f2)):
                q, ms, rows = measure(alias, fn, r)
                out(f"{title:<34}{name:<40}{rows:>6}{q:>9}{ms:>9.1f}")
                title = ""
        out("")

        bid = (Workorder.objects.order_by().values_list("buildingid", flat=True).first())
        plans = [
            ("Coordinator open requests (index P5 ix_rr_status_submitted)", requests_qs()),
            ("Technician jobs (connection app_technician)", jobs_qs()),
            ("Risk queue with Exists() (index P2 ix_wo_building_created)", queue_qs()),
            (f"Building page history, BuildingID {bid} (index P2 ix_wo_building_created)", history_qs(bid)),
        ]
        for title, qs in plans:
            out("=" * 98)
            out(title)
            out("-- SQL generated by the ORM:")
            out(str(qs.query))
            out("-- MySQL plan:")
            out(explain(qs))
            out("")
