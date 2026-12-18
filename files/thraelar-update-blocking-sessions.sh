#!/usr/bin/env bash
# Probe: count sessions of the primary desktop user that must block an
# update-required reboot: active graphical (wayland/x11) sessions of class
# user, or active local-seat console TTY sessions. SSH management sessions
# never block. Usage: thraelar-update-blocking-sessions.sh <desktop-user>
# Prints the count; exit 0 when blockers exist, 1 when none.
set -u

user="${1:?desktop user required}"
blocking=0

if ! command -v loginctl >/dev/null 2>&1; then
  echo "loginctl unavailable" >&2
  exit 2
fi
if ! sessions_output="$(loginctl list-sessions --no-legend 2>/dev/null)"; then
  echo "loginctl session listing failed" >&2
  exit 2
fi

while read -r session _; do
  [ -n "$session" ] || continue
  name="$(loginctl show-session "$session" -p Name --value 2>/dev/null)"
  class="$(loginctl show-session "$session" -p Class --value 2>/dev/null)"
  type="$(loginctl show-session "$session" -p Type --value 2>/dev/null)"
  active="$(loginctl show-session "$session" -p Active --value 2>/dev/null)"
  seat="$(loginctl show-session "$session" -p Seat --value 2>/dev/null)"
  remote="$(loginctl show-session "$session" -p Remote --value 2>/dev/null)"
  [ "$name" = "$user" ] || continue
  [ "$class" = "user" ] || continue
  [ "$active" = "yes" ] || continue
  if [ "$type" = "wayland" ] || [ "$type" = "x11" ]; then
    blocking=$((blocking + 1))
  elif [ "$type" = "tty" ] && [ -n "$seat" ] && [ "$remote" = "no" ]; then
    blocking=$((blocking + 1))
  fi
done <<< "$sessions_output"

echo "$blocking"
[ "$blocking" -gt 0 ] && exit 0
exit 1
