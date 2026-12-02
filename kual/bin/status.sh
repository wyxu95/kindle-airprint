#!/bin/sh
if pid=$(pidof kindle-airprint 2>/dev/null); then
    echo "Running (PID $pid)"
else
    echo "Stopped"
fi
