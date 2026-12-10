#!/usr/bin/env bash
set -euo pipefail

# Run the launcher with only a runfiles manifest, as a parent process may.
# The manifest resolves main to its source path, outside the working directory
# that SimpleCov uses as its root on MRI. COVERAGE=1 is enough to select the
# launcher's coverage path; SimpleCov itself is not loaded here.
paths="$TEST_TMPDIR/paths"
manifest="$TEST_TMPDIR/MANIFEST"
(cd "$RUNFILES_DIR" && find . -type f -o -type l | sed 's|^\./||' >"$paths")
(cd "$RUNFILES_DIR" && tr '\n' '\0' <"$paths" | xargs -0 realpath) | paste -d ' ' "$paths" - >"$manifest"

# SimpleCov on MRI keeps only files under the physical working directory, so
# main must run as an absolute path below it, with and without a manifest.
root="$(pwd -P)"
check() {
  if [[ "$1" != "$root"/* ]]; then
    echo "under coverage with $2, main ran as $1, not under $root" >&2
    exit 1
  fi
}
check "$(env -u RUNFILES_DIR RUNFILES_MANIFEST_FILE="$manifest" COVERAGE=1 "$1" | head -n 1)" "a runfiles manifest"
check "$(COVERAGE=1 "$1" | head -n 1)" "a runfiles directory"
