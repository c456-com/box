#!/bin/sh
set -e

docker-entrypoint.sh dockerd &
tries=0
until docker info >/dev/null 2>&1; do
  tries=$((tries + 1))
  if [ "$tries" -ge 60 ]; then
    echo "dockerd failed to start within 60 seconds" >&2
    exit 1
  fi
  sleep 1
done

exec /usr/sbin/sshd -D -e
