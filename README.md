# wit.thraelar

Ansible role for WIT managed desktop workstations. The existing Ubuntu and
Pop!_OS desktop package path is retained; the role also contains the Omarchy
first-enrollment, baseline, controlled-update and readiness logic used by the
`thraelar` inventory group.

The role is not a general workstation installer. Omarchy enrollment starts
from a manually prepared phase-0 target and does not replace the operating
system, manage `/usr/share/omarchy`, roll back a failed Omarchy update, or
perform power operations outside the update reboot policy.

## Supported targets

- Ubuntu and Pop!_OS major versions `22` and `24` for the original desktop
  package path.
- Omarchy and compatible Arch-family fact shapes for the enrollment and
  update paths. Detection is additive and also accepts the `/usr/bin/omarchy`
  marker for real installations whose inherited facts still report plain
  Archlinux.

Unsupported distributions fail in the initial support check. Real Omarchy
fact spelling, update behavior, sudo helper behavior and post-reboot access
still require canary verification; disposable Molecule coverage does not
prove those upstream details.

## Major behavior

### Existing Ubuntu/Pop!_OS path

On Ubuntu and Pop!_OS the role installs its configured desktop package set and
related GUI/browser components. That path remains distribution-gated and is
not used for Arch-family targets.

### Omarchy enrollment

The bootstrap tasks are intentionally stage-oriented:

1. Preflight validates required non-secret inventory data and controller key
   material without exposing secret values.
2. The controller public key is installed for the `aedar` management account.
3. The ownership proof is written as `/etc/thraelar-owned` with the SHA256
   public-key fingerprint.
4. Omarchy's passwordless-sudo helper is invoked for the `aedar` account.
5. Password SSH and password authentication are hardened only after key-only
   validation succeeds.
6. The temporary bootstrap password is locked at the controlled transition
   point.

`bootstrap-access.yml` reports the failed stage and last completed stage. It
does not attempt automatic rollback; partial bootstrap state is deliberately
preserved for operator inspection.

### Omarchy baseline and user defaults

The Arch-family baseline installs the configured official-repository packages
with pacman. `user-defaults.yml` copies curated Omarchy configuration files
into the configured primary desktop user's home only when the destination
file is absent. Existing user files are not overwritten.

### Controlled update

`update.yml` is separate from ordinary baseline convergence. It creates a
temporary passwordless sudoers grant for the primary desktop user, runs the
Omarchy-native update as that user with the unattended environment and a gum
fallback shim, removes the temporary grant in all outcomes, and evaluates the
reboot-needed probe. A reboot is permitted only when the marker exists and no
blocking graphical or SSH sessions are reported by the probe layer. Ordinary
`site`/`provision` convergence never performs the controlled update.

### Readiness validation

`readiness.yml` validates enrollment state, baseline package presence,
management-account access properties and the expected post-enrollment system
shape. `prepare-check.yml` at repository level uses this role path as the
operator-facing readiness check.

## Important variables

Inventory-owned values are documented in the parent repository. Important
role-level inputs include:

| Variable | Purpose |
| --- | --- |
| `thraelar_desktop_user` | Primary Omarchy desktop user used for user defaults and controlled update execution. |
| `thraelar_ansible_public_key` | Controller public key installed for `aedar`. |
| `thraelar_ssh_public_key_fingerprint` | SHA256 fingerprint written to the ownership proof. |
| `thraelar_baseline_packages` | Official-repository baseline packages for Arch-family targets. |
| `thraelar_reboot_required_marker` | Probe/marker path used by the controlled update reboot policy. |
| `thraelar_update_idle_timeout` | Maximum time to wait for blocking sessions to end. |

Exact defaults and internal variables are in `defaults/main.yml`; the binding
inventory contract is in the parent repository's `group_vars/` and
`host_vars/.tpl/` files.

## Probe scripts and test shims

The probe scripts in `files/` separate reboot-needed, blocking-session and
idle-wait decisions from the update flow. They are designed so disposable
Molecule scenarios can replace system-dependent behavior through PATH shims
without editing the role. The parent repository contains the shim harness and
the `molecule/provisioning` scenario.

## Testing

Run role regression tests from this role directory:

```bash
molecule test
```

The default scenario uses disposable Docker instances only. It must never
target the live inventory. Repository-level provisioning coverage is run from
the parent repository with `make test` or the explicit Molecule scenario.

## License

MIT

## Author

Manfred Wisniewski - WIT Solutions
