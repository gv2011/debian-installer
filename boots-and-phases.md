# Boots and phases

The terms "user", "controller", "target system", "target OS", "Debian installer"
and "setup script" are defined in [README.md](README.md#participants).

## Phases

The user carries out an installation in three phases. Each phase begins and ends
with a reboot of the target system, apart from the start of phase 1 and the end
of phase 3.

- **Phase 1** (boots 1 and 2): the user sets up the BIOS and starts the Debian
  installer, and the Debian installer puts the target OS on the internal disk of
  the target system. The
  user can examine an error only with a monitor and a keyboard at the target
  system. Phase 1 therefore contains only what needs not to be done before SSH is
  available.
- **Phase 2** (boot 3): the user starts the setup script on the controller, which
  is possible shortly after the start of boot 3. The setup script does everything
  that can wait until SSH is available, and ends with a reboot.
- **Phase 3** (boot 4, see below): the user runs the verification script and
  then the cleanup script. Phase 3 and the installation end when the verification and the cleanup
  have succeeded.

## Boots

A boot is one start of the target system. The documents of this project count the
boots of one installation. Later reboots, such as the automatic reboots after
updates, have no number. The table states for each boot what triggers the boot,
what runs between that boot and the next one, and to which phase the boot
belongs.

| Boot | Triggered by                                       | What runs after this boot and before the next one                                                                                                                                                                                                                                       | Phase |
|------|----------------------------------------------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|-------|
| 1    | The user switches the target system on             | BIOS setup                                                                                                                                                                                                                                                                              | 1     |
| 2    | The user selects "Save and exit" in the BIOS setup | The Debian installer from the USB stick, with our configuration files and scripts. The Debian installer prepares the internal disk of the target system, installs the target OS and puts Debian first in the boot order of the BIOS, so that the next boot starts Debian from that disk | 1     |
| 3    | The Debian installer                               | The target OS. The SSH server, which `preseed.cfg` and `late.sh` set up, accepts the user's key. The user starts the setup script                                                                                                                                                       | 2     |
| 4    | The setup script                                   | The target OS. The user starts the verification, then the cleanup                                                                                                                                                                                                                       | 3     |

**Boot 1 belongs to every installation.** After an installation of Debian, the
internal disk comes first in the boot order, so the user has to put USB devices
first again. On a target system that never had Debian, the user has to check the
BIOS settings.

**The USB stick:** the user can remove the USB stick at any time from boot 3 on,
because Debian is then first in the boot order and the target system no longer
reads the USB stick.

**Why boot 4 exists:** some updates, above all a new Linux kernel, take effect
only after a reboot. The setup script always reboots, so that there is no
condition to write and test. Boot 4 also shows that the target OS still starts
after the updates, and the verification then checks the state that the user will
use.

## Installing the same target system again

- The user puts USB devices first in the boot order (boot 1).
- The user deletes the old host key on the controller with `ssh-keygen -R` and
  the host name. A host key is the identity of an SSH server, and every
  installation creates a new one.

The installation relies on Debian putting itself first in the boot order, as
observed on an HP t630. On a target system where that fails, the Debian
installer starts again, and the installation repeats endlessly.
