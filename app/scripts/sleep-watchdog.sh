#!/bin/sh
set -eu
heartbeat="$HOME/Library/Application Support/Tivvel/heartbeat"
if pmset -g | grep -q 'SleepDisabled[[:space:]]*1'; then
  now=$(date +%s)
  stamp=0
  [ -f "$heartbeat" ] && stamp=$(stat -f %m "$heartbeat" 2>/dev/null || echo 0)
  if [ $((now - stamp)) -gt 120 ]; then sudo -n /usr/bin/pmset -a disablesleep 0 || true; fi
fi
