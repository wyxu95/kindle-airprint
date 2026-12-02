#!/bin/sh
set -eu
dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
bin="$dir/bin/kindle-airprint"

if pidof kindle-airprint >/dev/null 2>&1; then
    echo "kindle-airprint is already running"
    exit 0
fi

# Grant cap_net_bind_service when on ext4 (/mnt/userstore) so non-root user 'framework' can bind :631.
if [ "$(id -u)" -eq 0 ] && [ -x /usr/sbin/setcap ]; then
    /usr/sbin/setcap cap_net_bind_service=+ep "$bin" 2>/dev/null || true
fi

if id framework >/dev/null 2>&1 && /usr/sbin/getcap "$bin" 2>/dev/null | grep -q cap_net_bind_service; then
    su -s /bin/sh -c "cd '$dir' && setsid '$bin' </dev/null >/tmp/kindle-airprint.log 2>&1 &" framework
else
    setsid "$bin" </dev/null >/tmp/kindle-airprint.log 2>&1 &
fi
sleep 1
echo "kindle-airprint started on port ${KINDLE_AIRPRINT_PORT:-631}"
