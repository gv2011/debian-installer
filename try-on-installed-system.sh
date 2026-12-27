#!/bin/bash
# Temporary test: runs late.sh on a target system that has a target OS, as if it were
# the Debian installer. Changes that system. Not part of the repository.
# Runs in Git Bash in the project folder. The target system needs internet access.

# set -euo pipefail: stop at the first failure or unset variable
set -euo pipefail
# trap ... EXIT: run the command when this script ends
# $?: exit status with which the script ends, 0 = success
trap '[ $? -eq 0 ] && echo "TRIAL SUCCEEDED" || echo "TRIAL FAILED"' EXIT

HOSTNAME=debian
# source: read the variable assignments of installer.conf
# tr --delete '\r': remove Windows line-ending characters
source <(tr --delete '\r' < installer.conf)

# Create /cdrom, where the installer would make the stick visible.
# readlink --canonicalize-missing: the folder that /cdrom stands for, in case it
#   is a link to a folder that does not exist
# mkdir --parents: create it, no error if it exists
ssh "root@$HOSTNAME" 'mkdir --parents "$(readlink --canonicalize-missing /cdrom)"'

# Copy the folder iso/installer to /cdrom/installer on the target system.
# tar --create: pack files; --directory iso: start in the folder iso
# tar --extract: unpack them; --directory /cdrom: into that folder
tar --create --directory iso installer |
    ssh "root@$HOSTNAME" 'tar --extract --no-same-owner --directory /cdrom'

# scp FILE SYSTEM:FOLDER: copy FILE to FOLDER on that system
scp try-steps-on-target.sh "root@$HOSTNAME:/root/"
# ssh SYSTEM bash FILE: run the script FILE on that system
ssh "root@$HOSTNAME" bash /root/try-steps-on-target.sh
