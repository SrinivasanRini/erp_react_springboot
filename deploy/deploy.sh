#!/usr/bin/env bash
# Usage: deploy.sh <dockerhub-user> <image-tag>
set -euo pipefail

export DOCKERHUB_USER="${1:?Docker Hub user is required}"
NEW_TAG="${2:?Image tag is required}"

cd "$(dirname "$0")"                      # folder with compose.yaml and .env
OLD_TAG=$(sed -n 's/^TAG=//p' .env)       # last successful release

compose() { docker compose --env-file .env -f compose.yaml "$@"; }

release() {
    echo "Releasing $1"
    TAG="$1" compose pull backend frontend &&
    TAG="$1" compose up -d --no-build
}

healthy() {
    for attempt in {1..60}; do
        page=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 http://127.0.0.1:8085/ || true)
        api=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 http://127.0.0.1:8085/api/v1/actuator/health || true)
        echo "Check $attempt: frontend=$page backend=$api"
        # 401 = backend is up and asks for login
        if [[ "$page" == 200 && ( "$api" == 200 || "$api" == 401 ) ]]; then
            return 0
        fi
        sleep 3
    done
    return 1
}

if release "$NEW_TAG" && healthy; then
    sed -i "s|^DOCKERHUB_USER=.*|DOCKERHUB_USER=$DOCKERHUB_USER|; s|^TAG=.*|TAG=$NEW_TAG|" .env
    echo "DEPLOYMENT SUCCESSFUL: $NEW_TAG"
    exit 0
fi

echo "DEPLOYMENT FAILED: $NEW_TAG"
TAG="$NEW_TAG" compose logs --tail 80 backend || true

if [[ "$OLD_TAG" == "v1" ]]; then
    echo "No earlier successful release, so there is nothing to roll back to."
elif release "$OLD_TAG" && healthy; then
    echo "ROLLBACK SUCCESSFUL: $OLD_TAG is running"
else
    echo "ERROR: rollback to $OLD_TAG also failed"
fi
exit 1