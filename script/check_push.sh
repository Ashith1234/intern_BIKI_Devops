#!/usr/bin/env bash

CONTAINER_NAME="$1"
CANDIDATE_URL="${2:-http://127.0.0.1:8081}"

if [ -z "$CONTAINER_NAME" ]; then
    echo "Usage: ./script/check_push.sh <new_container_name> [candidate_url]"
    echo "Example: ./script/check_push.sh biki-a1b2c3d http://127.0.0.1:8081"
    exit 1
fi

# 1. Check .State.Running via docker inspect
echo "1. Checking .State.Running for '$CONTAINER_NAME'..."
RUNNING=$(docker inspect -f '{{.State.Running}}' "$CONTAINER_NAME" 2>/dev/null || echo "false")
if [ "$RUNNING" != "true" ]; then
    echo "FAIL: Container '$CONTAINER_NAME' is not running (.State.Running=$RUNNING). Stopping before gate.sh."
    exit 1
fi
echo "OK: Container '$CONTAINER_NAME' is running."

# 2. Check /health on candidate URL
echo "2. Checking $CANDIDATE_URL/health..."
HEALTH=$(curl -s --max-time 5 "$CANDIDATE_URL/health")
echo "Health response: $HEALTH"
if ! echo "$HEALTH" | grep -q '"status":"ok"'; then
    echo "FAIL: /health check failed. Stopping before gate.sh."
    exit 1
fi

# 3. Check /ready on candidate URL (must be HTTP 200)
echo "3. Checking $CANDIDATE_URL/ready..."
READY_CODE=$(curl -s -o /dev/null -w "%{http_code}" --max-time 5 "$CANDIDATE_URL/ready")
echo "Ready status code: $READY_CODE"
if [ "$READY_CODE" -ne 200 ]; then
    echo "FAIL: /ready returned HTTP $READY_CODE (expected 200). Blocking gate.sh."
    exit 1
fi

# 4. Both passed -> trigger gate.sh
echo "PASS: Candidate '$CONTAINER_NAME' is healthy and ready (200). Calling gate.sh..."
./script/gate.sh "$CONTAINER_NAME" "$CANDIDATE_URL"
