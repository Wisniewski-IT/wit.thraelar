#!/usr/bin/env bash
# Probe: does the system need a reboot after an Omarchy update?
# Usage: thraelar-update-reboot-needed.sh <desktop-user> <desktop-home>
# Exit 0 and print reasons when a reboot is required; exit 1 when not.
set -u

user="${1:?desktop user required}"
home="${2:?desktop home required}"
reasons=()

# Signal 1: the running kernel's modules.builtin is absent or no longer
# package-owned on disk (kernel update). This mirrors omarchy-update-restart.
kernel_modules_path="${OMARCHY_KERNEL_MODULES_PATH:-/usr/lib/modules}"
kernel_builtin="${kernel_modules_path}/$(uname -r)/modules.builtin"
if [ ! -e "$kernel_builtin" ] || ! pacman -Qo -- "$kernel_builtin" >/dev/null 2>&1; then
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
