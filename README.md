# debian-installer

Tool for a partly automated installation of Debian on a target system (see below)
from a second computer ("controller", see below).

**The installation erases the internal disk of the target system without
asking.**

The user who installs Debian with this tool gets a small Debian system that
accepts SSH logins with the user's key and installs security updates by itself.
The installation ends when the verification and the cleanup have succeeded. The
[requirements](debian-usb-installer-requirements.md#1-goal) state the goal in
detail. The [implementation status](implementation-status.md) states what has
been tested: nobody has installed a target system with the current version yet.

## Participants

The user does not install the target system from a USB stick alone. The user
needs a second computer, the controller, to create the content of the USB stick
and, later, to set up, verify and clean up the target system over the network.

| Term             | Meaning                                                                                                                                                                                                                                           |
|------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| User             | The person who installs Debian on a target system.                                                                                                                                                                                                |
| Controller       | The computer on which the user builds the installer image, and from which the user later carries out the setup, the verification and the cleanup over [SSH](https://en.wikipedia.org/wiki/Secure_Shell).                                          |
| Target system    | The computer on which the user installs Debian, including the software that runs on it (BIOS or Debian).                                                                                                                                          |
| Target OS        | The Debian installed on the target system.                                                                                                                                                                                                        |
| BIOS             | The firmware of the target system, here [UEFI](https://en.wikipedia.org/wiki/UEFI).                                                                                                                                                               |
| Debian installer | Debian's own [installation program](https://www.debian.org/devel/debian-installer/). [GRUB](https://en.wikipedia.org/wiki/GNU_GRUB) starts the Debian installer, and the BIOS starts GRUB when the target system boots from the USB stick.        |
| Installer image  | A [disk image](https://en.wikipedia.org/wiki/Disk_image): one file that contains the Debian installer and our files. The user writes the image to the USB stick. The image contains the configuration and therefore belongs to one target system. |
| USB stick        | The medium from which the target system starts the Debian installer.                                                                                                                                                                              |
| Setup script     | `setup-installation.sh`: the script that the user starts on the controller in phase 2 (see below).                                                                                                                                                |

## Prerequisites

**Controller:**

- Windows with the following programs:
  - [Git Bash](https://gitforwindows.org/). The user runs all scripts in Git
    Bash, in the folder of this file.
  - [Docker](https://en.wikipedia.org/wiki/Docker_(software)), in which
    `build-image.sh` builds the installer image.
- Internet access for building the installer image.
- **An SSH key pair that needs no typed passphrase.** The scripts never ask for a
  passphrase. The private key therefore has either no passphrase, or the user has
  loaded the key into the [SSH agent](https://man.openbsd.org/ssh-agent), a program
  that keeps unlocked keys in memory.

**Target system:**

- A 64-bit PC (x86_64) with UEFI and exactly one internal disk.
- BIOS settings that let the target system boot from the USB stick. For an
  HP t630, see [BIOS configuration](hp-t630-bios-configuration.md).

**Network:**

- The target system has a wired connection with automatic address assignment
  (DHCP).
- The controller reaches the target system by its host name. The local network,
  usually the router, has to resolve that name.
- The Debian installer needs no internet access. **The setup script needs
  internet access on the target system.**

## Boots and phases

An installation has three phases:

- **Phase 1:** the user builds the installer image, writes the USB stick and
  starts the target system from the USB stick. The Debian installer then puts the
  target OS on the internal disk of the target system.
- **Phase 2:** the user runs the setup script, which sets up the target OS and
  reboots the target system.
- **Phase 3:** the user runs the verification script and then the cleanup script.

The document [Boots and phases](boots-and-phases.md) explains the phases and
numbers the boots. The text below uses those boot numbers.

## Configuration

Each user and each target system need their own values, above all the public SSH
key of the user. The user writes the values into the file `installer.conf`, which
Git ignores. The file [installer-template.conf](installer-template.conf) lists all
settings with their default values and is a template for
`installer.conf`.

| Setting              | Meaning                                                               | Required |
|----------------------|-----------------------------------------------------------------------|----------|
| `SSH_PUBLIC_KEY`     | The public key of the user, which the target OS accepts for `root`.   | yes      |
| `HOSTNAME`           | The host name of the target system. Default: `debian`.                | no       |
| `KEYBOARD`           | The keyboard layout of the target system. Default: `us`.              | no       |
| `ROOT_PASSWORD_HASH` | The hash of a temporary password for `root`, valid until the cleanup. | no       |

A temporary password lets the user log in if the login with the key fails.
`ROOT_PASSWORD_HASH` takes a
[password hash](https://en.wikipedia.org/wiki/Cryptographic_hash_function) in the
[SHA-512 crypt](https://en.wikipedia.org/wiki/Crypt_(C)) format, which starts
with `$6$`. The [password tool](#auxiliary-tool) `make-password.sh` creates a suitable
hash.

Without a configured hash, `build-image.sh` uses the hash of a random password
that nobody keeps, and the cleanup removes that password. The reason: the Debian
installer documents no way to set up `root` as the only account without a
password.

## Controls

The user starts four scripts on the controller. The console output of each script
ends with a line that states success or failure. The user can run each of the
four scripts again; each description states what a further run does.

### build-image.sh

- **Phase:** 1.
- **Needs:** `installer.conf`, Docker and internet access.
- **Effect:** the script creates the installer image from a Debian DVD image and
  our files.
- **Choice of the DVD image:** the script takes disc 1 of the DVD set of the
  latest Debian 13 release from Debian's download directory
  [`current`](https://cdimage.debian.org/debian-cd/current/amd64/iso-dvd/), and
  keeps the download in `cache/`. A DVD image contains the packages for phase 1,
  so that the Debian installer needs no internet access.
- **Result:** the file `out/installer.iso`. The script adds a line with the date
  and the password hash used in the image to `log/root-password-hash.log`. The
  target system is unchanged.
- **Running again:** the script replaces `out/installer.iso`.
- **Console output:** nothing appears for a while after a line `done.`, because
  the script then computes the checksum of the DVD image, a file of about 4 GB.
  The last line is `BUILD SUCCEEDED: out/installer.iso` or `BUILD FAILED`. After
  a failure, a line further up names the reason, in most cases a line that starts
  with `ERROR:`.

```
bash build-image.sh
```

### setup-installation.sh (the setup script)

- **Phase:** 2.
- **Needs:** SSH login to the target system is possible (boot 3), and the target
  system has internet access.
- **Effect:** the script configures Debian's package sources, installs
  the program [Unattended Upgrades](https://github.com/mvo5/unattended-upgrades)
  (package `unattended-upgrades`), switches on its automatic reboot, installs
  the security updates that are currently available, and reboots the target system
  (boot 4).
- **Why `unattended-upgrades`:** the program installs future updates every day
  without a person: security updates and Debian's point releases (numbered
  updates of Debian 13, such as 13.8, which contain mainly security fixes).
- **Automatic reboot:** if an update requires a reboot, for example a new Linux
  kernel, the target system reboots without asking at 03:00 UTC.
- **State after success:** the target system is rebooting with current security
  updates, and future updates and reboots are set up.
- **Running again:** the script installs the updates that are available then,
  and reboots the target system again. If the connection broke during an earlier
  run while packages were being installed, the script can fail; the error message
  then names the repair command.
- **Console output:** the last line is `SETUP SUCCEEDED` or `SETUP FAILED`. The
  message `no SSH connection` shortly after the Debian installer has finished
  usually means that the target system is still starting. The user can start the
  script again, also after any other failure.

```
bash setup-installation.sh
```

### verify-installation.sh

- **Phase:** 3.
- **Needs:** the target OS has started after the setup script (boot 4).
- **Effect:** the script checks the target OS over SSH and changes nothing. The script
  works before and after the cleanup, and after the cleanup expects the state
  that the cleanup produces.
  [Target OS](#target-os) lists what the script checks.
- **State after success:** unchanged.
- **Running again:** possible at any time.
- **Console output:** one line for each check, starting with `ok` or `FAILED`,
  and as the last line `VERIFICATION SUCCEEDED` or `VERIFICATION FAILED`.

```
bash verify-installation.sh
```

### cleanup-installation.sh

- **Phase:** 3.
- **Needs:** SSH login to the target system is possible.
- **Effect:** the script removes what only the installation needed.
- **State after success:** the installation logs and `/etc/shadow-` (a copy of
  the previous password file) are deleted, `root` has no password,
  and the target OS accepts SSH logins with a key only. The installation has
  ended.
- **Running again:** the state of the target system stays the same.
- **Console output:** the last line is `CLEANUP SUCCEEDED` or `CLEANUP FAILED`.

```
bash cleanup-installation.sh
```

## Auxiliary tool

`make-password.sh` creates a random password and the matching hash for
`ROOT_PASSWORD_HASH`. The tool stores nothing and does not take part in the
installation.

```
bash make-password.sh
```

## The installer image and the USB stick

The user copies `out/installer.iso` to the USB stick byte for byte. No script of
this repository does that; the user needs a separate program. Writing erases the
USB stick.

With the program [Rufus](https://rufus.ie/en/), the user **must** select the menu
entry "Write in DD Image mode", which makes the byte-for-byte copy. With the other
entry, "Write in ISO Image mode", Rufus does **not** copy the installer image:
Rufus creates a new file system on the USB stick and copies the files out of the
image. The software does not expect a USB stick made that way.

## Target OS

The table describes the target OS that a complete installation produces. The user
can read from the table what to expect from the target system, in which phase the
property arises, and whether `verify-installation.sh` checks the property.

| Property        | State                                                            | Phase | Checked                             |
|-----------------|------------------------------------------------------------------|-------|-------------------------------------|
| System          | Debian 13 (trixie), without the "standard system utilities"      | 1     | version only                        |
| Disk            | Erased; all files in one partition, plus EFI and swap partitions | 1     | only: no separate `/home` or `/var` |
| Settings        | Language `en_US.UTF-8`, time zone UTC, host name, keyboard       | 1     | yes                                 |
| SSH server      | Installed                                                        | 1     | yes                                 |
| Login           | `root` only, with the user's key                                 | 1     | yes                                 |
| Temporary login | `root` with its password, until the cleanup                      | 1     | yes                                 |
| Certificates    | `ca-certificates`                                                | 1     | yes                                 |
| Package sources | Debian's servers for trixie, trixie-updates and trixie-security  | 2     | security source                     |
| Updates         | `unattended-upgrades` installed and running                      | 2     | yes                                 |
| Reboot          | Automatic at 03:00 UTC, if an update requires a reboot           | 2     | yes                                 |
| Not installed   | `sudo`, a normal user                                            | 1     | yes                                 |
| Not installed   | A program that keeps the clock right                             | 1     | no                                  |

`ca-certificates` contains the certificates of
[certificate authorities](https://en.wikipedia.org/wiki/Certificate_authority),
which programs need to check the identity of HTTPS servers.

## Internal parts

The user never starts the following files. The controls and the Debian installer
use them.

| File                              | Read or run by            | Purpose                                                                                                                                                                                                                                                                                         |
|-----------------------------------|---------------------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `build-in-container.sh`           | `build-image.sh`          | Builds the installer image inside Docker.                                                                                                                                                                                                                                                       |
| `iso/grub.cfg`                    | GRUB                      | Defines a boot menu with one entry. After five seconds, GRUB uses that entry to start the Debian installer in automatic mode.                                                                                                                                                                   |
| `iso/preseed.cfg`                 | the Debian installer      | A [preseed file](https://www.debian.org/releases/trixie/amd64/apbs01.en.html): answers the questions that the Debian installer would otherwise ask a person. The file also tells the Debian installer to run `select-disk.sh` before partitioning and `late.sh` after installing the target OS. |
| `iso/installer/select-disk.sh`    | the Debian installer      | Selects the internal disk of the target system. Stops the installation unless exactly one internal disk exists.                                                                                                                                                                                 |
| `iso/installer/late.sh`           | the Debian installer      | Stores the user's key and the SSH login rules on the target OS.                                                                                                                                                                                                                                 |
| `iso/installer/ssh-key-only.conf` | `late.sh` and the cleanup | SSH settings that allow a login with a key only.                                                                                                                                                                                                                                                |
| `debian.sources`                  | the setup script          | The package sources of the target OS.                                                                                                                                                                                                                                                           |
| `automatic-reboot.conf`           | the setup script          | The settings for the automatic reboot.                                                                                                                                                                                                                                                          |
| `setup-on-target.sh`              | the setup script          | The steps of the setup script on the target system.                                                                                                                                                                                                                                             |
| `verify-on-target.sh`             | `verify-installation.sh`  | The checks on the target system.                                                                                                                                                                                                                                                                |
| `cleanup-on-target.sh`            | `cleanup-installation.sh` | The cleanup steps on the target system.                                                                                                                                                                                                                                                         |

## Failures

- **The Debian installer stops.** A monitor connected to the target system shows
  the Debian installer with an error message, or a line starting with `STOPPED:`.
  With a keyboard at the target system, the user opens a command line with Alt+F2.
- **The Debian installer starts again after boot 2.** The target system has not
  put its internal disk first in the boot order. The installation then repeats
  endlessly. The user ends the loop by removing the USB stick.
- **The console output of a script ends with `FAILED`.** The lines above name the
  reason. The setup script does not reboot the target system after a failure. The
  logs of the Debian installer are in `/var/log/installer` on the target system.
- **SSH refuses the connection after a new installation**, because the target
  system has a new host key. See
  [installing again](boots-and-phases.md#installing-the-same-target-system-again).

## To do

- Support Debian 14. The build accepts Debian 13 only and will fail once
  Debian 14 is the stable release.

## Documents

| File                                   | Content                                        |
|----------------------------------------|------------------------------------------------|
| `debian-usb-installer-requirements.md` | What the software must do.                     |
| `boots-and-phases.md`                  | The phases and the numbering of the boots.     |
| `hp-t630-bios-configuration.md`        | The BIOS settings of an HP t630.               |
| `implementation-status.md`             | Which requirements are implemented and tested. |

Git also ignores `cache/` (the downloaded DVD image), `out/` (the installer
image) and `log/` (the used password hashes). `.gitattributes` makes Git keep Linux line endings, which the scripts
need.
