from django.urls import path

from . import views

urlpatterns = [
    path("", views.home, name="home"),                      # demo sign-in
    path("signin/", views.sign_in, name="sign_in"),
    path("signout/", views.sign_out, name="sign_out"),
    # UC1
    path("tenant/request/", views.tenant_request, name="tenant_request"),
    # UC2 and UC4
    path("coordinator/", views.coordinator, name="coordinator"),
    path("coordinator/request/<int:request_id>/duplicate/", views.mark_duplicate, name="mark_duplicate"),
    path("coordinator/workorder/new/", views.workorder_from_requests, name="workorder_new"),
    path("coordinator/building/<int:building_id>/", views.building, name="building"),
    path("coordinator/predictive/<int:risk_score_id>/", views.predictive_workorder, name="predictive_new"),
    # UC5
    path("technician/", views.technician_jobs, name="technician"),
    path("technician/job/<int:work_order_id>/", views.technician_job, name="technician_job"),
]
