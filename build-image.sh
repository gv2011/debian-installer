#!/bin/bash
# Creates out/installer.iso. Runs in Git Bash on Windows and needs Docker.

# set: set options of this shell script
# -e: stop at the first command that fails
# -u: stop if an unset variable is used
# -o pipefail: a chain of commands fails if any of them fails
set -euo pipefail

# cd: change the current directory
# $0: path of this script
# dirname "$0": the directory that contains this script
cd "$(dirname "$0")"

# Prints the result as the last line. $1: exit status of this script, 0 = success.
report() {
    if [ "$1" -eq 0 ]; then
        echo "BUILD SUCCEEDED: out/installer.iso"
    else
        echo "BUILD FAILED"
    fi
}
# trap ... EXIT: run the command when this script ends, after success or failure
# $?: exit status with which the script ends
trap 'report $?' EXIT

# MSYS_NO_PATHCONV=1: Git Bash must pass paths such as /work on unchanged
# docker run: run a program in a new container
# --rm: delete the container when done
# --volume: make a Windows folder visible in the container
# $(pwd -W): the current directory, written as a Windows path
# :/work: where this folder appears in the container
# --workdir /work: the directory in which the program is executed
# debian:trixie: container image
# bash build-in-container.sh: program to execute
MSYS_NO_PATHCONV=1 docker run --rm \
  --volume "$(pwd -W):/work" \
  --workdir /work \
  debian:trixie bash build-in-container.sh
