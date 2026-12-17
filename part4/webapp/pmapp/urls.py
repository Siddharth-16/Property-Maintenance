from django.urls import include, path

urlpatterns = [
    path("", include("maintenance.urls")),
]
