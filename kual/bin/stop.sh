#!/bin/sh
set -eu
if pidof kindle-airprint >/dev/null 2>&1; then
    kill $(pidof kindle-airprint) 2>/dev/null || true
    sleep 1
    echo "kindle-airprint stopped"
else
    echo "kindle-airprint is not running"
fi
