"""
Demo sign-in: choose a role, no password.

This is a convenience for trying the app as each actor; it is not security.
The chosen role is kept in a signed browser cookie (no Django auth or session
tables, so pm_ods stays unchanged) and decides which pages a visitor sees.
What each page may do to the data is enforced by its database login
(app_coordinator, app_technician), as designed in Parts III and IV.
"""
from functools import wraps

from django.shortcuts import redirect
from django.urls import reverse

COOKIE, SALT = "pm_demo_role", "pm-demo-role"

# demo identities: Staff 1, Technician 2, and the tenants of 11_part4_demo_data.sql
PEOPLE = {
    "tenant:ralvarez": {"role": "tenant", "name": "Rosa Alvarez", "username": "ralvarez",
                        "where": "unit 3B, 2179 Washington Avenue"},
    "tenant:kmensah": {"role": "tenant", "name": "Kofi Mensah", "username": "kmensah",
                       "where": "unit 5D, 2179 Washington Avenue"},
    "tenant:nhaddad": {"role": "tenant", "name": "Nadia Haddad", "username": "nhaddad",
                       "where": "unit 2A, 1405 Walton Avenue"},
    "coordinator": {"role": "coordinator", "name": "Dana Reyes", "where": "property-management office"},
    "technician": {"role": "technician", "name": "Tom Walsh", "where": "boiler technician, in-house"},
}
HOME = {"tenant": "tenant_request", "coordinator": "coordinator", "technician": "technician"}
ROLE_LABEL = {"tenant": "Tenant", "coordinator": "Coordinator", "technician": "Technician"}


def current(request):
    """The signed-in demo person (dict with key, role, name ...) or None."""
    key = request.get_signed_cookie(COOKIE, default=None, salt=SALT)
    if key in PEOPLE:
        return dict(PEOPLE[key], key=key, role_label=ROLE_LABEL[PEOPLE[key]["role"]])
    return None


def role_required(*roles):
    """Send visitors without one of these roles to the demo sign-in page."""
    def deco(view):
        @wraps(view)
        def wrapper(request, *args, **kwargs):
            who = current(request)
            if who is None or who["role"] not in roles:
                return redirect(f"{reverse('home')}?next={request.path}")
            request.demo_user = who
            return view(request, *args, **kwargs)
        return wrapper
    return deco


def context(request):
    """Template context processor: who is signed in, for the navigation bar."""
    return {"demo_user": current(request)}
