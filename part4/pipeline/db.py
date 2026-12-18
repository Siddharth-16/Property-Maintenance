"""Database connections for the pipeline: etl_loader for the catalog and the
forecast, ml_job for the model. Credentials come from environment variables."""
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
