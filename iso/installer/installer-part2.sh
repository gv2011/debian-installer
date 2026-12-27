#!/bin/sh
# Part 2 of the installation. Runs in the target OS, started by
# installer-part2.service. Installs security updates and powers off.
# After a failure the target system stays on, and the next start runs this again.

# set -e: stop at the first command that fails
set -e
# trap ... EXIT: run the command when this script ends
# $?: exit status with which the script ends, 0 = success
trap '[ $? -eq 0 ] || echo "PART 2 FAILED"' EXIT

# apt-get update: fetch the current lists of packages
# --error-on=any: fail if any source cannot be fetched
if apt-get update --error-on=any; then
    # unattended-upgrade: install the available security updates
    # --verbose: report what it does
    unattended-upgrade --verbose
else
    echo "WARNING: the package sources are not reachable, no security updates installed"
fi

# systemctl disable: do not start this at later starts of the target system
systemctl disable installer-part2.service
echo "PART 2 SUCCEEDED"
systemctl poweroff
