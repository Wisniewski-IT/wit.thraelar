#!/usr/bin/env bash
# Probe: does the system need a reboot after an Omarchy update?
# Usage: thraelar-update-reboot-needed.sh <desktop-user> <desktop-home>
# Exit 0 and print reasons when a reboot is required; exit 1 when not.
set -u

user="${1:?desktop user required}"
home="${2:?desktop home required}"
reasons=()

# Signal 1: the running kernel is no longer installed on disk (kernel update).
if [ ! -e "/usr/lib/modules/$(uname -r)/modules.builtin" ]; then
  reasons+=("running-kernel-not-installed")
fi

# Signal 2: Omarchy's reboot-required marker for the primary desktop user.
if [ -e "${home}/.local/state/omarchy/reboot-required" ]; then
  reasons+=("omarchy-reboot-required-marker")
fi

# Signal 3: the running Hyprland executable of the desktop user was replaced.
while IFS= read -r pid; do
  exe="$(readlink "/proc/${pid}/exe" 2>/dev/null || true)"
  case "$exe" in
    *deleted*) reasons+=("hyprland-deleted-binary"); break ;;
  esac
done < <(pgrep -u "$user" -x Hyprland 2>/dev/null)

if [ "${#reasons[@]}" -gt 0 ]; then
  printf '%s\n' "${reasons[@]}"
  exit 0
fi
exit 1
