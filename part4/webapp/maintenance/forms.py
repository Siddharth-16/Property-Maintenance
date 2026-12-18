from django import forms

# choices match the ENUM columns in the schema
CATEGORIES = ["No heat", "No hot water", "Low heat", "Leak", "Other"]
URGENCIES = ["Emergency", "Urgent", "Routine"]
PRIORITIES = ["Emergency", "High", "Normal", "Low"]


def _choices(values):
    return [(v, v) for v in values]


class RepairRequestForm(forms.Form):
    category = forms.ChoiceField(choices=_choices(CATEGORIES))
    urgency = forms.ChoiceField(choices=_choices(URGENCIES), initial="Urgent")
    description = forms.CharField(widget=forms.Textarea(attrs={"rows": 4, "placeholder": "Describe the problem"}))


class WorkOrderForm(forms.Form):
    priority = forms.ChoiceField(choices=_choices(PRIORITIES))
    problem_summary = forms.CharField(max_length=255)
    technician = forms.TypedChoiceField(coerce=int, label="Assign technician")

    def __init__(self, *args, technicians=(), **kwargs):
        super().__init__(*args, **kwargs)
        self.fields["technician"].choices = [
            (t.technicianid, f"{t.firstname} {t.lastname} ({t.trade})") for t in technicians]


class CompleteJobForm(forms.Form):
    failure_code = forms.ChoiceField(required=False, label="Failure found")
    resolution_notes = forms.CharField(widget=forms.Textarea(attrs={"rows": 3}))
    part_1 = forms.TypedChoiceField(coerce=int, required=False, empty_value=None, label="Part used")
    qty_1 = forms.IntegerField(min_value=1, required=False, label="Qty")
    part_2 = forms.TypedChoiceField(coerce=int, required=False, empty_value=None, label="Part used")
    qty_2 = forms.IntegerField(min_value=1, required=False, label="Qty")

    def __init__(self, *args, failure_codes=(), parts=(), **kwargs):
        super().__init__(*args, **kwargs)
        self.fields["failure_code"].choices = [("", "None / not a failure")] + [
            (f.failurecode, f"{f.failurecode} - {f.description}") for f in failure_codes]
        part_choices = [("", "-")] + [(p.partid, f"{p.partnumber} - {p.partdescription}") for p in parts]
        self.fields["part_1"].choices = part_choices
        self.fields["part_2"].choices = part_choices

    def parts_used(self):
        """[(part_id, qty)] for the filled-in part rows."""
        out = {}
        for i in (1, 2):
            pid, qty = self.cleaned_data.get(f"part_{i}"), self.cleaned_data.get(f"qty_{i}")
            if pid:
                out[pid] = out.get(pid, 0) + (qty or 1)
        return list(out.items())
