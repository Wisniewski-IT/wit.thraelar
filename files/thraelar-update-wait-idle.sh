#!/usr/bin/env bash
# Probe: wait until the primary desktop user has no blocking interactive
# sessions (active graphical or local-seat console TTY), at most <timeout>
# seconds. Usage: thraelar-update-wait-idle.sh <user> <timeout> <interval>
# Exit 0 when the machine became idle in time; exit 1 on timeout.
set -u

user="${1:?desktop user required}"
timeout="${2:?timeout seconds required}"
interval="${3:?interval seconds required}"
probe_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

end=$((SECONDS + timeout))
while [ "$SECONDS" -lt "$end" ]; do
  "${probe_dir}/thraelar-update-blocking-sessions.sh" "$user" >/dev/null 2>&1
  probe_rc=$?
  if [ "$probe_rc" -eq 1 ]; then
    echo "idle"
    exit 0
  fi
  if [ "$probe_rc" -ne 0 ]; then
    echo "unknown"
    exit 2
  fi
  sleep "$interval"
done

echo "busy"
exit 1
