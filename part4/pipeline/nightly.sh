#!/bin/bash
# Part IV - cron entry point for the nightly pipeline (UC3).
# crontab -e, then add:
#   0 2 * * * /bin/bash /Users/siddharth/Downloads/dms-project/part4/pipeline/nightly.sh
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$REPO" || exit 1
source part4/.env
mkdir -p "$PIPELINE_DOWNLOADS"
"$REPO/.venv/bin/python" part4/pipeline/run_pipeline.py \
    --downloads "$PIPELINE_DOWNLOADS" --lake "$PIPELINE_LAKE" \
    >> "$PIPELINE_DOWNLOADS/pipeline.log" 2>&1
