#!/bin/sh
set -e

# Required for AppArmor and nested dockerd.
export container=docker

if [ -d /sys/kernel/security ] && ! mountpoint -q /sys/kernel/security; then
  mount -t securityfs none /sys/kernel/security || {
    echo >&2 'Could not mount /sys/kernel/security.'
    echo >&2 'AppArmor detection and --privileged mode might break.'
  }
fi

if ! mountpoint -q /tmp; then
  mount -t tmpfs none /tmp
fi

# cgroup v2: enable nesting so nested containers can use memory/io limits.
# https://github.com/moby/moby/blob/master/hack/dind
if [ -f /sys/fs/cgroup/cgroup.controllers ]; then
  mkdir -p /sys/fs/cgroup/init
  while ! {
    xargs -rn1 < /sys/fs/cgroup/cgroup.procs > /sys/fs/cgroup/init/cgroup.procs 2>/dev/null || :
    sed -e 's/ / +/g' -e 's/^/+/' < /sys/fs/cgroup/cgroup.controllers \
      > /sys/fs/cgroup/cgroup.subtree_control
  }; do
    sleep 0.1
  done
fi

mount --make-rshared /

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
