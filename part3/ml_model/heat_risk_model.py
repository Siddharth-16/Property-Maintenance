"""
Part III - heat violation risk model

Predicts which Bronx buildings with 3+ apartments will get an HPD class C
heat violation during the 2026-27 heat season, so the riskiest ones can get
a boiler inspection first.

Features only use data from before 2026-10-01 (PLUTO, HPD violations and
complaints, DOB boiler filings). The label is whether the building got a
class C heat violation between Oct 1 and the end of the data (Nov 18).
311 data isn't used because it only covers the label period.

Trains logistic regression and gradient boosting, compares them with a
simple rule (most past class C violations), and saves metrics, charts and
a score for every building to ml_output/. With --write-db it also stores
the model and the scores for our managed buildings in RDS, as the ml_job
user.

Usage:
    python heat_risk_model.py --lake <path to datalake folder>
    python heat_risk_model.py --lake <path> --write-db   # needs RDS_HOST and RDS_PASSWORD
    python heat_risk_model.py --lake <path> --write-db --version 2.1   # register a retrained version
"""
import argparse
import json
import os
import sys
from datetime import date

import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from sklearn.compose import ColumnTransformer
from sklearn.ensemble import HistGradientBoostingClassifier
from sklearn.inspection import permutation_importance
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (average_precision_score, confusion_matrix,
                             precision_recall_curve, roc_auc_score, roc_curve)
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder, StandardScaler

CUTOFF = pd.Timestamp("2026-10-01")      # features use data strictly before this date
AS_OF = date(2026, 9, 30)                # stored as RiskScore.ScoreDate
HORIZON_DAYS = 60                        # roughly the label window (Oct 1 .. end of Nov)
TOP_SHARE = 0.05                         # coordinators can inspect the top 5% first
SEED = 42

MODEL_NAME = "heat-violation-risk"
MODEL_VERSION = "2.0"

NUMERIC = ["building_age", "numfloors", "unitsres",
           "viol_c_prev_season", "viol_c_12m", "viol_heat_supply_12m", "viol_access_12m",
           "days_since_last_viol", "complaints_prev_season", "complaints_12m",
           "has_boiler_filing", "boiler_defects_last", "boiler_years_since_insp"]
CATEGORICAL = ["bldg_type"]
COMPLAINT_FEATURES = ["complaints_prev_season", "complaints_12m"]

LABELS = {  
    "building_age": "Building age", "numfloors": "Floors", "unitsres": "Residential units",
    "viol_c_prev_season": "Class C heat violations, last heat season",
    "viol_c_12m": "Class C heat violations, last 12 months",
    "viol_heat_supply_12m": "'Inadequate heat' violations, last 12 months",
    "viol_access_12m": "'Heating system access' violations, last 12 months",
    "days_since_last_viol": "Days since last heat violation",
    "complaints_prev_season": "HPD heat complaints, last heat season",
    "complaints_12m": "HPD heat complaints, last 12 months",
    "has_boiler_filing": "Has a DOB boiler filing",
    "boiler_defects_last": "Last boiler inspection found defects",
    "boiler_years_since_insp": "Years since last boiler inspection",
    "bldg_type": "Building type",
}

# Load the cleaned zone of the lake
def load(lake):
    def rd(name):
        path = os.path.join(lake, "cleaned", name, "part-0.parquet")
        if not os.path.exists(path):
            sys.exit(f"Cannot find {path}. Check the --lake path (it must contain cleaned/).")
        return pd.read_parquet(path)

    pluto = rd("pluto_bronx")
    viol = rd("hpd_violations")
    comp = rd("hpd_complaints")
    boiler = rd("dob_boiler")
    viol["d"] = pd.to_datetime(viol["inspectiondate"])
    comp["d"] = pd.to_datetime(comp["received_date"])
    boiler["d"] = pd.to_datetime(boiler["inspection_date"])
    return pluto, viol, comp, boiler


# Features (known on 2026-09-30) and label (class C heat violation after Oct 1)
def build_dataset(pluto, viol, comp, boiler):
    # Population: Bronx multiple dwellings (3+ apartments), which HPD's heat law covers
    b = pluto[pluto["unitsres"] >= 3].copy()
    b["building_age"] = (2026 - b["yearbuilt"]).where(b["yearbuilt"] > 1800)
    b["bldg_type"] = b["bldgclass"].str[0].map(
        {"C": "Walk-up", "D": "Elevator", "S": "Mixed (store+homes)", "R": "Condo"}).fillna("Other")
    b = b[["bbl", "address", "zipcode", "yearbuilt", "building_age", "numfloors", "unitsres", "bldg_type"]]

    past_v = viol[viol["d"] < CUTOFF]
    prev_season = (past_v["d"] >= "2025-10-01") & (past_v["d"] < "2026-06-01")
    last_12m = past_v["d"] >= CUTOFF - pd.DateOffset(months=12)
    is_c = past_v["violation_class"] == "C"
    desc = past_v["novdescription"].fillna("").str.upper()
    g = pd.DataFrame({
        "bbl": past_v["bbl"],
        "viol_c_prev_season": (is_c & prev_season).astype(int),
        "viol_c_12m": (is_c & last_12m).astype(int),
        "viol_heat_supply_12m": (desc.str.contains("SUPPLY OF HEAT") & last_12m).astype(int),
        "viol_access_12m": (desc.str.contains("ACCESS TO BUILDINGS HEATING") & last_12m).astype(int),
    }).groupby("bbl").sum()
    last_viol = past_v.groupby("bbl")["d"].max()
    g["days_since_last_viol"] = (CUTOFF - last_viol).dt.days

    past_c = comp[comp["d"] < CUTOFF]
    cg = pd.DataFrame({
        "bbl": past_c["bbl"],
        "complaints_prev_season": ((past_c["d"] >= "2025-10-01") & (past_c["d"] < "2026-06-01")).astype(int),
        "complaints_12m": (past_c["d"] >= CUTOFF - pd.DateOffset(months=12)).astype(int),
    }).groupby("bbl").sum()

    # DOB boiler filings use BIN only; translate BIN -> BBL through the HPD datasets
    bridge = pd.concat([viol[["bin", "bbl"]], comp[["bin", "bbl"]]]).dropna().drop_duplicates("bin")
    bo = boiler[boiler["d"] < CUTOFF].merge(bridge, on="bin", how="inner").sort_values("d")
    last_insp = bo.groupby("bbl").tail(1).set_index("bbl")
    bg = pd.DataFrame({
        "has_boiler_filing": 1,
        "boiler_defects_last": last_insp["defects_exist"].astype(int),
        "boiler_years_since_insp": (CUTOFF - last_insp["d"]).dt.days / 365.25,
    })

    df = b.set_index("bbl").join(g).join(cg).join(bg)
    zero_fill = ["viol_c_prev_season", "viol_c_12m", "viol_heat_supply_12m", "viol_access_12m",
                 "complaints_prev_season", "complaints_12m", "has_boiler_filing", "boiler_defects_last"]
    df[zero_fill] = df[zero_fill].fillna(0)
    df["days_since_last_viol"] = df["days_since_last_viol"].fillna(9999)  
    # boiler_years_since_insp stays NaN when unknown; the models handle it

    future_c = viol[(viol["d"] >= CUTOFF) & (viol["violation_class"] == "C")]["bbl"].unique()
    df["label"] = df.index.isin(future_c).astype(int)
    return df.reset_index()

# Models
def make_logreg(numeric):
    num = Pipeline([("fill", _Filler()), ("scale", StandardScaler())])
    pre = ColumnTransformer([("num", num, numeric),
                             ("cat", OneHotEncoder(handle_unknown="ignore"), CATEGORICAL)])
    return Pipeline([("pre", pre),
                     ("clf", LogisticRegression(max_iter=2000, class_weight="balanced"))])


def make_gbm(numeric):
    pre = ColumnTransformer([("num", "passthrough", numeric),
                             ("cat", OneHotEncoder(handle_unknown="ignore", sparse_output=False), CATEGORICAL)])
    clf = HistGradientBoostingClassifier(max_iter=300, learning_rate=0.05, max_leaf_nodes=15,
                                         min_samples_leaf=40, l2_regularization=1.0,
                                         class_weight="balanced", random_state=SEED)
    return Pipeline([("pre", pre), ("clf", clf)])


class _Filler:
    """Fills missing numbers with the training median."""
    def fit(self, X, y=None):
        self.med_ = np.nanmedian(np.asarray(X, dtype=float), axis=0)
        return self

    def transform(self, X):
        X = np.asarray(X, dtype=float).copy()
        idx = np.where(np.isnan(X))
        X[idx] = np.take(self.med_, idx[1])
        return X

    def get_params(self, deep=True):
        return {}

    def set_params(self, **p):
        return self


def evaluate(name, y, p):
    k = max(1, int(round(TOP_SHARE * len(y))))
    top = np.argsort(-p)[:k]
    return {"name": name,
            "roc_auc": roc_auc_score(y, p),
            "pr_auc": average_precision_score(y, p),
            "precision_top": y[top].mean(),
            "recall_top": y[top].sum() / y.sum(),
            "k": k}


# Per-building explanation: how much the score drops 
# if one input is set to a typical (median) value  
def explain(model, row, medians, features, top_n=3):
    base = model.predict_proba(row[features])[0, 1]
    contrib = []
    for f in NUMERIC:
        alt = row[features].copy()
        alt[f] = medians[f]
        delta = base - model.predict_proba(alt)[0, 1]
        if delta > 0:
            contrib.append((f, delta))
    contrib.sort(key=lambda t: -t[1])
    return [{"factor": LABELS[f], "value": _num(row.iloc[0][f]), "raises_risk_by": round(float(d), 4)}
            for f, d in contrib[:top_n]]


def _num(x):
    if isinstance(x, str):
        return x
    if pd.isna(x):
        return None
    x = float(x)
    return int(x) if x.is_integer() else round(x, 2)


# Write to RDS (PredictionModel + RiskScore), as the least-privilege ml_job user
def write_db(model, algo, threshold, scored, features, medians, metrics_best):
    import mysql.connector

    host = os.environ.get("RDS_HOST")
    pwd = os.environ.get("RDS_PASSWORD")
    user = os.environ.get("RDS_USER", "ml_job")
    if not host or not pwd:
        sys.exit("Set RDS_HOST and RDS_PASSWORD (and optionally RDS_USER) before using --write-db.")
    cn = mysql.connector.connect(host=host, user=user, password=pwd, database="pm_ods",
                                 connection_timeout=20)
    cur = cn.cursor()

    cur.execute("UPDATE PredictionModel SET IsActive = FALSE WHERE IsActive AND ModelID > 0")
    cur.execute("""
        INSERT INTO PredictionModel (ModelName, ModelVersion, Algorithm, TrainedThrough, RiskThreshold, IsActive)
        VALUES (%s, %s, %s, %s, %s, TRUE)
        ON DUPLICATE KEY UPDATE Algorithm = VALUES(Algorithm), TrainedThrough = VALUES(TrainedThrough),
                                RiskThreshold = VALUES(RiskThreshold), IsActive = TRUE""",
                (MODEL_NAME, MODEL_VERSION, algo, AS_OF, round(threshold, 4)))
    cur.execute("SELECT ModelID FROM PredictionModel WHERE ModelName = %s AND ModelVersion = %s",
                (MODEL_NAME, MODEL_VERSION))
    model_id = cur.fetchone()[0]

    cur.execute("SELECT BuildingID, BBL, StreetAddress FROM Building")
    managed = pd.DataFrame(cur.fetchall(), columns=["BuildingID", "bbl", "StreetAddress"])
    matched = managed.merge(scored, on="bbl", how="inner")
    print(f"\nManaged buildings in RDS: {len(managed)}; with a BBL in the Bronx data: {len(matched)}")

    for _, m in matched.iterrows():
        row = scored[scored["bbl"] == m["bbl"]].head(1)
        snap = {f: _num(row.iloc[0][f]) for f in features}
        snap["model_test_pr_auc"] = round(metrics_best["pr_auc"], 3)
        expl = explain(model, row, medians, features)
        cur.execute("""
            INSERT INTO RiskScore (BuildingID, ModelID, ScoreDate, HorizonDays, FailureProbability,
                                   ForecastMinTempF, FeatureSnapshot, Explanation)
            VALUES (%s, %s, %s, %s, %s, NULL, %s, %s)
            ON DUPLICATE KEY UPDATE FailureProbability = VALUES(FailureProbability),
                                    FeatureSnapshot = VALUES(FeatureSnapshot), Explanation = VALUES(Explanation)""",
                    (int(m["BuildingID"]), model_id, AS_OF, HORIZON_DAYS, round(float(m["risk_score"]), 4),
                     json.dumps(snap), json.dumps(expl)))
        print(f"  BuildingID {m['BuildingID']:>5}  {m['StreetAddress']:<28} score {m['risk_score']:.4f}")
    cn.commit()
    cur.close()
    cn.close()
    print(f"Stored model '{MODEL_NAME}' v{MODEL_VERSION} as ModelID {model_id} (active, threshold "
          f"{threshold:.4f}) and {len(matched)} RiskScore rows.")


# main
def main():
    global MODEL_VERSION
    ap = argparse.ArgumentParser()
    ap.add_argument("--lake", required=True, help="path to the datalake folder (contains cleaned/)")
    ap.add_argument("--out", default="ml_output")
    ap.add_argument("--write-db", action="store_true")
    ap.add_argument("--version", default=MODEL_VERSION,
                    help="model version to register in PredictionModel (Part 4 pipeline bumps it on retrain)")
    a = ap.parse_args()
    MODEL_VERSION = a.version
    os.makedirs(a.out, exist_ok=True)
    report = []

    def log(s=""):
        print(s)
        report.append(s)

    pluto, viol, comp, boiler = load(a.lake)
    df = build_dataset(pluto, viol, comp, boiler)
    features = NUMERIC + CATEGORICAL
    log("HEAT-VIOLATION RISK MODEL - Bronx multi-family buildings")
    log(f"Feature cut-off: {CUTOFF.date()} (features use only earlier data)")
    log(f"Buildings: {len(df):,}   with a class C heat violation after the cut-off: "
        f"{df['label'].sum():,} ({df['label'].mean():.1%})")

    train, test = train_test_split(df, test_size=0.25, stratify=df["label"], random_state=SEED)
    log(f"Train: {len(train):,} buildings   Test: {len(test):,} buildings (stratified, seed {SEED})\n")
    Xtr, ytr, Xte, yte = train[features], train["label"].values, test[features], test["label"].values

    # Baseline: the rule a coordinator would use without ML (most past class C violations first)
    base_score = test["viol_c_12m"].values + test["viol_c_prev_season"].values * 1e-3
    results = [evaluate("Baseline rule (past class C count)", yte, base_score)]

    lr = make_logreg(NUMERIC).fit(Xtr, ytr)
    p_lr = lr.predict_proba(Xte)[:, 1]
    results.append(evaluate("Logistic regression", yte, p_lr))

    gbm = make_gbm(NUMERIC).fit(Xtr, ytr)
    p_gbm = gbm.predict_proba(Xte)[:, 1]
    results.append(evaluate("Gradient boosting", yte, p_gbm))

    log(f"{'Model':<38}{'ROC AUC':>9}{'PR AUC':>9}{'Prec@top5%':>12}{'Recall@top5%':>14}")
    for r in results:
        log(f"{r['name']:<38}{r['roc_auc']:>9.3f}{r['pr_auc']:>9.3f}{r['precision_top']:>12.1%}{r['recall_top']:>14.1%}")
    log(f"(top 5% = the {results[0]['k']} highest-scored test buildings; "
        f"random choice would give precision {yte.mean():.1%})")

    best = max(results[1:], key=lambda r: r["pr_auc"])
    model, p_best = (gbm, p_gbm) if best["name"] == "Gradient boosting" else (lr, p_lr)
    algo = "HistGradientBoosting" if model is gbm else "Logistic regression"
    log(f"\nSelected model: {best['name']} (highest PR AUC on the test set)")

    # Threshold = score of the top 5% of training buildings -> matches inspection capacity
    p_train = model.predict_proba(Xtr)[:, 1]
    threshold = float(np.quantile(p_train, 1 - TOP_SHARE))
    pred = (p_best >= threshold).astype(int)
    tn, fp, fn, tp = confusion_matrix(yte, pred).ravel()
    log(f"Risk threshold (top 5% of training scores): {threshold:.4f}")
    log(f"Confusion matrix on test at that threshold: TP={tp}  FP={fp}  FN={fn}  TN={tn}")
    log(f"  precision {tp / max(tp + fp, 1):.1%}, recall {tp / max(tp + fn, 1):.1%}")

    # Bias check: does the model depend on complaints (which measure who complains)?
    no_c = [f for f in NUMERIC if f not in COMPLAINT_FEATURES]
    m_nc = (make_gbm(no_c) if model is gbm else make_logreg(no_c)).fit(train[no_c + CATEGORICAL], ytr)
    r_nc = evaluate("Same model without complaint features", yte,
                    m_nc.predict_proba(test[no_c + CATEGORICAL])[:, 1])
    log(f"\nBias check - {r_nc['name']}: ROC AUC {r_nc['roc_auc']:.3f}, PR AUC {r_nc['pr_auc']:.3f}, "
        f"Prec@top5% {r_nc['precision_top']:.1%}")
    log(f"  (change vs. selected model: PR AUC {r_nc['pr_auc'] - best['pr_auc']:+.3f})")

    # Figure 1: ROC and PR curves
    fig, ax = plt.subplots(1, 2, figsize=(11, 4.5))
    for name, p in [("Baseline rule", base_score), ("Logistic regression", p_lr), ("Gradient boosting", p_gbm)]:
        f_, t_, _ = roc_curve(yte, p)
        ax[0].plot(f_, t_, label=f"{name} (AUC {roc_auc_score(yte, p):.2f})")
        pr, rc, _ = precision_recall_curve(yte, p)
        ax[1].plot(rc, pr, label=f"{name} (AP {average_precision_score(yte, p):.2f})")
    ax[0].plot([0, 1], [0, 1], "k--", lw=0.8)
    ax[0].set(title="ROC curve (test set)", xlabel="False positive rate", ylabel="True positive rate")
    ax[1].axhline(yte.mean(), color="k", ls="--", lw=0.8, label=f"Random ({yte.mean():.1%})")
    ax[1].set(title="Precision-recall curve (test set)", xlabel="Recall", ylabel="Precision")
    for x in ax:
        x.legend(fontsize=8)
    fig.tight_layout()
    fig.savefig(os.path.join(a.out, "fig1_roc_pr.png"), dpi=150)
    plt.close(fig)

    # Figure 2: permutation importance
    imp = permutation_importance(model, Xte, yte, scoring="average_precision",
                                 n_repeats=10, random_state=SEED)
    order = np.argsort(imp.importances_mean)
    fig, ax = plt.subplots(figsize=(8, 5.5))
    ax.barh([LABELS[features[i]] for i in order], imp.importances_mean[order],
            xerr=imp.importances_std[order], color="#4C72B0")
    ax.set(title=f"What drives the risk score ({best['name']})",
           xlabel="Drop in PR AUC when the input is shuffled")
    fig.tight_layout()
    fig.savefig(os.path.join(a.out, "fig2_feature_importance.png"), dpi=150)
    plt.close(fig)
    log("\nTop inputs (permutation importance, drop in PR AUC):")
    for i in order[::-1][:6]:
        log(f"  {LABELS[features[i]]:<52}{imp.importances_mean[i]:.4f}")

    # Figure 3: lift by risk decile
    dec = pd.qcut(pd.Series(p_best).rank(method="first", ascending=False), 10, labels=range(1, 11))
    caught = pd.Series(yte).groupby(dec.values).sum() / yte.sum()
    fig, ax = plt.subplots(figsize=(8, 4.5))
    ax.bar(caught.index.astype(str), caught.values * 100, color="#55A868")
    ax.axhline(10, color="k", ls="--", lw=0.8, label="Random (10% per decile)")
    ax.set(title="Share of real class C heat violations caught, by risk decile (test set)",
           xlabel="Risk decile (1 = highest scores)", ylabel="% of violations")
    ax.legend()
    fig.tight_layout()
    fig.savefig(os.path.join(a.out, "fig3_lift_by_decile.png"), dpi=150)
    plt.close(fig)
    log(f"\nTop 10% of scores catch {caught.iloc[0]:.1%} of the test buildings that got a violation.")

    # Score every building and save to the curated zone
    final = (make_gbm(NUMERIC) if model is gbm else make_logreg(NUMERIC)).fit(df[features], df["label"])
    df["risk_score"] = final.predict_proba(df[features])[:, 1]
    df["risk_level"] = np.where(df["risk_score"] >= threshold, "High",
                                np.where(df["risk_score"] >= threshold / 2, "Medium", "Low"))
    df["score_date"] = pd.Timestamp(AS_OF)
    df["model"] = f"{MODEL_NAME} v{MODEL_VERSION}"
    out_cols = ["bbl", "address", "zipcode", "risk_score", "risk_level", "score_date", "model"] + features + ["label"]
    df[out_cols].to_parquet(os.path.join(a.out, "heat_risk_scores.parquet"), index=False)
    df.sort_values("risk_score", ascending=False)[["bbl", "address", "zipcode", "unitsres", "building_age",
                                                    "viol_c_12m", "complaints_12m", "risk_score",
                                                    "risk_level", "label"]] \
        .head(50).to_csv(os.path.join(a.out, "top50_buildings.csv"), index=False)
    log(f"\nScored {len(df):,} buildings: {(df['risk_level'] == 'High').sum():,} High, "
        f"{(df['risk_level'] == 'Medium').sum():,} Medium, {(df['risk_level'] == 'Low').sum():,} Low")

    with open(os.path.join(a.out, "metrics.txt"), "w") as fh:
        fh.write("\n".join(report) + "\n")
    print(f"\nOutputs written to {os.path.abspath(a.out)}")

    if a.write_db:
        medians = df[NUMERIC].median()
        write_db(final, algo, threshold, df, features, medians, best)


if __name__ == "__main__":
    main()
