#!/usr/bin/env bash
# Prints the next version number, from the last tag and the commits after it.
# This script is READY: you do not need to change it. Run it with ./next-version.sh (optional Part 4 of the lab).
# Usage: ./next-version.sh [path to a repository]     (default: sandbox/clippy)
set -euo pipefail
repo="${1:-$(dirname "$0")/sandbox/clippy}"

# The last tag (for example v1.2.0) split into three numbers.
last=$(git -C "$repo" describe --tags --abbrev=0)
ver=${last#v}                              # v1.2.0 -> 1.2.0
IFS=. read -r MA MI PA <<< "$ver"          # MA=1  MI=2  PA=0   (major, minor, patch)

# The FULL message of every commit since the tag (subject AND body), one line each,
# so a "BREAKING CHANGE:" line in a body counts too.
msgs=$(git -C "$repo" log "$last"..HEAD --format='%B')

# The rules, most important first. The first one that matches wins.
# grep -qE 'pattern' <<< "$msgs"  is true when at least one line matches the pattern.
if grep -qE '(^[a-z]+(\([a-z0-9-]+\))?!:|BREAKING CHANGE:)' <<< "$msgs"; then
  echo "$((MA+1)).0.0"                     # a breaking change: major + 1
elif grep -qE '^feat(\(|:)' <<< "$msgs"; then
  echo "$MA.$((MI+1)).0"                   # a new feature: minor + 1
elif grep -qE '^fix(\(|:)' <<< "$msgs"; then
  echo "$MA.$MI.$((PA+1))"                 # only fixes: patch + 1
else
  echo "$ver"                              # only docs, chore and the like: no release needed
fi
