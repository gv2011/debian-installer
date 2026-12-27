#!/bin/bash
# The setup steps that run on the target system. Sent there by
# setup-installation.sh. Installs unattended-upgrades and the security updates.
# "< /dev/null" below: the command must not read the rest of this script.

# set -e: stop at the first command that fails
set -e

# DEBIAN_FRONTEND=noninteractive: packages must not ask questions
export DEBIAN_FRONTEND=noninteractive

# apt-get update: fetch the current lists of packages
# --error-on=any: fail if any source cannot be fetched
apt-get update --error-on=any < /dev/null

# Answer "yes" to the question of the package unattended-upgrades whether to
# update automatically. The Debian installer has stored "no" before.
# echo: the answer: package name, question name, type, value
# debconf-set-selections: store the answer for the package to read
echo "unattended-upgrades unattended-upgrades/enable_auto_updates boolean true" | debconf-set-selections

# apt-get install: install packages
# --yes: do not ask for confirmation
# --no-install-recommends: only what is strictly needed
# --no-remove: fail rather than remove an installed package
# unattended-upgrades: installs security updates automatically
apt-get install --yes --no-install-recommends --no-remove unattended-upgrades < /dev/null

# unattended-upgrade: install the available security updates now
# --verbose: report what it does
unattended-upgrade --verbose < /dev/null

# The line that verify-installation.sh looks for, stored with the installation
# logs. After the cleanup, the directory is gone and nothing is stored.
if [ -d /var/log/installer ]; then
    echo "SETUP SUCCEEDED" > /var/log/installer/setup.log
fi
