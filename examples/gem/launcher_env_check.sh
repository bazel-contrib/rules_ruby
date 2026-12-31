#!/usr/bin/env bash
set -euo pipefail

# TruffleRuby legitimately records Homebrew prefixes, so only look for paths
# into the downloaded Ruby's `dist/` directory.
if grep -q -E -e '--with-(libyaml|openssl)-dir=[^ ]*/dist' "$1"; then
    echo "launcher embeds build-time Bundler options or absolute dist paths:" >&2
    grep -E -e '--with-(libyaml|openssl)-dir=[^ ]*/dist' "$1" >&2
    exit 1
fi

# The launcher must work from any directory.
expect_3() {
    sum="$("./$launcher" 1 2 | tr -d '\r')"
    if [ "$sum" != 3 ]; then
        echo "launcher printed '$sum' instead of 3 $1" >&2
        exit 1
    fi
}
launcher="${1##*/}"
script="$PWD/lib/gem/add.rb"
manifest="${RUNFILES_MANIFEST_FILE:-}"
tree="$RUNFILES_DIR"
cp "$1" "$TEST_TMPDIR"
cd "$TEST_TMPDIR"
unset RUNFILES_MANIFEST_FILE RUNFILES_MANIFEST_ONLY

# The trailing `/.` hides the manifest that Bazel writes next to the directory.
export RUNFILES_DIR="$tree/."
expect_3 "without a manifest"

for repo in "$tree"/*; do
    echo "${repo##*/} C:/other machine/${repo##*/}"
done >"$launcher.runfiles_manifest"
expect_3 "with the manifest of another machine"

# Only Windows has launchers that run without a runfiles directory.
if [[ "$launcher" == *.cmd && -f "$manifest" ]]; then
    unset RUNFILES_DIR
    mkdir "my project"
    cp "$script" "my project"
    sed "s|^\(_main/lib/gem/add.rb\) .*|\1 $(cygpath -m "$PWD")/my project/add.rb|" "$manifest" >"$launcher.runfiles_manifest"
    expect_3 "from a directory with a space"
fi
