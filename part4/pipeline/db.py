"""Database logins for the pipeline. Each step uses the Part III login of its role:
etl_loader (pm_etl) for the catalog and the forecast, ml_job (pm_analyst) for
the model. Credentials come from environment variables (see part4/.env.example)."""
import os
import sys

import mysql.connector

LOGINS = {"etl_loader": "ETL_PASSWORD", "ml_job": "ML_PASSWORD"}


def connect(user):
    host, db = os.environ.get("RDS_HOST"), os.environ.get("DB_NAME", "pm_ods")
    pwd = os.environ.get(LOGINS[user])
    if not host or not pwd:
        sys.exit(f"Set RDS_HOST and {LOGINS[user]} before running (source part4/.env).")
    return mysql.connector.connect(host=host, user=user, password=pwd, database=db,
                                   connection_timeout=20)
