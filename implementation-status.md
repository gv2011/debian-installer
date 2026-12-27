# Implementation status

**Status: installed successfully; some parts are not yet tested.**

As of 2026-12-27. Compared with [the requirements](debian-usb-installer-requirements.md).

On 2026-12-27, an installation on an HP t630 succeeded: installation, setup,
verification and cleanup.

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

## Confirmed

| Requirement (section)                                  | Remark                                    |
|--------------------------------------------------------|-------------------------------------------|
| Build script runs in a Debian 13 container (5)         | Successful build                          |
| Installation starts automatically from the stick (7)   | On the HP t630                            |
| Restart into the installed system (7)                  | Debian put itself first in the boot order |
| Repeated installations on the same target system (4)   | On the HP t630                            |
| SSH login with the key and configuration values (5, 8) | `verify-installation.sh`                  |
| `sudo` is not installed (8)                            | `verify-installation.sh`                  |
| Debian package sources are configured (8)              | `verify-installation.sh`                  |
| `unattended-upgrades` installed and enabled (8)        | `verify-installation.sh`                  |
| Security updates, then reboot (7, 8)                   | `setup-installation.sh`                   |
| Verification before cleanup (9)                        | `verify-installation.sh`                  |
| Cleanup step (10)                                      | `cleanup-installation.sh`                 |

## Implemented, not yet tested

| Requirement (section)                        | Remark                                               |
|----------------------------------------------|------------------------------------------------------|
| Automatic reboot (8)                         | The setting is verified; no such reboot was observed |
| Verification after cleanup (9)               |                                                      |
| Random password if none is configured (5, 8) | Added on the day of the test                         |
| Cleanup deletes `/etc/shadow-`               | Added on the day of the test                         |

## Not tested

| Requirement (section)                            | Remark                                 |
|--------------------------------------------------|----------------------------------------|
| Debian installer without internet access (5, 7)  | Includes the firmware for the hardware |
| The stick is never the target disk (7)           | Tested with simulated disks only       |
| Stop if there is more than one internal disk (7) | Tested with simulated disks only       |

## Not done

| Requirement (section)                                     | Remark                             |
|-----------------------------------------------------------|------------------------------------|
| Time after which to check a target system without SSH (7) | To be set after test installations |
| Exactly one SSH host key, RSA 4096 bits (8)               | Nice to have                       |
| Random host name `deb-<random>` (5)                       | Nice to have                       |

## Known bugs
 * Wrong host key after reinstallation is not properly detected by script.
 * Wrong message about host key problem when trying to run verify-installation.sh too early after boot 4.   

## Reboot after the Debian installer

The installer relies on Debian putting itself first in the UEFI boot order. If
it fails to do so on a target system, expect an installation loop: the USB stick starts
again, and the Debian installer erases the disk again.
