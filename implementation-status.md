# Implementation status

**Status: implemented, not yet tested.**

As of 2026-12-27. Compared with [the requirements](debian-usb-installer-requirements.md).

An earlier version has been installed on an HP t630. It had no setup script, no
package sources, no cleanup step, and automatic updates were switched off.
Nobody has built or installed an image of the current version.

## Known limitation

No program for keeping the clock right is installed. On the HP t630, the clock
was at least 6 minutes slow (2026-12-26).

## The target system after installation

| Property            | Expected state after installation and cleanup                                         |
|---------------------|---------------------------------------------------------------------------------------|
| Operating system    | Debian 13 (trixie), from the DVD image, with current security updates                 |
| Software            | Base system, SSH server, `ca-certificates`, `unattended-upgrades` and what these need |
| Not installed       | `sudo`, the "standard system utilities" selection, application software               |
| Disk                | Internal disk erased; all files in one partition, plus EFI and swap partitions        |
| Host name           | `HOSTNAME` from `installer.conf`, by default `debian`                                 |
| Language, time zone | English (`en_US.UTF-8`), UTC                                                          |
| Keyboard            | `KEYBOARD` from `installer.conf`, by default US                                       |
| Network             | Wired, address assigned by DHCP                                                       |
| Accounts            | `root` only, without password after cleanup                                           |
| Login               | SSH with the key from `installer.conf`. No password login after cleanup               |
| Package sources     | trixie, trixie-updates, trixie-security                                               |
| Security updates    | Installed automatically, reboot at 03:00 UTC if needed                                |

Between installation and cleanup, the installation logs are in
`/var/log/installer`, and SSH accepts the `root` password: the configured one, or
otherwise a random one that nobody knows.

## Implemented, not yet tested

| Requirement (section)                           | How                                   |
|-------------------------------------------------|---------------------------------------|
| Debian package sources are configured (8)       | setup script, `debian.sources`        |
| `unattended-upgrades` installed and enabled (8) | setup script                          |
| Security updates, then reboot (7, 8)            | setup script                          |
| Automatic reboot (8)                            | setup script, `automatic-reboot.conf` |
| Verification before and after cleanup (9)       | `verify-installation.sh`              |
| Cleanup step (10)                               | `cleanup-installation.sh`             |
| Documentation of use and debugging (7)          | `README.md`, `boots-and-phases.md`    |

## Confirmed with the earlier version

| Requirement (section)                                  | Remark                                                |
|--------------------------------------------------------|-------------------------------------------------------|
| Build script runs in a Debian 13 container (5)         | Successful build                                      |
| Installation starts automatically from the stick (7)   | On the HP t630                                        |
| Restart into the installed system (7)                  | Debian put itself first in the boot order (seen once) |
| SSH login with the key and configuration values (5, 8) | `verify-installation.sh`                              |
| `sudo` is not installed (8)                            | `verify-installation.sh`                              |

## Not tested with any version

| Requirement (section)                                | Remark                                 |
|------------------------------------------------------|----------------------------------------|
| Debian installer without internet access (5, 7)      | Includes the firmware for the hardware |
| The stick is never the target disk (7)               | Tested with simulated disks only       |
| Stop if there is more than one internal disk (7)     | Tested with simulated disks only       |
| Repeated installations on the same target system (4) |                                        |

## Not done

| Requirement (section)                                     | Remark                             |
|-----------------------------------------------------------|------------------------------------|
| Time after which to check a target system without SSH (7) | To be set after test installations |
| Exactly one SSH host key, RSA 4096 bits (8)               | Nice to have                       |
| Random host name `deb-<random>` (5)                       | Nice to have                       |

## Reboot after the Debian installer

The installer relies on Debian putting itself first in the UEFI boot order. If
it fails to do so on a target system, expect an installation loop: the USB stick starts
again, and the Debian installer erases the disk again.
