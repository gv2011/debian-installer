#!/bin/bash
# The cleanup steps that run on the target system. Sent there by
# cleanup-installation.sh.

# set -e: stop at the first command that fails
set -e
# systemctl reload: let the SSH server read its settings again
systemctl reload ssh
# usermod --password '!': remove the password of root; "!" matches no password
usermod --password '!' root
# /etc/shadow-: copy of the password file from before the last change; it
# still holds the hash of the removed password
rm --force /etc/shadow-
# rm --recursive --force: delete, including directories, without asking
# the installation logs
rm --recursive --force /var/log/installer
