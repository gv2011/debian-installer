#!/bin/bash
# Cleanup step: removes what only the installation needed from a target
# system, removes the root password and allows SSH login with a key only.
# Runs in Git Bash. Reads the host name from installer.conf.

# set: set options of this shell script
# -e: stop at the first command that fails
# -u: stop if an unset variable is used
# -o pipefail: a chain of commands fails if any of them fails
set -euo pipefail

# Prints the result as the last line. $1: exit status of this script, 0 = success.
report() {
    if [ "$1" -eq 0 ]; then
        echo "CLEANUP SUCCEEDED"
    else
        echo "CLEANUP FAILED"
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

echo "Cleaning up root@$HOSTNAME"
status=0
# ssh: run a command on another system
# -o BatchMode=yes: never ask for a password, use the key only
# -o ConnectTimeout=10: give up after 10 seconds
options=(-o BatchMode=yes -o ConnectTimeout=10)
# tr --delete '\r': remove Windows line-ending characters
# cat > FILE: write what arrives as input into FILE on the target system
# &&: continue only if the command before succeeded
# bash -s: run the script that arrives as input
# < FILE: use FILE as that input
tr --delete '\r' < iso/installer/ssh-key-only.conf |
    ssh "${options[@]}" "root@$HOSTNAME" 'cat > /etc/ssh/sshd_config.d/00-installer.conf' &&
    ssh "${options[@]}" "root@$HOSTNAME" bash -s < cleanup-on-target.sh || status=$?

# 255: ssh itself failed
if [ "$status" -eq 255 ]; then
    echo "ERROR: no SSH connection to root@$HOSTNAME"
fi
exit "$status"
