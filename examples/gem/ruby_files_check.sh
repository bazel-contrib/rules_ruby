#!/usr/bin/env bash
set -euo pipefail

docs="$(find -L "$TEST_SRCDIR" -path '*/dist/share/ri/*' -type f | wc -l)"
if [ "$docs" -ne 0 ]; then
    echo "the Ruby toolchain has $docs files with ri docs" >&2
    exit 1
fi
