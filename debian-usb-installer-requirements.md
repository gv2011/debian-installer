# Requirements: unattended Debian installation from a USB stick

Status: 2026-12-27. For what is implemented and tested, see [implementation-status.md](implementation-status.md).

"Must" marks a requirement. "Nice to have" marks something to include only if it costs little effort.

## Terms

| Term            | Meaning                                                                                                                                                    |
|-----------------|------------------------------------------------------------------------------------------------------------------------------------------------------------|
| User            | The person who installs Debian on a target system.                                                                                                         |
| Controller      | The computer on which the user builds the installer image, and from which the user later carries out the setup, the verification and the cleanup over SSH. |
| Target system   | The computer on which the user installs Debian, including the software that runs on it, be that its BIOS or Debian.                                        |
| Target OS       | The Debian installed on the target system.                                                                                                                 |
| Installer image | The file that contains the Debian installer and our files, and is copied to the USB stick.                                                                 |
| Installation    | The whole process, from preparing the target system until cleanup has succeeded.                                                                           |
| Setup script    | Our script that the user starts on the controller at the beginning of phase 2.                                                                             |
| Phase           | One of the three parts of the installation, defined in [boots-and-phases.md](boots-and-phases.md).                                                         |

## 1. Goal

The user inserts a USB stick into a target system and reboots it. The Debian installer then installs the target OS without keyboard, screen or further input. After that, the user starts the setup script, verification and cleanup on the controller.

## 2. Guiding rule

The installation delivers only what is needed to reach the target system and to install software in the standard Debian way. Deviate from this only if following it would cost a large effort. If in doubt, choose the standard Debian installation behaviour and add no software.

## 3. Scope

**In scope:** building the installer image, BIOS/UEFI setup (separate section), OS installation, a setup script, a verification script, a cleanup step.

**Out of scope:**
- Installing application software (for example Git, Java, Claude Code).
- Automated control by the controller.
- Messages written for end users, and machine-readable output.
- Legacy BIOS boot, ARM, target systems with more than one internal disk.

## 4. Target systems

- Must: x86_64 PCs with UEFI and one internal disk.
- Must be tested on: HP t630 thin client.
- The stick goes into an external USB port; the t630 does not boot from its internal port.

## 5. Image build

- Must: a build script runs in a Debian 13 ("trixie", stable at the time of writing) container. The controller runs Windows with WSL and Rancher Desktop. Assumption: Rancher Desktop is configured so that `docker` commands work.
- The build uses disc 1 of the DVD set of the latest Debian 13 release, so that the Debian installer finds its packages on the stick.
- Writing the finished image to the stick may happen on Windows.
- Building may use the internet.
- Must: everything phase 1 needs is on the stick, including required hardware firmware.

### Configuration file (input to the build)

| Parameter                                    | Required                          | Default                                                            |
|----------------------------------------------|-----------------------------------|--------------------------------------------------------------------|
| SSH public key of the user                   | yes                               | none                                                               |
| Hostname                                     | no                                | nice to have: `deb-<random>`; otherwise `debian` (assumption)      |
| Keyboard layout                              | no, and supporting it is optional | US                                                                 |
| Temporary `root` password (stored as a hash) | no                                | a random password that nobody knows. A strong password is assumed. |

Fixed settings: language English only, time zone UTC.

## 6. BIOS/UEFI setup (manual, once per machine)

- A keyboard and screen may be used.
- Boot in UEFI mode, USB before the internal disk of the target system.
- Secure Boot is not a requirement. Choose whichever setting makes the build and installation easier.
- Must: with this boot order, inserting the stick and rebooting starts the installation, regardless of what is on the internal disk of the target system.
- Before a reinstallation, the user changes the boot order back to USB first, because the target OS puts itself first. Keyboard and screen may be used for this.

## 7. Installation

- Must: start automatically from the stick's boot menu.
- Must: erase the internal disk of the target system without asking. This is intended.
- Must: never select the USB stick as the disk to install on.
- Partitioning: all files in one partition (the Debian installer's scheme of that name).
- Must: with more than one internal disk, stop without erasing anything and report the reason (see "Debugging").
- Must: the Debian installer needs no server and no internet access. Phase 2 needs internet access.
- Must: phase 1 contains only what cannot wait until SSH is available.
- Must: use standard Debian installer functions wherever possible.
- Must: phase 1 is very reliable on tested hardware, first of all the HP t630. Phase 2 may carry more risk.

### Boots and phases

The boots and phases of the installation are defined in [boots-and-phases.md](boots-and-phases.md).

- Must: the Debian installer writes the public key to disk in boot 2, so that SSH accepts it as soon as the SSH server starts.
- Must: no own step runs during the startup of the target OS. The user starts the setup script on the controller, once SSH login is possible.
- Must: the Debian installer ends with a reboot (boot 3), and that reboot starts the target OS although the stick is still inserted. The stick can be removed at any time from boot 3 on.
- The installer relies on Debian putting its own entry first in the UEFI boot order. It does nothing else for this.
- Accepted risk: on a target system where this fails, the reboot starts the stick again and the installation repeats endlessly, erasing the disk each time. Removing the stick ends the loop.

### Debugging

Debuggability is important. The installation is unattended, so the reader of logs and errors is mostly a developer who is fixing the installer.

- No SSH access while the Debian installer runs (boot 2). This is accepted.
- Must: SSH is available as early as possible in boot 3.
- Must: the logs of the Debian installer are readable over SSH during phase 2.
- Must: if the setup script fails, it does not reboot, shows the reason on the controller, and can be started again.
- Must: if the Debian installer fails or stops on purpose, the target system stays on. The reason can be read with a screen and keyboard; in boot 2 the running installer offers a command shell on a second console (Alt+F2).
- The temporary password, if configured, is a fallback over SSH for the case that login with the key does not work.
- Must: scripts stay small, with minimal messages.
- Must: how to use the installer and how to debug it is described in documentation outside the scripts, including after how many minutes without SSH access to check. That number is set after the first test installations.

### Network

- Wired Ethernet, address by DHCP.
- The local network resolves the host name of the target system.
- Phase 2 needs internet access.
- The user finds the target system's address in the router's device list.

## 8. Target OS

- Must: Debian base system and SSH server. The "standard system utilities" selection is left out.
- Must: `ca-certificates`.
- Must: the setup script configures `apt` with Debian's package sources.
- Must: the setup script installs `unattended-upgrades` and enables it for security updates.
- Must: `unattended-upgrades` keeps Debian's default choice of updates: security updates and point releases.
- Must: if an update requires a reboot, `unattended-upgrades` reboots the target system at 03:00 UTC without asking. This deviates from the Debian default, because a kernel security fix takes effect only after a reboot.
- Must: the user can run the build, setup, verification and cleanup scripts again.
- Must: the setup script installs the available security updates. Without access to Debian's servers, the setup script fails, and the user can start it again.
- Must: `root` login over SSH with the configured key.
- Must: if the temporary `root` password is configured, it allows `root` login at the keyboard and over SSH, from the first boot until cleanup.
- Must: without a configured temporary password, `root` has a random password that nobody knows, until cleanup.
- Must: after cleanup there are no usable passwords and password login over SSH is disabled.
- Must: `sudo` is not installed.
- Nice to have: the SSH server has exactly one host key, RSA with 4096 bits, so that little has to be transferred to give a new installation the same identity.
- A normal (non-root) user is optional. If created, it uses the same key.
- Must: nothing added only for the installation remains after cleanup (section 10).

## 9. Verification

After boot 4, the user starts a verification script on the controller. It checks the target system over SSH and changes nothing on it. It works before and after cleanup. It includes these checks:

- SSH login with the key works.
- `sudo` is not installed.
- Debian's package sources are configured.
- `unattended-upgrades` is active.
- The setup script succeeded.

## 10. Cleanup

- Separate step after verification, which the user may delay or skip for debugging.
- Must: the user starts it once on the controller; it then runs without further input. A script or program on the controller may send several commands over SSH.
- Scripts may be stored on the target system temporarily; cleanup removes them.
- Removes the installation logs (including `/var/log/installer`) and any other installation-only files.
- Removes the `root` password and disables password login over SSH.
- Afterwards, password login is refused.

## 11. Future goals (not in scope now)

- Build the system ourselves instead of using the DVD image, so that all security updates are installed before the target system is connected to the internet.
- Support Debian 14.
- Start the verification without a person.
- Pass existing SSH host keys in through the configuration file, so that a reinstalled target system keeps its identity.
- Automate the work of the controller, with the user only plugging and unplugging the stick and pressing the power button. Messages for people can be added as a layer there.
- Make the output of scripts and logs machine-readable.
- A program on the controller watches the installation: it tries to connect over SSH, detects the start of phase 2 and then starts the setup script. A successful connection alone does not identify phase 2, because SSH also answers in boot 4, and possibly from an operating system that was on the target system before boot 2.
- Implement as much of the logic in Java as possible.

## 12. Open technical points

1. **Boot order after installation.** On the HP t630, Debian put itself first (seen once, 2026-12-26).
2. **Changed SSH host key.** For now, after a reinstallation, remove the old key on the controller (`ssh-keygen -R <address>`).
