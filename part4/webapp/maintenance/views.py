"""Views for the tenant, coordinator and technician pages.

Technician pages use a separate database connection with the technician's
restricted login. Multi-row changes run in a single transaction.
"""
from datetime import date

from django.conf import settings
from django.db import transaction
from django.db.models import Exists, OuterRef
from django.http import Http404
from django.urls import reverse
from django.shortcuts import get_object_or_404, redirect, render
from django.utils import timezone
from django.views.decorators.http import require_POST

from . import roles
from .roles import role_required

from .forms import CompleteJobForm, RepairRequestForm, WorkOrderForm
from .models import (Building, Buildingrisksummary, Failurecode, Leasetenant, Part, Repairrequest,
                     Riskscore, Technician, VColdSnap, VFlaggedBuildings, Workorder,
                     Workorderassignment, Workorderpart)

TECH_DB = "technician"
TENANT_DB = "tenant"
OPEN_WO = ["Open", "Scheduled", "In progress", "On hold"]
URGENCY_TO_PRIORITY = {"Emergency": "Emergency", "Urgent": "High", "Routine": "Normal"}


def cold_snap_tonight():
    """Tonight's forecast, or None if it has not been fetched."""
    return VColdSnap.objects.filter(forecastdate=date.today()).first()


def active_technicians():
    return Technician.objects.filter(isactive=1).order_by("trade", "lastname")


# ---------------------------------------------------------------- sign in
def home(request):
    people = [dict(v, key=k) for k, v in roles.PEOPLE.items()]
    return render(request, "maintenance/home.html", {
        "cold": cold_snap_tonight(), "next": request.GET.get("next", ""),
        "tenants": [p for p in people if p["role"] == "tenant"],
        "staff": [p for p in people if p["role"] != "tenant"]})


@require_POST
def sign_in(request):
    key = request.POST.get("who")
    if key not in roles.PEOPLE:
        return redirect("home")
    role = roles.PEOPLE[key]["role"]
    nxt = request.POST.get("next", "")
    target = nxt if nxt.startswith(f"/{role}/") else reverse(roles.HOME[role])
    response = redirect(target)
    response.set_signed_cookie(roles.COOKIE, key, salt=roles.SALT, httponly=True, samesite="Lax")
    return response


def sign_out(request):
    response = redirect("home")
    response.delete_cookie(roles.COOKIE)
    return response


# ---------------------------------------------------------------- tenant
def tenant_lease(username):
    """The tenant's active lease with its unit and building."""
    return (Leasetenant.objects.using(TENANT_DB)
            .select_related("tenantid", "leaseid__unitid__buildingid")
            .filter(tenantid__portalusername=username, leaseid__leasestatus="Active")
            .first())


@role_required("tenant")
def tenant_request(request):
    lt = tenant_lease(request.current_user["username"])
    form = RepairRequestForm(request.POST or None)
    if lt is None:
        form = None
    elif request.method == "POST" and form.is_valid():
        d = form.cleaned_data
        rr = Repairrequest.objects.using(TENANT_DB).create(
            unitid=lt.leaseid.unitid, tenantid=lt.tenantid, workorderid=None,
            channel="Portal", category=d["category"], description=d["description"],
            urgency=d["urgency"], submittedat=timezone.now(), requeststatus="Open")
        return render(request, "maintenance/tenant_done.html", {"rr": rr, "lt": lt})
    mine = (Repairrequest.objects.using(TENANT_DB).filter(tenantid=lt.tenantid).order_by("-submittedat")[:10]
            if lt else [])
    return render(request, "maintenance/tenant_request.html", {"form": form, "lt": lt, "mine": mine})


# ---------------------------------------------------------------- coordinator
@role_required("coordinator")
def coordinator(request):
    cold = cold_snap_tonight()

    # latest open requests not yet on a work order
    open_requests = (Repairrequest.objects
                     .select_related("unitid__buildingid", "tenantid")
                     .filter(requeststatus="Open", workorderid__isnull=True)
                     .order_by("-submittedat")[:50])

    # risk queue: scores from the nightly summary, open work orders checked live
    open_wo = Workorder.objects.filter(buildingid=OuterRef("buildingid"), wostatus__in=OPEN_WO)
    queue = list(Buildingrisksummary.objects
                 .filter(risklevel__in=["High", "Medium"])
                 .annotate(has_open_wo=Exists(open_wo))
                 .filter(has_open_wo=False)
                 .order_by("-failureprobability"))
    if cold and cold.iscoldsnap:          # High-risk buildings first
        queue.sort(key=lambda b: b.risklevel != "High")
    flags = {f.buildingid: f for f in VFlaggedBuildings.objects.filter(
        buildingid__in=[b.buildingid_id for b in queue])}
    for b in queue:
        b.flag = flags.get(b.buildingid_id)

    return render(request, "maintenance/coordinator.html",
                  {"cold": cold, "open_requests": open_requests, "queue": queue})


@role_required("coordinator")
def mark_duplicate(request, request_id):
    if request.method == "POST":
        Repairrequest.objects.filter(pk=request_id, requeststatus="Open",
                                     workorderid__isnull=True).update(requeststatus="Duplicate")
    return redirect("coordinator")


@role_required("coordinator")
def workorder_from_requests(request):
    """Create one work order for the selected requests of a building."""
    ids = [int(i) for i in request.POST.getlist("request_ids") or request.GET.getlist("request_ids")]
    requests_ = list(Repairrequest.objects.select_related("unitid__buildingid")
                     .filter(pk__in=ids, requeststatus="Open", workorderid__isnull=True))
    if not requests_:
        return redirect("coordinator")
    buildings = {r.unitid.buildingid_id for r in requests_}
    error = None if len(buildings) == 1 else "Select requests from one building only."
    building = requests_[0].unitid.buildingid
    units = {r.unitid_id for r in requests_}
    urg = min(requests_, key=lambda r: ["Emergency", "Urgent", "Routine"].index(r.urgency)).urgency
    initial = {"priority": URGENCY_TO_PRIORITY[urg],
               "problem_summary": "; ".join(sorted({r.category for r in requests_}))
                                  + f" - {len(requests_)} tenant request(s)"}
    form = WorkOrderForm(request.POST if "create" in request.POST else None,
                         initial=initial, technicians=active_technicians())

    if "create" in request.POST and form.is_valid() and not error:
        d, now = form.cleaned_data, timezone.now()
        with transaction.atomic():
            wo = Workorder.objects.create(
                buildingid=building, unitid_id=units.pop() if len(units) == 1 else None,
                origin="Repair request", createdbystaffid_id=settings.COORDINATOR_STAFF_ID,
                worktype="Corrective", priority=d["priority"], wostatus="Scheduled",
                problemsummary=d["problem_summary"], createdat=now)
            Repairrequest.objects.filter(pk__in=[r.pk for r in requests_]).update(workorderid=wo)
            Workorderassignment.objects.create(workorderid=wo, technicianid_id=d["technician"],
                                               assignmentrole="Lead", assignedat=now, hoursworked=0)
        return render(request, "maintenance/workorder_done.html", {"wo": wo, "n": len(requests_)})

    return render(request, "maintenance/workorder_new.html",
                  {"form": form, "requests": requests_, "building": building, "error": error})


def latest_flag(building_id):
    return (VFlaggedBuildings.objects.filter(buildingid=building_id)
            .order_by("-scoredate").first())


@role_required("coordinator")
def building(request, building_id):
    b = get_object_or_404(Building, pk=building_id)
    flag = latest_flag(building_id)
    score = Riskscore.objects.filter(pk=flag.riskscoreid).first() if flag else None
    open_requests = (Repairrequest.objects.select_related("unitid", "tenantid")
                     .filter(unitid__buildingid=b, requeststatus="Open").order_by("-submittedat"))
    history = (Workorder.objects.filter(buildingid=b)
               .order_by("-createdat")[:10])
    has_open_wo = Workorder.objects.filter(buildingid=b, wostatus__in=OPEN_WO).exists()
    return render(request, "maintenance/building.html", {
        "b": b, "flag": flag, "score": score, "open_requests": open_requests,
        "history": history, "has_open_wo": has_open_wo, "cold": cold_snap_tonight()})


@role_required("coordinator")
def predictive_workorder(request, risk_score_id):
    """Create an inspection work order linked to a risk score."""
    flag = VFlaggedBuildings.objects.filter(riskscoreid=risk_score_id).first()
    if flag is None:
        raise Http404("No score of the active model with this id.")
    score = Riskscore.objects.select_related("buildingid").get(pk=risk_score_id)
    b, cold = score.buildingid, cold_snap_tonight()
    has_open_wo = Workorder.objects.filter(buildingid=b, wostatus__in=OPEN_WO).exists()
    initial = {"priority": "High" if cold and cold.iscoldsnap else "Normal",
               "problem_summary": f"Predictive boiler inspection - heat-violation risk "
                                  f"{flag.failureprobability} ({flag.risklevel})"}
    form = WorkOrderForm(request.POST or None, initial=initial, technicians=active_technicians())

    if request.method == "POST" and form.is_valid():
        d, now = form.cleaned_data, timezone.now()
        with transaction.atomic():
            # re-check inside the transaction
            if Workorder.objects.filter(buildingid=b, wostatus__in=OPEN_WO).exists():
                return redirect("building", building_id=b.pk)
            wo = Workorder.objects.create(
                buildingid=b, origin="Predictive", riskscoreid=score,
                createdbystaffid_id=settings.COORDINATOR_STAFF_ID, worktype="Inspection",
                priority=d["priority"], wostatus="Scheduled",
                problemsummary=d["problem_summary"], createdat=now)
            Workorderassignment.objects.create(workorderid=wo, technicianid_id=d["technician"],
                                               assignmentrole="Lead", assignedat=now, hoursworked=0)
        return render(request, "maintenance/workorder_done.html", {"wo": wo, "n": 0})

    return render(request, "maintenance/predictive_new.html", {
        "form": form, "b": b, "flag": flag, "score": score, "cold": cold, "has_open_wo": has_open_wo})


# ---------------------------------------------------------------- technician
@role_required("technician")
def technician_jobs(request):
    jobs = (Workorderassignment.objects.using(TECH_DB)
            .select_related("workorderid__buildingid", "workorderid__unitid")
            .filter(technicianid=request.current_user["technician_id"], workorderid__wostatus__in=OPEN_WO)
            .order_by("workorderid__createdat"))
    me = Technician.objects.using(TECH_DB).filter(pk=request.current_user["technician_id"]).first()
    done = (Workorderassignment.objects.using(TECH_DB).select_related("workorderid__buildingid")
            .filter(technicianid=request.current_user["technician_id"], workorderid__wostatus="Completed")
            .order_by("-workorderid__completedat")[:5])
    return render(request, "maintenance/technician.html", {"jobs": jobs, "me": me, "done": done})


@role_required("technician")
def technician_job(request, work_order_id):
    assigned = (Workorderassignment.objects.using(TECH_DB)
                .select_related("workorderid__buildingid", "workorderid__unitid")
                .filter(technicianid=request.current_user["technician_id"], workorderid=work_order_id).first())
    if assigned is None:
        raise Http404("This work order is not assigned to you.")
    wo = assigned.workorderid
    parts = list(Part.objects.using(TECH_DB).order_by("partnumber"))
    form = CompleteJobForm(request.POST or None, parts=parts,
                           failure_codes=Failurecode.objects.using(TECH_DB).order_by("failurecode"))

    if request.method == "POST" and wo.wostatus in OPEN_WO and form.is_valid():
        d, cost = form.cleaned_data, {p.partid: p.unitcost for p in parts}
        with transaction.atomic(using=TECH_DB):
            for part_id, qty in form.parts_used():
                Workorderpart.objects.using(TECH_DB).create(
                    workorderid=wo, partid_id=part_id, quantity=qty, unitcostatuse=cost[part_id])
            # update only the columns the technician login may change;
            # the database trigger closes the linked requests
            Workorder.objects.using(TECH_DB).filter(pk=wo.pk, wostatus__in=OPEN_WO).update(
                wostatus="Completed", completedat=timezone.now(),
                failurecode_id=d["failure_code"] or None, resolutionnotes=d["resolution_notes"])
        return redirect("technician")

    used = Workorderpart.objects.using(TECH_DB).select_related("partid").filter(workorderid=wo)
    return render(request, "maintenance/technician_job.html", {"wo": wo, "form": form, "used": used})
