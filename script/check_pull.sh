#!/usr/bin/env bash

URL="${1:-http://127.0.0.1:8080}"

HEALTH=$(curl -s --max-time 5 "${URL}/health")
READY=$(curl -s -o /dev/null -w "%{http_code}" --max-time 5 "${URL}/ready")

echo "Health response: $HEALTH"
echo "Ready status code: $READY"

if echo "$HEALTH" | grep -q '"status":"ok"' && [ "$READY" -eq 200 ]; then
    echo "Result: OK - App is healthy and ready."
    exit 0
else
    echo "Result: NOT OK - Check failed."
    exit 1
fi

