#!/usr/bin/env bash
set -euo pipefail

script=executable/gem-build/bin/hello
cat "$script"

if grep -qE '^#!.*[/\\][a-z]*ruby' "$script"; then
    echo "$script starts with an absolute path to Ruby" >&2
    exit 1
fi
