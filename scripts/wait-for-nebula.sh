#!/bin/bash
# Wait for NebulaGraph cluster to be ready

set -e

HOST="${NEBULA_HOST:-localhost}"
PORT="${NEBULA_PORT:-9669}"
MAX_ATTEMPTS="${MAX_ATTEMPTS:-30}"
SLEEP_SECONDS="${SLEEP_SECONDS:-2}"

echo "Waiting for NebulaGraph at ${HOST}:${PORT}..."

attempt=0
while [ $attempt -lt $MAX_ATTEMPTS ]; do
  if nc -z "$HOST" "$PORT" 2>/dev/null; then
    echo "NebulaGraph is ready!"
    exit 0
  fi

  attempt=$((attempt + 1))
  echo "Attempt $attempt/$MAX_ATTEMPTS - waiting ${SLEEP_SECONDS}s..."
  sleep $SLEEP_SECONDS
done

echo "ERROR: NebulaGraph not ready after $MAX_ATTEMPTS attempts"
exit 1
