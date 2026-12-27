#!/bin/bash
# The setup script: configures the package sources of a target system over SSH,
# installs unattended-upgrades with automatic reboot and the security updates,
# and reboots the target system. Can be run again. Runs in Git Bash. Reads the host name from installer.conf.

# set: set options of this shell script
# -e: stop at the first command that fails
# -u: stop if an unset variable is used
# -o pipefail: a chain of commands fails if any of them fails
set -euo pipefail

# Prints the result as the last line. $1: exit status of this script, 0 = success.
report() {
    if [ "$1" -eq 0 ]; then
        echo "SETUP SUCCEEDED"
    else
        echo "SETUP FAILED"
    fi
}
# trap ... EXIT: run the command when this script ends, after success or failure
# $?: exit status with which the script ends
trap 'report $?' EXIT

# cd: change the current directory
# dirname "$0": the directory that contains this script
cd "$(dirname "$0")"

[ -f installer.conf ] || { echo "ERROR: the file installer.conf is missing"; exit 1; }
HOSTNAME=debian
# source: read variable assignments from a file into this script
# tr --delete '\r': remove Windows line-ending characters
source <(tr --delete '\r' < installer.conf)

echo "Setting up root@$HOSTNAME"
status=0
# ssh: run a command on another system
# -o BatchMode=yes: never ask for a password, use the key only
# -o ConnectTimeout=10: give up after 10 seconds
# -o StrictHostKeyChecking=accept-new: trust an unknown system, but refuse one
#   whose identity (host key) has changed
options=(-o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new)
# tr --delete '\r': remove Windows line-ending characters
# cat > FILE: write what arrives as input into FILE on the target system
# bash -s: run the script that arrives as input
# < FILE: use FILE as that input
# &&: continue only if the command before succeeded
# systemctl reboot: restart the target system
tr --delete '\r' < debian.sources |
    ssh "${options[@]}" "root@$HOSTNAME" 'cat > /etc/apt/sources.list.d/debian.sources' &&
    tr --delete '\r' < automatic-reboot.conf |
    ssh "${options[@]}" "root@$HOSTNAME" 'cat > /etc/apt/apt.conf.d/52automatic-reboot.conf' &&
    ssh "${options[@]}" "root@$HOSTNAME" bash -s < setup-on-target.sh &&
    echo "Rebooting root@$HOSTNAME" &&
    ssh "${options[@]}" "root@$HOSTNAME" systemctl reboot || status=$?

# 255: ssh itself failed
if [ "$status" -eq 255 ]; then
    echo "ERROR: no SSH connection to root@$HOSTNAME. After a reinstallation, remove"
    echo "the old host key with: ssh-keygen -R $HOSTNAME"
fi
exit "$status"
