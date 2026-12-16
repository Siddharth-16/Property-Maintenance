# This is an auto-generated Django model module.
# You'll have to do the following manually to clean this up:
#   * Rearrange models' order
#   * Make sure each model has one field with primary_key=True
#   * Make sure each ForeignKey and OneToOneField has `on_delete` set to the desired behavior
#   * Remove `managed = False` lines if you wish to allow Django to create, modify, and delete the table
# Feel free to rename the models, but don't rename db_table values or field names.
from django.db import models


class Building(models.Model):
    buildingid = models.AutoField(db_column='BuildingID', primary_key=True)  # Field name made lowercase.
    bbl = models.CharField(db_column='BBL', unique=True, max_length=10, db_comment='NYC borough-block-lot; join key to NYC open data (H5)')  # Field name made lowercase.
    bin = models.CharField(db_column='BIN', unique=True, max_length=7, db_comment='NYC building identification number; join key (H5)')  # Field name made lowercase.
    ownerid = models.ForeignKey('Owner', models.DO_NOTHING, db_column='OwnerID')  # Field name made lowercase.
    superintendentid = models.ForeignKey('Staff', models.DO_NOTHING, db_column='SuperintendentID', blank=True, null=True)  # Field name made lowercase.
    buildingname = models.CharField(db_column='BuildingName', max_length=150, blank=True, null=True)  # Field name made lowercase.
    streetaddress = models.CharField(db_column='StreetAddress', max_length=200)  # Field name made lowercase.
    zipcode = models.CharField(db_column='ZipCode', max_length=5)  # Field name made lowercase.
    yearbuilt = models.PositiveSmallIntegerField(db_column='YearBuilt')  # Field name made lowercase.
    numfloors = models.PositiveIntegerField(db_column='NumFloors')  # Field name made lowercase.
    heatingfuel = models.CharField(db_column='HeatingFuel', max_length=9)  # Field name made lowercase.
    latitude = models.DecimalField(db_column='Latitude', max_digits=9, decimal_places=6)  # Field name made lowercase.
    longitude = models.DecimalField(db_column='Longitude', max_digits=9, decimal_places=6)  # Field name made lowercase.
    managedsince = models.DateField(db_column='ManagedSince')  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'Building'


class Buildingrisksummary(models.Model):
    buildingid = models.OneToOneField(Building, models.DO_NOTHING, db_column='BuildingID', primary_key=True)  # Field name made lowercase.
    streetaddress = models.CharField(db_column='StreetAddress', max_length=200)  # Field name made lowercase.
    latestscoredate = models.DateField(db_column='LatestScoreDate', blank=True, null=True)  # Field name made lowercase.
    failureprobability = models.DecimalField(db_column='FailureProbability', max_digits=5, decimal_places=4, blank=True, null=True)  # Field name made lowercase.
    risklevel = models.CharField(db_column='RiskLevel', max_length=6, blank=True, null=True)  # Field name made lowercase.
    openworkorders = models.PositiveIntegerField(db_column='OpenWorkOrders')  # Field name made lowercase.
    openclasscviolations = models.PositiveIntegerField(db_column='OpenClassCViolations')  # Field name made lowercase.
    openrepairrequests = models.PositiveIntegerField(db_column='OpenRepairRequests')  # Field name made lowercase.
    refreshedat = models.DateTimeField(db_column='RefreshedAt')  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'BuildingRiskSummary'
        db_table_comment = 'P6: materialized copy of the portfolio dashboard, rebuilt nightly'


class Cityviolation(models.Model):
    violationid = models.AutoField(db_column='ViolationID', primary_key=True)  # Field name made lowercase.
    agency = models.CharField(db_column='Agency', max_length=3)  # Field name made lowercase.
    externalviolationid = models.CharField(db_column='ExternalViolationID', max_length=30)  # Field name made lowercase.
    buildingid = models.ForeignKey('Building', models.DO_NOTHING, db_column='BuildingID')  # Field name made lowercase.
    unitid = models.ForeignKey('Unit', models.DO_NOTHING, db_column='UnitID', related_name='cityviolation_unitid_set', blank=True, null=True)  # Field name made lowercase.
    violationclass = models.CharField(db_column='ViolationClass', max_length=1)  # Field name made lowercase.
    violationdescription = models.TextField(db_column='ViolationDescription')  # Field name made lowercase.
    inspectiondate = models.DateField(db_column='InspectionDate')  # Field name made lowercase.
    correctbydate = models.DateField(db_column='CorrectByDate', blank=True, null=True)  # Field name made lowercase.
    violationstatus = models.CharField(db_column='ViolationStatus', max_length=9)  # Field name made lowercase.
    datasourceid = models.ForeignKey('Datasource', models.DO_NOTHING, db_column='DataSourceID')  # Field name made lowercase.
    loadedat = models.DateTimeField(db_column='LoadedAt')  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'CityViolation'
        unique_together = (('agency', 'externalviolationid'),)


class Datasource(models.Model):
    datasourceid = models.SmallAutoField(db_column='DataSourceID', primary_key=True)  # Field name made lowercase.
    sourcename = models.CharField(db_column='SourceName', unique=True, max_length=120)  # Field name made lowercase.
    publisher = models.CharField(db_column='Publisher', max_length=120)  # Field name made lowercase.
    sourceurl = models.CharField(db_column='SourceURL', max_length=500)  # Field name made lowercase.
    dataformat = models.CharField(db_column='DataFormat', max_length=7)  # Field name made lowercase.
    structuretype = models.CharField(db_column='StructureType', max_length=15)  # Field name made lowercase.
    lakepath = models.CharField(db_column='LakePath', max_length=500, db_comment='e.g. s3://<bucket>/raw/nyc_open_data/hpd_violations/')  # Field name made lowercase.
    refreshfrequency = models.CharField(db_column='RefreshFrequency', max_length=9)  # Field name made lowercase.
    joinkey = models.CharField(db_column='JoinKey', max_length=60, blank=True, null=True, db_comment='column that links it to the ODS, e.g. BBL')  # Field name made lowercase.
    dataowner = models.CharField(db_column='DataOwner', max_length=120, blank=True, null=True, db_comment='person accountable for the dataset')  # Field name made lowercase.
    lastloadedat = models.DateTimeField(db_column='LastLoadedAt', blank=True, null=True)  # Field name made lowercase.
    lastfilesha256 = models.CharField(db_column='LastFileSha256', max_length=64, blank=True, null=True)  # Part 4: change detection

    class Meta:
        managed = False
        db_table = 'DataSource'


class Document(models.Model):
    documentid = models.BigAutoField(db_column='DocumentID', primary_key=True)  # Field name made lowercase.
    doctype = models.CharField(db_column='DocType', max_length=17)  # Field name made lowercase.
    storageuri = models.CharField(db_column='StorageURI', unique=True, max_length=500)  # Field name made lowercase.
    contenttype = models.CharField(db_column='ContentType', max_length=100, db_comment='MIME type, e.g. application/pdf')  # Field name made lowercase.
    sizebytes = models.PositiveBigIntegerField(db_column='SizeBytes')  # Field name made lowercase.
    sha256 = models.CharField(db_column='Sha256', max_length=64, db_comment='fingerprint of the file in the lake')  # Field name made lowercase.
    workorderid = models.ForeignKey('Workorder', models.DO_NOTHING, db_column='WorkOrderID', blank=True, null=True)  # Field name made lowercase.
    equipmentid = models.ForeignKey('Equipment', models.DO_NOTHING, db_column='EquipmentID', blank=True, null=True)  # Field name made lowercase.
    requestid = models.ForeignKey('Repairrequest', models.DO_NOTHING, db_column='RequestID', blank=True, null=True)  # Field name made lowercase.
    violationid = models.ForeignKey(Cityviolation, models.DO_NOTHING, db_column='ViolationID', blank=True, null=True)  # Field name made lowercase.
    metadata = models.JSONField(db_column='Metadata', blank=True, null=True, db_comment='EXIF, page count, extracted text summary, tags')  # Field name made lowercase.
    uploadedat = models.DateTimeField(db_column='UploadedAt')  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'Document'


class Equipment(models.Model):
    equipmentid = models.AutoField(db_column='EquipmentID', primary_key=True)  # Field name made lowercase.
    buildingid = models.ForeignKey('Building', models.DO_NOTHING, db_column='BuildingID')  # Field name made lowercase.
    unitid = models.ForeignKey('Unit', models.DO_NOTHING, db_column='UnitID', related_name='equipment_unitid_set', blank=True, null=True, db_comment='NULL = building-wide equipment')  # Field name made lowercase.
    equipmenttypeid = models.ForeignKey('Equipmenttype', models.DO_NOTHING, db_column='EquipmentTypeID')  # Field name made lowercase.
    dobdevicenumber = models.CharField(db_column='DOBDeviceNumber', unique=True, max_length=20, blank=True, null=True, db_comment='NYC DOB boiler device number; join key (H5)')  # Field name made lowercase.
    manufacturer = models.CharField(db_column='Manufacturer', max_length=80, blank=True, null=True)  # Field name made lowercase.
    modelnumber = models.CharField(db_column='ModelNumber', max_length=60, blank=True, null=True)  # Field name made lowercase.
    serialnumber = models.CharField(db_column='SerialNumber', max_length=60, blank=True, null=True)  # Field name made lowercase.
    installdate = models.DateField(db_column='InstallDate')  # Field name made lowercase.
    warrantyenddate = models.DateField(db_column='WarrantyEndDate', blank=True, null=True)  # Field name made lowercase.
    locationdesc = models.CharField(db_column='LocationDesc', max_length=120, blank=True, null=True)  # Field name made lowercase.
    equipmentstatus = models.CharField(db_column='EquipmentStatus', max_length=14)  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'Equipment'
        unique_together = (('equipmentid', 'buildingid'),)


class Equipmenttype(models.Model):
    equipmenttypeid = models.SmallAutoField(db_column='EquipmentTypeID', primary_key=True)  # Field name made lowercase.
    typename = models.CharField(db_column='TypeName', unique=True, max_length=60)  # Field name made lowercase.
    systemcategory = models.CharField(db_column='SystemCategory', max_length=9)  # Field name made lowercase.
    expectedlifeyears = models.PositiveIntegerField(db_column='ExpectedLifeYears')  # Field name made lowercase.
    defaultpmintervaldays = models.PositiveSmallIntegerField(db_column='DefaultPMIntervalDays')  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'EquipmentType'


class Failurecode(models.Model):
    failurecode = models.CharField(db_column='FailureCode', primary_key=True, max_length=20)  # Field name made lowercase.
    description = models.CharField(db_column='Description', max_length=200)  # Field name made lowercase.
    systemcategory = models.CharField(db_column='SystemCategory', max_length=9)  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'FailureCode'


class Lease(models.Model):
    leaseid = models.AutoField(db_column='LeaseID', primary_key=True)  # Field name made lowercase.
    unitid = models.ForeignKey('Unit', models.DO_NOTHING, db_column='UnitID')  # Field name made lowercase.
    startdate = models.DateField(db_column='StartDate')  # Field name made lowercase.
    enddate = models.DateField(db_column='EndDate')  # Field name made lowercase.
    monthlyrent = models.DecimalField(db_column='MonthlyRent', max_digits=10, decimal_places=2)  # Field name made lowercase.
    isrentstabilized = models.IntegerField(db_column='IsRentStabilized')  # Field name made lowercase.
    leasestatus = models.CharField(db_column='LeaseStatus', max_length=10)  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'Lease'


class Leasetenant(models.Model):
    pk = models.CompositePrimaryKey('leaseid', 'tenantid')
    leaseid = models.ForeignKey(Lease, models.DO_NOTHING, db_column='LeaseID')  # Field name made lowercase.
    tenantid = models.ForeignKey('Tenant', models.DO_NOTHING, db_column='TenantID')  # Field name made lowercase.
    tenantrole = models.CharField(db_column='TenantRole', max_length=9)  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'LeaseTenant'


class Owner(models.Model):
    ownerid = models.AutoField(db_column='OwnerID', primary_key=True)  # Field name made lowercase.
    ownername = models.CharField(db_column='OwnerName', max_length=150)  # Field name made lowercase.
    ownertype = models.CharField(db_column='OwnerType', max_length=11)  # Field name made lowercase.
    contactemail = models.CharField(db_column='ContactEmail', max_length=254)  # Field name made lowercase.
    contactphone = models.CharField(db_column='ContactPhone', max_length=20)  # Field name made lowercase.
    mailingaddress = models.CharField(db_column='MailingAddress', max_length=255)  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'Owner'


class Pmschedule(models.Model):
    pmscheduleid = models.AutoField(db_column='PMScheduleID', primary_key=True)  # Field name made lowercase.
    equipmentid = models.ForeignKey(Equipment, models.DO_NOTHING, db_column='EquipmentID')  # Field name made lowercase.
    taskname = models.CharField(db_column='TaskName', max_length=120)  # Field name made lowercase.
    intervaldays = models.PositiveSmallIntegerField(db_column='IntervalDays')  # Field name made lowercase.
    heatseasononly = models.IntegerField(db_column='HeatSeasonOnly')  # Field name made lowercase.
    firstduedate = models.DateField(db_column='FirstDueDate')  # Field name made lowercase.
    lastcompleteddate = models.DateField(db_column='LastCompletedDate', blank=True, null=True)  # Field name made lowercase.
    isactive = models.IntegerField(db_column='IsActive')  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'PMSchedule'


class Part(models.Model):
    partid = models.AutoField(db_column='PartID', primary_key=True)  # Field name made lowercase.
    partnumber = models.CharField(db_column='PartNumber', unique=True, max_length=40)  # Field name made lowercase.
    partdescription = models.CharField(db_column='PartDescription', max_length=200)  # Field name made lowercase.
    unitcost = models.DecimalField(db_column='UnitCost', max_digits=10, decimal_places=2)  # Field name made lowercase.
    qtyonhand = models.IntegerField(db_column='QtyOnHand')  # Field name made lowercase.
    reorderlevel = models.IntegerField(db_column='ReorderLevel')  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'Part'


class Predictionmodel(models.Model):
    modelid = models.SmallAutoField(db_column='ModelID', primary_key=True)  # Field name made lowercase.
    modelname = models.CharField(db_column='ModelName', max_length=80)  # Field name made lowercase.
    modelversion = models.CharField(db_column='ModelVersion', max_length=20)  # Field name made lowercase.
    algorithm = models.CharField(db_column='Algorithm', max_length=60)  # Field name made lowercase.
    trainedthrough = models.DateField(db_column='TrainedThrough')  # Field name made lowercase.
    riskthreshold = models.DecimalField(db_column='RiskThreshold', max_digits=5, decimal_places=4)  # Field name made lowercase.
    isactive = models.IntegerField(db_column='IsActive')  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'PredictionModel'
        unique_together = (('modelname', 'modelversion'),)


class Repairrequest(models.Model):
    requestid = models.AutoField(db_column='RequestID', primary_key=True)  # Field name made lowercase.
    unitid = models.ForeignKey('Unit', models.DO_NOTHING, db_column='UnitID')  # Field name made lowercase.
    tenantid = models.ForeignKey('Tenant', models.DO_NOTHING, db_column='TenantID', blank=True, null=True, db_comment='NULL = reported by staff')  # Field name made lowercase.
    workorderid = models.ForeignKey('Workorder', models.DO_NOTHING, db_column='WorkOrderID', blank=True, null=True)  # Field name made lowercase.
    channel = models.CharField(db_column='Channel', max_length=6)  # Field name made lowercase.
    category = models.CharField(db_column='Category', max_length=12)  # Field name made lowercase.
    description = models.TextField(db_column='Description', db_comment="tenant's own words - unstructured text")  # Field name made lowercase.
    urgency = models.CharField(db_column='Urgency', max_length=9)  # Field name made lowercase.
    submittedat = models.DateTimeField(db_column='SubmittedAt')  # Field name made lowercase.
    requeststatus = models.CharField(db_column='RequestStatus', max_length=9)  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'RepairRequest'


class Riskscore(models.Model):
    riskscoreid = models.AutoField(db_column='RiskScoreID', primary_key=True)  # Field name made lowercase.
    buildingid = models.ForeignKey(Building, models.DO_NOTHING, db_column='BuildingID')  # Field name made lowercase.
    modelid = models.ForeignKey(Predictionmodel, models.DO_NOTHING, db_column='ModelID')  # Field name made lowercase.
    scoredate = models.DateField(db_column='ScoreDate')  # Field name made lowercase.
    horizondays = models.PositiveIntegerField(db_column='HorizonDays')  # Field name made lowercase.
    failureprobability = models.DecimalField(db_column='FailureProbability', max_digits=5, decimal_places=4)  # Field name made lowercase.
    forecastmintempf = models.DecimalField(db_column='ForecastMinTempF', max_digits=5, decimal_places=1, blank=True, null=True)  # Field name made lowercase.
    featuresnapshot = models.JSONField(db_column='FeatureSnapshot', blank=True, null=True, db_comment='H4: inputs used, incl. lake features (weather, 311, sensors)')  # Field name made lowercase.
    explanation = models.JSONField(db_column='Explanation', blank=True, null=True, db_comment='H4: top factors behind the score')  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'RiskScore'
        unique_together = (('buildingid', 'modelid', 'scoredate'),)


class Sensordevice(models.Model):
    sensorid = models.AutoField(db_column='SensorID', primary_key=True)  # Field name made lowercase.
    equipmentid = models.ForeignKey(Equipment, models.DO_NOTHING, db_column='EquipmentID')  # Field name made lowercase.
    measure = models.CharField(db_column='Measure', max_length=18)  # Field name made lowercase.
    unitofmeasure = models.CharField(db_column='UnitOfMeasure', max_length=3)  # Field name made lowercase.
    lakepath = models.CharField(db_column='LakePath', max_length=500, db_comment="folder of this sensor's readings in the lake")  # Field name made lowercase.
    datasourceid = models.ForeignKey(Datasource, models.DO_NOTHING, db_column='DataSourceID')  # Field name made lowercase.
    installedat = models.DateField(db_column='InstalledAt')  # Field name made lowercase.
    isactive = models.IntegerField(db_column='IsActive')  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'SensorDevice'


class Staff(models.Model):
    staffid = models.AutoField(db_column='StaffID', primary_key=True)  # Field name made lowercase.
    firstname = models.CharField(db_column='FirstName', max_length=60)  # Field name made lowercase.
    lastname = models.CharField(db_column='LastName', max_length=60)  # Field name made lowercase.
    staffrole = models.CharField(db_column='StaffRole', max_length=16)  # Field name made lowercase.
    email = models.CharField(db_column='Email', unique=True, max_length=254)  # Field name made lowercase.
    phone = models.CharField(db_column='Phone', max_length=20)  # Field name made lowercase.
    hiredate = models.DateField(db_column='HireDate')  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'Staff'


class Technician(models.Model):
    technicianid = models.AutoField(db_column='TechnicianID', primary_key=True)  # Field name made lowercase.
    vendorid = models.ForeignKey('Vendor', models.DO_NOTHING, db_column='VendorID', blank=True, null=True, db_comment='NULL = in-house')  # Field name made lowercase.
    firstname = models.CharField(db_column='FirstName', max_length=60)  # Field name made lowercase.
    lastname = models.CharField(db_column='LastName', max_length=60)  # Field name made lowercase.
    trade = models.CharField(db_column='Trade', max_length=8)  # Field name made lowercase.
    licensenumber = models.CharField(db_column='LicenseNumber', max_length=30, blank=True, null=True)  # Field name made lowercase.
    hourlyrate = models.DecimalField(db_column='HourlyRate', max_digits=7, decimal_places=2)  # Field name made lowercase.
    phone = models.CharField(db_column='Phone', max_length=20)  # Field name made lowercase.
    isactive = models.IntegerField(db_column='IsActive')  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'Technician'


class Tenant(models.Model):
    tenantid = models.AutoField(db_column='TenantID', primary_key=True)  # Field name made lowercase.
    firstname = models.CharField(db_column='FirstName', max_length=60)  # Field name made lowercase.
    lastname = models.CharField(db_column='LastName', max_length=60)  # Field name made lowercase.
    email = models.CharField(db_column='Email', max_length=254, blank=True, null=True)  # Field name made lowercase.
    phone = models.CharField(db_column='Phone', max_length=20, blank=True, null=True)  # Field name made lowercase.
    preferredlanguage = models.CharField(db_column='PreferredLanguage', max_length=30)  # Field name made lowercase.
    portalusername = models.CharField(db_column='PortalUsername', unique=True, max_length=60, blank=True, null=True)  # Field name made lowercase.
    vulnerableoccupant = models.IntegerField(db_column='VulnerableOccupant')  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'Tenant'


class Unit(models.Model):
    unitid = models.AutoField(db_column='UnitID', primary_key=True)  # Field name made lowercase.
    buildingid = models.ForeignKey(Building, models.DO_NOTHING, db_column='BuildingID')  # Field name made lowercase.
    unitnumber = models.CharField(db_column='UnitNumber', max_length=10)  # Field name made lowercase.
    floor = models.IntegerField(db_column='Floor')  # Field name made lowercase.
    bedrooms = models.PositiveIntegerField(db_column='Bedrooms')  # Field name made lowercase.
    squarefeet = models.PositiveSmallIntegerField(db_column='SquareFeet', blank=True, null=True)  # Field name made lowercase.
    occupancystatus = models.CharField(db_column='OccupancyStatus', max_length=16)  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'Unit'
        unique_together = (('unitid', 'buildingid'), ('buildingid', 'unitnumber'),)


class Vendor(models.Model):
    vendorid = models.AutoField(db_column='VendorID', primary_key=True)  # Field name made lowercase.
    vendorname = models.CharField(db_column='VendorName', max_length=150)  # Field name made lowercase.
    trade = models.CharField(db_column='Trade', max_length=8)  # Field name made lowercase.
    phone = models.CharField(db_column='Phone', max_length=20)  # Field name made lowercase.
    email = models.CharField(db_column='Email', max_length=254, blank=True, null=True)  # Field name made lowercase.
    insuranceexpiry = models.DateField(db_column='InsuranceExpiry')  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'Vendor'


class Workorder(models.Model):
    workorderid = models.AutoField(db_column='WorkOrderID', primary_key=True)  # Field name made lowercase.
    buildingid = models.ForeignKey('Building', models.DO_NOTHING, db_column='BuildingID')  # Field name made lowercase.
    unitid = models.ForeignKey(Unit, models.DO_NOTHING, db_column='UnitID', related_name='workorder_unitid_set', blank=True, null=True)  # Field name made lowercase.
    equipmentid = models.ForeignKey(Equipment, models.DO_NOTHING, db_column='EquipmentID', blank=True, null=True)  # Field name made lowercase.
    origin = models.CharField(db_column='Origin', max_length=14)  # Field name made lowercase.
    pmscheduleid = models.ForeignKey(Pmschedule, models.DO_NOTHING, db_column='PMScheduleID', blank=True, null=True)  # Field name made lowercase.
    violationid = models.ForeignKey(Cityviolation, models.DO_NOTHING, db_column='ViolationID', blank=True, null=True)  # Field name made lowercase.
    riskscoreid = models.ForeignKey(Riskscore, models.DO_NOTHING, db_column='RiskScoreID', blank=True, null=True)  # Field name made lowercase.
    createdbystaffid = models.ForeignKey(Staff, models.DO_NOTHING, db_column='CreatedByStaffID')  # Field name made lowercase.
    worktype = models.CharField(db_column='WorkType', max_length=10)  # Field name made lowercase.
    priority = models.CharField(db_column='Priority', max_length=9)  # Field name made lowercase.
    wostatus = models.CharField(db_column='WOStatus', max_length=11)  # Field name made lowercase.
    problemsummary = models.CharField(db_column='ProblemSummary', max_length=255)  # Field name made lowercase.
    failurecode = models.ForeignKey(Failurecode, models.DO_NOTHING, db_column='FailureCode', blank=True, null=True)  # Field name made lowercase.
    createdat = models.DateTimeField(db_column='CreatedAt')  # Field name made lowercase.
    scheduledfor = models.DateTimeField(db_column='ScheduledFor', blank=True, null=True)  # Field name made lowercase.
    completedat = models.DateTimeField(db_column='CompletedAt', blank=True, null=True)  # Field name made lowercase.
    resolutionnotes = models.TextField(db_column='ResolutionNotes', blank=True, null=True)  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'WorkOrder'


class Workorderassignment(models.Model):
    pk = models.CompositePrimaryKey('workorderid', 'technicianid')
    workorderid = models.ForeignKey(Workorder, models.DO_NOTHING, db_column='WorkOrderID')  # Field name made lowercase.
    technicianid = models.ForeignKey(Technician, models.DO_NOTHING, db_column='TechnicianID')  # Field name made lowercase.
    assignmentrole = models.CharField(db_column='AssignmentRole', max_length=6)  # Field name made lowercase.
    assignedat = models.DateTimeField(db_column='AssignedAt')  # Field name made lowercase.
    hoursworked = models.DecimalField(db_column='HoursWorked', max_digits=5, decimal_places=2)  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'WorkOrderAssignment'


class Workorderpart(models.Model):
    pk = models.CompositePrimaryKey('workorderid', 'partid')
    workorderid = models.ForeignKey(Workorder, models.DO_NOTHING, db_column='WorkOrderID')  # Field name made lowercase.
    partid = models.ForeignKey(Part, models.DO_NOTHING, db_column='PartID')  # Field name made lowercase.
    quantity = models.PositiveSmallIntegerField(db_column='Quantity')  # Field name made lowercase.
    unitcostatuse = models.DecimalField(db_column='UnitCostAtUse', max_digits=10, decimal_places=2, db_comment='price when used; differs from Part.UnitCost over time')  # Field name made lowercase.

    class Meta:
        managed = False
        db_table = 'WorkOrderPart'


class VBuildingSummary(models.Model):
    buildingid = models.PositiveIntegerField(db_column='BuildingID', primary_key=True)  # Field name made lowercase.
    bbl = models.CharField(db_column='BBL', max_length=10, db_collation='utf8mb4_0900_ai_ci', db_comment='NYC borough-block-lot; join key to NYC open data (H5)')  # Field name made lowercase.
    borough = models.CharField(db_column='Borough', max_length=13, db_collation='utf8mb4_0900_ai_ci', blank=True, null=True)  # Field name made lowercase.
    streetaddress = models.CharField(db_column='StreetAddress', max_length=200, db_collation='utf8mb4_0900_ai_ci')  # Field name made lowercase.
    numunits = models.BigIntegerField(db_column='NumUnits')  # Field name made lowercase.
    rentstabilizedunits = models.DecimalField(db_column='RentStabilizedUnits', max_digits=23, decimal_places=0, blank=True, null=True)  # Field name made lowercase.

    class Meta:
        managed = False  # Created from a view. Don't remove.
        db_table = 'v_building_summary'
        db_table_comment = 'VIEW'


class VFlaggedBuildings(models.Model):
    riskscoreid = models.PositiveIntegerField(db_column='RiskScoreID', primary_key=True)  # Field name made lowercase.
    buildingid = models.PositiveIntegerField(db_column='BuildingID')  # Field name made lowercase.
    streetaddress = models.CharField(db_column='StreetAddress', max_length=200, db_collation='utf8mb4_0900_ai_ci')  # Field name made lowercase.
    scoredate = models.DateField(db_column='ScoreDate')  # Field name made lowercase.
    failureprobability = models.DecimalField(db_column='FailureProbability', max_digits=5, decimal_places=4)  # Field name made lowercase.
    riskthreshold = models.DecimalField(db_column='RiskThreshold', max_digits=5, decimal_places=4)  # Field name made lowercase.
    risklevel = models.CharField(db_column='RiskLevel', max_length=6, db_collation='utf8mb4_0900_ai_ci')  # Field name made lowercase.

    class Meta:
        managed = False  # Created from a view. Don't remove.
        db_table = 'v_flagged_buildings'
        db_table_comment = 'VIEW'


class VPmDue(models.Model):
    pmscheduleid = models.PositiveIntegerField(db_column='PMScheduleID', primary_key=True)  # Field name made lowercase.
    equipmentid = models.PositiveIntegerField(db_column='EquipmentID')  # Field name made lowercase.
    taskname = models.CharField(db_column='TaskName', max_length=120, db_collation='utf8mb4_0900_ai_ci')  # Field name made lowercase.
    intervaldays = models.PositiveSmallIntegerField(db_column='IntervalDays')  # Field name made lowercase.
    lastcompleteddate = models.DateField(db_column='LastCompletedDate', blank=True, null=True)  # Field name made lowercase.
    nextduedate = models.DateField(db_column='NextDueDate', blank=True, null=True)  # Field name made lowercase.

    class Meta:
        managed = False  # Created from a view. Don't remove.
        db_table = 'v_pm_due'
        db_table_comment = 'VIEW'


# ---------------------------------------------------------------------
# Part 4 additions (10_part4_schema.sql), written by hand in the same
# style as the generated models above
# ---------------------------------------------------------------------
class Weatherforecast(models.Model):
    forecastdate = models.DateField(db_column='ForecastDate', primary_key=True)
    mintempf = models.DecimalField(db_column='MinTempF', max_digits=5, decimal_places=1)
    maxtempf = models.DecimalField(db_column='MaxTempF', max_digits=5, decimal_places=1, blank=True, null=True)
    datasourceid = models.ForeignKey(Datasource, models.DO_NOTHING, db_column='DataSourceID')
    fetchedat = models.DateTimeField(db_column='FetchedAt')

    class Meta:
        managed = False
        db_table = 'WeatherForecast'


class VColdSnap(models.Model):
    forecastdate = models.DateField(db_column='ForecastDate', primary_key=True)
    mintempf = models.DecimalField(db_column='MinTempF', max_digits=5, decimal_places=1)
    maxtempf = models.DecimalField(db_column='MaxTempF', max_digits=5, decimal_places=1, blank=True, null=True)
    iscoldsnap = models.BooleanField(db_column='IsColdSnap')
    fetchedat = models.DateTimeField(db_column='FetchedAt')

    class Meta:
        managed = False  # Created from a view. Don't remove.
        db_table = 'v_cold_snap'
