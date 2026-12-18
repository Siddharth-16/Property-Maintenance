# Part IV – Use cases, process and application design

Property-maintenance company in New York City, database `pm_ods` on Amazon RDS.
This document answers steps 1 and 2 of the Part IV specification. The process
diagram is `pm_workflow.bpmn` (BPMN 2.0; it opens in bpmn.io or Camunda Modeler),
and `pm_workflow.png` is an export of it.

## 1. Actors

| Actor | Type | Role in the workflow | Database login (Part III role) |
|---|---|---|---|
| Tenant | Person | Reports a heat or hot-water problem in their apartment | Through the portal page; the app writes the request |
| Coordinator | Person (staff) | Turns requests into work orders, reviews the risk queue, creates predictive work orders, assigns technicians | `app_coordinator` (pm_coordinator) |
| Technician | Person (in-house or vendor) | Does the job and records the result | `app_technician` (pm_technician) |
| Scoring job | System, scheduled | Refreshes outside data, retrains the model when the data changed, writes risk scores | `etl_loader` (pm_etl) and `ml_job` (pm_analyst) |
| NYC Open Data, NOAA, National Weather Service | External systems | Publish the violations, complaints, building data, weather history and forecast | — |

## 2. Use cases

| ID | Use case | Primary actor | Trigger | Main steps | Reads | Writes |
|---|---|---|---|---|---|---|
| UC1 | Submit repair request | Tenant | A problem in the apartment | Choose the unit and category, describe the problem, set urgency, submit | Tenant, Unit, Lease | RepairRequest (Open) |
| UC2 | Create work order from requests | Coordinator | Open requests in the triage list | Review open requests; mark duplicates; group the rest by building into one work order; assign a technician | RepairRequest, Unit, Technician | WorkOrder (Origin = Repair request), RepairRequest.WorkOrderID, WorkOrderAssignment |
| UC3 | Refresh outside data and risk scores | Scoring job | Every night at 02:00 | Fetch the forecast; download the city datasets; compare fingerprints; if training data changed, rebuild the lake, retrain, register a new model version and write scores; refresh the dashboard summary | DataSource, Building | WeatherForecast, DataSource, PredictionModel, RiskScore, BuildingRiskSummary; S3 lake |
| UC4 | Plan preventive inspections | Coordinator | Every morning | Review the risk queue; on a cold-snap night High-risk buildings go first; create a predictive work order for a building with no open work order; assign a technician | BuildingRiskSummary, v_flagged_buildings, v_cold_snap, RiskScore (reasons), WorkOrder | WorkOrder (Origin = Predictive, with RiskScoreID), WorkOrderAssignment |
| UC5 | Complete a work order | Technician | Assigned job | See my jobs; record parts used, failure code and notes; mark completed | WorkOrderAssignment, WorkOrder, Building, Part, FailureCode | WorkOrderPart, WorkOrder (status, completion); the trigger closes the linked requests and moves the PM due date |

Scope is limited to these five use cases. Owners, vendors' billing and the
insurance workflow of Part III are outside it.

## 3. Process, workflow and business rules

**Process (what must happen).** Three processes run in the business:
a reported problem must be fixed; a building likely to lose heat must be
inspected before it fails; and the measure of that risk must stay current as
the city publishes new data.

**Workflow (how we chose to run them).** Tenants report through a portal page.
Coordinators work from two queues on one page: open requests (oldest first)
and the risk queue (highest score first). Each role has its own page and its
own database login. The scoring job runs at night, outside the app, so
nobody waits for it; the app only reads what it wrote. That asynchronous link
is one table, RiskScore, plus the summary built from it.

**Business rules.**

| ID | Rule | Where it is enforced |
|---|---|---|
| BR1 | A building is High risk when its score is at or above the active model's threshold, Medium at half of it | View `v_flagged_buildings` (Part II) and the summary procedure |
| BR2 | Cold snap: when tonight's forecast low is under 40 °F, High-risk buildings go to the top of the queue and new predictive work orders default to High priority | View `v_cold_snap` (Part IV) and the coordinator page |
| BR3 | The model never creates work; a coordinator decides every predictive work order | Workflow (only the coordinator page creates work orders; `ml_job` cannot write WorkOrder) |
| BR4 | A predictive work order carries the RiskScoreID that triggered it | CHECK `chk_wo_origin` (Part III) |
| BR5 | No second predictive work order for a building that already has an open one | Coordinator page (live check on WorkOrder) |
| BR6 | A work order has a completion time exactly when it is Completed | CHECK `chk_wo_completed` (Part III) |
| BR7 | Completing a work order closes its open requests and moves the PM due date | Trigger `trg_workorder_completed` (Part III) |
| BR8 | A technician can change only status, completion time, failure code and notes | Column grants of `pm_technician` (Part III) |
| BR9 | Retrain only when a training dataset changed; each retrain is a new model version and old scores are kept | Pipeline + `DataSource.LastFileSha256` (Part IV) |

## 4. Application design

### 4.1 Components

- **Web application** (Django, ORM over the existing schema, models generated
  with `inspectdb` and `managed = False`). Runs locally and connects to RDS.
- **Data-driven module** (`part4/pipeline`, Python, scheduled with cron). Reuses
  the Part II lake builder and the Part III model.
- **Database** `pm_ods` on RDS (Parts II–IV) and the S3 data lake (Part II).

### 4.2 Pages

| Page | Use case | Login | Reads | Transaction |
|---|---|---|---|---|
| `/tenant/request/` | UC1 | app_coordinator | Tenant, Unit, active Lease; the tenant's own requests | INSERT RepairRequest |
| `/coordinator/` – open requests and risk queue | UC2, UC4 | app_coordinator | RepairRequest (index P5), BuildingRiskSummary, v_cold_snap, open WorkOrder per building (index P2) | — |
| `/coordinator/workorder/new/` – from selected requests | UC2 | app_coordinator | RepairRequest, Technician | One atomic transaction: INSERT WorkOrder, UPDATE RepairRequest.WorkOrderID, INSERT WorkOrderAssignment |
| `/coordinator/building/<id>/` | UC4 | app_coordinator | Building, latest RiskScore with Explanation, open requests, work order history (index P2) | — |
| `/coordinator/predictive/<riskscore id>/` | UC4 | app_coordinator | RiskScore, v_cold_snap, Technician | One atomic transaction: INSERT WorkOrder (Predictive, RiskScoreID), INSERT WorkOrderAssignment |
| `/technician/` and `/technician/job/<id>/` | UC5 | app_technician | WorkOrderAssignment, WorkOrder, Building, Part, FailureCode | One atomic transaction: INSERT WorkOrderPart rows, UPDATE WorkOrder to Completed (fires the trigger) |

The technician pages use a second Django database connection that logs in as
`app_technician`, so the Part III column grants hold inside the app too. The tenant
portal writes through the coordinator connection: tenant logins are outside
the scope of this project.

**Demo sign-in.** The start page lets a visitor choose who they are: one of
three demo tenants, the coordinator or the technician, with no password. The
choice is kept in a signed browser cookie (no Django auth or session tables,
so `pm_ods` is unchanged) and decides which pages the visitor sees; a page of
another role sends them back to the start page. It is a convenience for trying
the app as each actor, not security: what each page may do to the data is
enforced by its database login. Real sign-in (Django auth with one group per
role, and a tenant service login) is the designed next step.

**Service logins.** The app's database logins are service accounts named for
the role they serve, not for a person. Part III created them as `dreyes` and
`twalsh`; Part IV renamed them `app_coordinator` and `app_technician`
(`12_service_logins.sql`, `RENAME USER`), which keeps their passwords, roles
and grants. People never see these credentials: the app holds them in its
server settings and picks the connection by page.

The dashboard summary is rebuilt at night, so the risk queue takes the score
from `BuildingRiskSummary` but checks open work orders live (BR5). A work order
created during the day removes its building from the queue at once.

### 4.3 Data-driven module (UC3)

| Step | Script | Login |
|---|---|---|
| 1. Fetch the NWS forecast, store it in WeatherForecast and in `raw/nws/forecast/` | `fetch_forecast.py` | etl_loader |
| 2. Download the six datasets | `fetch_open_data.py` | — |
| 3. Compare each file's SHA-256 with `DataSource.LastFileSha256` | `run_pipeline.py` | etl_loader |
| 4. If a training dataset changed: `build_lake.py <downloads> <lake> <date>` | Part II script | — |
| 5. Retrain: `heat_risk_model.py --write-db --version <next>` | Part III script | ml_job |
| 6. Store the new fingerprints and LastLoadedAt (only after step 5 succeeded) | `run_pipeline.py` | etl_loader |
| 7. `CALL sp_refresh_building_risk_summary()` | `run_pipeline.py` | ml_job |

The job runs at 02:00 from cron. The Part III event `ev_nightly_refresh_building_risk`
still runs at 02:30 as a backup refresh. Because step 6 runs last, a failed
night leaves the old fingerprints in place and the next run retries.

### 4.4 Internal and external data

| | Internal (runs the business) | External (measures the risk) |
|---|---|---|
| What | Tenants, leases, requests, work orders, technicians, parts | HPD violations and complaints, PLUTO, DOB boilers, NOAA weather, NWS forecast |
| Where | RDS tables written by the app | S3 lake (raw → cleaned → curated) |
| Who writes | Tenants, coordinators, technicians | The scoring job |
| Link | — | RiskScore and WeatherForecast, written by the job and read by the app |

The BPMN diagram shows this split with its two data stores. The S3 data lake
is connected only to the scoring job's tasks. The pm_ods database is connected
to the tenant, coordinator and technician tasks, and to the scoring job only
where it writes its two outputs: the forecast and the risk scores.

The model is trained only on external data. The business's own requests are
shown next to the score on the building page but are not model inputs.
