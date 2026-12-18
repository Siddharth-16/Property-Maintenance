"""Role selection for the web app.

The selected person is stored in a signed cookie and decides which pages are
available. Data access is restricted separately by the database login each
page uses.
"""
from functools import wraps

from django.shortcuts import redirect
from django.urls import reverse

COOKIE, SALT = "pm_role", "pm-role"

PEOPLE = {
    "tenant:ralvarez": {"role": "tenant", "name": "Rosa Alvarez", "username": "ralvarez",
                        "where": "Unit 3B, 2179 Washington Avenue"},
    "tenant:kmensah": {"role": "tenant", "name": "Kofi Mensah", "username": "kmensah",
                       "where": "Unit 5D, 2179 Washington Avenue"},
    "tenant:nhaddad": {"role": "tenant", "name": "Nadia Haddad", "username": "nhaddad",
                       "where": "Unit 2A, 1405 Walton Avenue"},
    "coordinator": {"role": "coordinator", "name": "Dana Reyes", "where": "Maintenance coordinator"},
    "technician:twalsh": {"role": "technician", "name": "Tom Walsh", "technician_id": 2,
                          "where": "Boiler technician (vendor)"},
    "technician:abaptiste": {"role": "technician", "name": "Andre Baptiste", "technician_id": 1,
                             "where": "General technician"},
}
HOME = {"tenant": "tenant_request", "coordinator": "coordinator", "technician": "technician"}
ROLE_LABEL = {"tenant": "Tenant", "coordinator": "Coordinator", "technician": "Technician"}


def current(request):
    key = request.get_signed_cookie(COOKIE, default=None, salt=SALT)
    if key in PEOPLE:
        return dict(PEOPLE[key], key=key, role_label=ROLE_LABEL[PEOPLE[key]["role"]])
    return None


def role_required(*roles):
    def deco(view):
        @wraps(view)
        def wrapper(request, *args, **kwargs):
            user = current(request)
            if user is None or user["role"] not in roles:
                return redirect(f"{reverse('home')}?next={request.path}")
            request.current_user = user
            return view(request, *args, **kwargs)
        return wrapper
    return deco


def context(request):
    return {"current_user": current(request)}
