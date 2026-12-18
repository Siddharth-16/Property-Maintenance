#!/bin/bash
# Runs the nightly pipeline. Schedule with cron, e.g.:
#   0 2 * * * /bin/bash /path/to/dms-project/part4/pipeline/nightly.sh
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$REPO" || exit 1
source part4/.env
mkdir -p "$PIPELINE_DOWNLOADS"
"$REPO/.venv/bin/python" part4/pipeline/run_pipeline.py \
    --downloads "$PIPELINE_DOWNLOADS" --lake "$PIPELINE_LAKE" \
    >> "$PIPELINE_DOWNLOADS/pipeline.log" 2>&1
