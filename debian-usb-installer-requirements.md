# Requirements: unattended Debian installation from a USB stick

Status: 2026-12-26. Nothing described here has been tested.

"Must" marks a requirement. "Nice to have" marks something to include only if it costs little effort.

## 1. Goal

A person inserts a USB stick into a machine and triggers a reboot. Debian is installed without keyboard, screen or further input. The machine powers off when the installation has finished successfully.

## 2. Guiding rule

The installation delivers only what is needed to reach the machine and to install software in the standard Debian way. Deviate from this only if following it would cost a large effort. If in doubt, choose the standard Debian installation behaviour and add no software.

## 3. Scope

**In scope:** building the installation image, BIOS/UEFI setup (separate section), OS installation, a cleanup step.

**Out of scope:**
- Installing application software (for example Git, Java, Claude Code).
- Automated verification.
- Automated control from the host (the Windows machine).
- Messages written for end users, and machine-readable output.
- Legacy BIOS boot, ARM, machines with more than one internal disk.

## 4. Target hardware

- Must: x86_64 PCs with UEFI and one internal disk.
- Must be tested on: HP t630 thin client.
- The stick goes into an external USB port; the t630 does not boot from its internal port.

## 5. Image build

- Must: a build script runs in a Debian 13 ("trixie", stable at the time of writing) container. The host is Windows with WSL and Rancher Desktop. Assumption: Rancher Desktop is configured so that `docker` commands work.
- Writing the finished image to the stick may happen on Windows.
- Building may use the internet.
- Must: everything the installation needs is on the stick, including required hardware firmware.

### Configuration file (input to the build)

| Parameter | Required | Default |
|---|---|---|
| SSH public key of the user | yes | none |
| Hostname | no | nice to have: `deb-<random>`; otherwise `debian` (assumption) |
| Keyboard layout | no, and supporting it is optional | US |
| Temporary `root` password (stored as a hash) | no | none, so no password login. A strong password is assumed. |

Fixed settings: language English only, time zone UTC.

## 6. BIOS/UEFI setup (manual, once per machine)

- A keyboard and screen may be used.
- Boot in UEFI mode, USB before the internal disk.
- Secure Boot is not a requirement. Choose whichever setting makes the build and installation easier.
- Must: with this boot order, inserting the stick and rebooting starts the installation, regardless of what is on the internal disk.
- Before a reinstallation, the user checks the boot order and corrects it if necessary (the installed Debian may have put itself first). Keyboard and screen may be used for this.

## 7. Installation

- Must: start automatically from the stick's boot menu.
- Must: erase the internal disk without asking. This is intended.
- Must: never select the USB stick as the target disk.
- Partitioning: all files in one partition (the Debian installer's scheme of that name).
- Must: with more than one internal disk, stop without erasing anything and report the reason (see "Debugging").
- Must: need no server and no internet access.
- Must: power off after successful completion of both parts, and only then. This is the signal that the stick can be removed.
- Once the machine has powered off, switching it on again with the stick still in installs again.
- Must: use standard Debian installer functions wherever possible.
- Must: part 1 is very reliable on tested hardware, first of all the HP t630. Part 2 may carry more risk (parts: see below).

### Boots and parts

| Boot | What runs | Triggered by | SSH |
|---|---|---|---|
| 1 | Installer from the stick | The user, rebooting with the stick inserted | Not available |
| 2 | Installed system, for the first time; stick still inserted. Ends by powering off. | The installer | Available once the SSH server has started |
| 3 | Installed system | The user, pressing the power button after removing the stick | Available |

The installation has two parts. The dividing line is the moment SSH login with the configured key becomes possible, during boot 2.

| Part | From | To | Content | Access for debugging |
|---|---|---|---|---|
| 1 | Start of boot 1 | SSH login with the key is possible in boot 2 | Standard Debian installation, SSH server and key, then the normal Debian startup. No own steps during the startup of boot 2. Kept short and conservative. | Screen and keyboard only |
| 2 | SSH login with the key is possible | Power-off at the end of boot 2 | Everything that can be done later: security updates, `unattended-upgrades`, further settings | SSH and logs |

- Must: the installer writes the public key to disk during boot 1, so that SSH accepts it as soon as the SSH server starts.
- Must: none of the steps of part 2 starts before SSH login with the key is possible.
- Must: exactly one reboot, between boot 1 and boot 2.
- Must: that reboot starts the installed system although the stick is still inserted and first in the boot order. Otherwise the installation would repeat endlessly.
- Preferred solution: the installer sets the UEFI variable `BootNext` ("start from this device next time only") to the internal disk. The configured boot order stays unchanged.
- Fallback, if `BootNext` does not work on the t630: a marker on the internal disk that makes the stick start the installed system. Cleanup removes the marker. Until then the stick does not reinstall this machine, and the documentation must say so.

### Debugging

Debuggability is important. The installation is unattended, so the reader of logs and errors is mostly a developer who is fixing the installer.

- No SSH access during the installer (boot 1). This is accepted.
- Must: SSH is available as early as possible in boot 2.
- Must: the logs of boot 1 and of part 2 are readable over SSH during part 2.
- Must: if part 2 fails, the machine stays on, SSH stays available and the reason is in the log.
- Must: if part 1 fails or stops on purpose, the machine stays on. The reason can be read with a screen and keyboard; in boot 1 the running installer offers a command shell on a second console (Alt+F2).
- The temporary password, if configured, is a fallback over SSH for the case that login with the key does not work.
- Must: scripts stay small, with minimal messages.
- Must: how to use the installer and how to debug it is described in documentation outside the scripts, including after how many minutes without power-off to check. That number is set after the first test installations.

### Network

- Wired Ethernet, address by DHCP.
- Nice to have: installation and SSH work in a local network without internet access.
- The user finds the machine's address in the router's device list.

## 8. Installed system

- Must: Debian base system and SSH server. The "standard system utilities" selection is left out.
- Must: `ca-certificates`.
- Must: `apt` configured with Debian's package sources, also after an installation without internet access.
- Must: `unattended-upgrades` installed and enabled for security updates.
- Must: if the internet is reachable during installation, install available security updates; if not, continue without failing.
- Must: `root` login over SSH with the configured key.
- Must: if the temporary `root` password is configured, it allows `root` login at the keyboard and over SSH, from the first boot until cleanup.
- Must: without a configured temporary password, password login over SSH is disabled from the first boot.
- Must: after cleanup there are no usable passwords and password login over SSH is disabled.
- Must: `sudo` is not installed.
- Nice to have: the SSH server has exactly one host key, RSA with 4096 bits, so that little has to be transferred to give a new installation the same identity.
- A normal (non-root) user is optional. If created, it uses the same key.
- Must: nothing added only for the installation remains after cleanup (section 10).

## 9. Verification (manual)

After unplugging the stick, the user presses the power button and checks the system. Suggested checks:

- SSH login with the key works.
- `sudo` is not installed.
- `apt update` succeeds (needs internet).
- `unattended-upgrades` is active.

## 10. Cleanup

- Separate step after verification, which the user may delay or skip for debugging.
- Must: the user starts it once from the host; it then runs without further input. A script or program on the host may send several commands over SSH.
- Scripts may be stored on the machine temporarily; cleanup removes them.
- Removes the installation logs (including `/var/log/installer`) and any other installation-only files.
- Disables the temporary `root` password and password login over SSH.
- Removes the marker, if the fallback solution is used.
- Afterwards, password login is refused.

## 11. Future goals (not in scope now)

- Automate verification.
- Pass existing SSH host keys in through the configuration file, so that a reinstalled machine keeps its identity.
- Automate control from the host, with a person only plugging and unplugging the stick and pressing the power button. Messages for people can be added as a layer there.
- Make the output of scripts and logs machine-readable.
- The controller on the host watches the installation: it tries to connect over SSH, detects the start of part 2 and then monitors the logs. A successful connection alone does not identify part 2, because SSH also answers in boot 3, and possibly from a system that was on the machine before boot 1.
- Implement as much of the logic in Java as possible.

## 12. Open technical points

1. **`BootNext` on the t630.** Test whether the firmware honours it. If not, use the marker (section 7).
2. **Boot order after installation.** The Debian installer normally puts its own entry first in the UEFI boot order. Test on the t630 whether this happens; section 6 covers it with a manual check.
3. **Changed SSH host key.** For now, after a reinstallation, remove the old key on the host (`ssh-keygen -R <address>`).
