#!/usr/bin/env bash
# Build the vr-field image and smoke-test it.
#
# Usage:
#   ./field-build.sh               # build vr-field, run smoke
#   ./field-build.sh vr-field-next # custom tag
#   ./field-build.sh --no-test     # skip smoke (build only)
#   ./field-build.sh --no-build    # skip build (smoke existing image)

set -euo pipefail

IMAGE="vr-field"
DO_BUILD=1
DO_TEST=1

while [ $# -gt 0 ]; do
    case "$1" in
        --no-test)  DO_TEST=0 ;;
        --no-build) DO_BUILD=0 ;;
        -h|--help)
            sed -n '2,/^$/p' "$0" | sed 's/^# //;s/^#//'
            exit 0 ;;
        -*)
            echo "unknown flag: $1" >&2; exit 2 ;;
        *)
            IMAGE="$1" ;;
    esac
    shift
done

REPO_ROOT="$(cd "$(dirname "$0")" && pwd)"
DOCKERFILE="$REPO_ROOT/Dockerfile.field"
SMOKE="$REPO_ROOT/smoke-field.sh"

if [ "$DO_BUILD" -eq 1 ]; then
    echo "==[ build: $IMAGE ]=="
    docker build -f "$DOCKERFILE" -t "$IMAGE" "$REPO_ROOT"
fi

if [ "$DO_TEST" -eq 1 ]; then
    if [ ! -f "$SMOKE" ]; then
        echo "ERROR: smoke script not found at $SMOKE" >&2
        exit 1
    fi
    echo "==[ smoke: $IMAGE ]=="
    docker run --rm -v "$SMOKE:/tmp/smoke-field.sh:ro" "$IMAGE" bash /tmp/smoke-field.sh
    echo "==[ smoke: PASS ]=="
fi
