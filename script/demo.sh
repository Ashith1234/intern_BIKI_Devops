#!/usr/bin/env bash
set -u

DEMO_A="demo-a"
DEMO_B="demo-b"
SEP="================================================"

run_yaml_locally() {
    local yaml_file="$1"
    local port="${2:-8081}"
    local demo_fail="${3:-0}"
    local commit_id="${4:-}"

    python3 - "$yaml_file" "$port" "$demo_fail" "$commit_id" << 'PY' | bash | sed 's/^/  /'
import re, sys, pathlib

yaml_file, port, demo_fail, commit_id = sys.argv[1:5]
text = pathlib.Path(yaml_file).read_text()

# Extract the bash block after "- '-c'\n      - |"
m = re.search(r"- '?-c'?\s*\n\s*- \|\n(.*?)(?=\noptions:|\Z)", text, re.S)
if not m:
    print(f"echo 'ERROR: Could not parse bash step from {yaml_file}'", flush=True)
    sys.exit(1)

lines = m.group(1).splitlines()
indent = min((len(l) - len(l.lstrip()) for l in lines if l.strip()), default=0)
script = "\n".join(l[indent:] for l in lines)

# Apply Cloud Build substitutions and unescape $$
script = script.replace("${_PORT}", port)
script = script.replace("${_DEMO_FAIL}", demo_fail)
script = script.replace("${_COMMIT_ID}", commit_id)
script = script.replace("${_ACTIVE_URL_FILE}", "txt/active_url.txt")
script = script.replace("${_ACTIVE_CONTAINER_FILE}", "txt/active_container.txt")
script = script.replace("${_MAX_EXIT_CODE}", "100")
script = script.replace("$$", "$")

# Hide noisy docker build step spam so logs stay clean and readable
script = script.replace('docker build -t ', 'docker build -q -t ')
print(script)
PY
    return "${PIPESTATUS[1]}"
}

echo ""
echo "$SEP"
echo "  NOTE: SIMULATED LOCAL RUN (No GCP required)"
echo "$SEP"
echo "  Equivalent GCP commands:"
echo "    1. Push (healthy): gcloud builds submit --config=cloudbuild/cloudbuild_push.yaml --substitutions=_PORT=8080,_DEMO_FAIL=0,_COMMIT_ID=${DEMO_A}"
echo "    2. Push (fail):    gcloud builds submit --config=cloudbuild/cloudbuild_push.yaml --substitutions=_PORT=8081,_DEMO_FAIL=1,_COMMIT_ID=${DEMO_B}"
echo "    3. Pull check:     gcloud builds submit --config=cloudbuild/cloudbuild_pull.yaml"
echo "$SEP"
echo ""
echo ""

echo "$SEP"
echo "  TEST 1 DEMO - HEALTHY PUSH (${DEMO_A}, port 8080)"
echo "$SEP"
echo ""
run_yaml_locally "cloudbuild/cloudbuild_push.yaml" "8080" "0" "$DEMO_A"
echo ""
echo "  >> Active State:"
echo "     container : $(cat txt/active_container.txt 2>/dev/null)"
echo "     url       : $(cat txt/active_url.txt 2>/dev/null)"
echo "     release   : $(cat txt/active_release.txt 2>/dev/null)"
echo ""
echo ""

echo "$SEP"
echo "  TEST 2 DEMO - FAILING PUSH (${DEMO_B}, DEMO_FAIL=1, port 8081)"
echo "$SEP"
echo ""
run_yaml_locally "cloudbuild/cloudbuild_push.yaml" "8081" "1" "$DEMO_B" || true
echo ""
echo "  >> Active State (must still be ${DEMO_A}):"
echo "     container : $(cat txt/active_container.txt 2>/dev/null)"
echo "     url       : $(cat txt/active_url.txt 2>/dev/null)"
echo "     release   : $(cat txt/active_release.txt 2>/dev/null)"
echo ""
echo ""

echo "$SEP"
echo "  TEST 3 DEMO - PULL CHECK (active container)"
echo "$SEP"
echo ""
run_yaml_locally "cloudbuild/cloudbuild_pull.yaml"
echo ""
echo ""

echo "$SEP"
echo "  DEMO COMPLETE"
echo "$SEP"
echo ""
