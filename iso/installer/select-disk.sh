#!/bin/sh
# Chooses the only internal disk for the installation. Otherwise stops before anything is written.
sys=${SYS:-/sys}
disks=
for d in "$sys"/block/sd* "$sys"/block/nvme*n* "$sys"/block/mmcblk*; do
    [ -e "$d" ] || continue
    # The device name: what follows the last "/".
    name=${d##*/}
    case $name in mmcblk*boot*|mmcblk*rpmb) continue ;; esac
    # Skip removable media; the file contains 0 for fixed disks.
    [ "$(cat "$d/removable")" = 0 ] || continue
    # readlink -f: the full path of the device; skip USB devices
    case $(readlink -f "$d") in */usb*) continue ;; esac
    disks="$disks /dev/$name"
done

# set -- LIST: count the list; $# is the number of entries, $1 the first
set -- $disks
if [ $# -ne 1 ]; then
    msg="STOPPED: need exactly 1 internal disk, found $#:$disks"
    # logger: write to the system log; -t installer: mark the entry "installer"
    logger -t installer "$msg"
    echo "$msg" > "${CONSOLE:-/dev/tty1}"
    while :; do sleep 60; done
fi
# logger -t installer: write to the system log, marked "installer"
logger -t installer "installation disk: $1"
# debconf-set QUESTION VALUE: answer a question of the installer
# partman-auto/disk: the disk to partition
# grub-installer/bootdev: the disk for the boot loader
debconf-set partman-auto/disk "$1"
debconf-set grub-installer/bootdev "$1"
