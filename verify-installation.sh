#!/bin/bash
# Checks a target system over SSH against what this version of the
# installer is meant to produce, before or after the cleanup. Changes nothing
# on that system.
# Runs in Git Bash. Reads the expected values from installer.conf.

# set: set options of this shell script
# -e: stop at the first command that fails
# -u: stop if an unset variable is used
# -o pipefail: a chain of commands fails if any of them fails
set -euo pipefail

# Prints the result as the last line. $1: exit status of this script, 0 = success.
report() {
    if [ "$1" -eq 0 ]; then
        echo "VERIFICATION SUCCEEDED"
    else
        echo "VERIFICATION FAILED"
    fi
}
# trap ... EXIT: run the command when this script ends, after success or failure
# $?: exit status with which the script ends
trap 'report $?' EXIT

# cd: change the current directory
# dirname "$0": the directory that contains this script
cd "$(dirname "$0")"

[ -f installer.conf ] || { echo "ERROR: the file installer.conf is missing"; exit 1; }
HOSTNAME=debian KEYBOARD=us ROOT_PASSWORD_HASH=''
# source: read variable assignments from a file into this script
# tr --delete '\r': remove Windows line-ending characters
source <(tr --delete '\r' < installer.conf)

echo "Checking root@$HOSTNAME"
status=0
# printf '%q ': write each value so that a shell reads it back unchanged
arguments=$(printf '%q ' "$HOSTNAME" "$KEYBOARD" "$ROOT_PASSWORD_HASH")
# ssh: run a command on another system
# -o BatchMode=yes: never ask for a password, use the key only
# -o ConnectTimeout=10: give up after 10 seconds
# -o StrictHostKeyChecking=accept-new: trust an unknown system, but refuse one
#   whose identity (host key) has changed
# root@$HOSTNAME: user and system
# bash -s -- VALUES: run the script that arrives as input, with VALUES as $1, $2...
# < FILE: use FILE as that input
ssh -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new \
    "root@$HOSTNAME" "bash -s -- $arguments" < verify-on-target.sh || status=$?

# 255: ssh itself failed, so nothing was checked
if [ "$status" -eq 255 ]; then
    echo "ERROR: no SSH connection to root@$HOSTNAME. After a reinstallation, remove"
    echo "the old host key with: ssh-keygen -R $HOSTNAME"
fi
exit "$status"
