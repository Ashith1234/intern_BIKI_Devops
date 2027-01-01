#!/usr/bin/env bash

NEW_CONTAINER="$1"
NEW_URL="$2"
NEW_RELEASE="${NEW_CONTAINER#biki-}"

ACTIVE_URL_FILE="txt/active_url.txt"
ACTIVE_CONTAINER_FILE="txt/active_container.txt"
ACTIVE_RELEASE_FILE="txt/active_release.txt"

if [ -z "$NEW_CONTAINER" ] || [ -z "$NEW_URL" ]; then
    echo "Usage: ./script/gate.sh <new_container_name> <new_url>"
    echo "Example: ./script/gate.sh biki-a1b2c3d http://127.0.0.1:8081"
    exit 1
fi

# 1. Save previous active state before making changes
OLD_URL=$(cat "$ACTIVE_URL_FILE" 2>/dev/null || echo "")
OLD_CONTAINER=$(cat "$ACTIVE_CONTAINER_FILE" 2>/dev/null || echo "")
OLD_RELEASE=$(cat "$ACTIVE_RELEASE_FILE" 2>/dev/null || echo "")

# 2. Update active state files to the new container
echo "Updating active state -> $NEW_CONTAINER ($NEW_URL, release=$NEW_RELEASE)..."
echo "$NEW_URL" > "$ACTIVE_URL_FILE"
echo "$NEW_CONTAINER" > "$ACTIVE_CONTAINER_FILE"
echo "$NEW_RELEASE" > "$ACTIVE_RELEASE_FILE"

# 3. Run check_pull.sh as final backup check
echo "Running backup verification via ./script/check_pull.sh $NEW_URL..."
if ./script/check_pull.sh "$NEW_URL"; then
    echo "GATE PASSED: '$NEW_CONTAINER' is now active at $NEW_URL."
    exit 0
else
    # 4. Rollback immediately if check_pull.sh fails
    echo "GATE ROLLBACK: check_pull.sh failed! Restoring previous active container..."
    [ -n "$OLD_URL" ] && echo "$OLD_URL" > "$ACTIVE_URL_FILE"
    [ -n "$OLD_CONTAINER" ] && echo "$OLD_CONTAINER" > "$ACTIVE_CONTAINER_FILE"
    [ -n "$OLD_RELEASE" ] && echo "$OLD_RELEASE" > "$ACTIVE_RELEASE_FILE"
    echo "Restored -> container: $(cat "$ACTIVE_CONTAINER_FILE" 2>/dev/null || echo 'none') | url: $(cat "$ACTIVE_URL_FILE" 2>/dev/null || echo 'none')"
    exit 1
fi
