#!/usr/bin/env bash
set -euo pipefail

# Checks the installed bundle (the `vendor/bundle` directory of `@bundle`) for
# files that make `rb_bundle_install` outputs differ between sandboxes.
bundle="$(find -L "$TEST_SRCDIR" -type d -path '*/vendor/bundle' -print -quit)"
if [ -z "$bundle" ]; then
    echo "vendor/bundle not found under $TEST_SRCDIR" >&2
    exit 1
fi

# The build log of a native extension names the sandbox and a temporary directory.
logs="$(find -L "$bundle" -name gem_make.out)"
if [ -n "$logs" ]; then
    echo "build logs were left in the installed bundle:" >&2
    echo "$logs" >&2
    exit 1
fi

# Native extensions are compiled with the sandbox path mapped out of compiler output.
# JRuby does not compile C extensions, so there is no Makefile to check there.
while IFS= read -r makefile; do
    if ! grep -q -e '-f[a-z]*-prefix-map=' "$makefile"; then
        echo "$makefile does not map the sandbox path out of compiler output" >&2
        exit 1
    fi
done < <(find -L "$bundle" -name Makefile -path '*/ext/*')

# The built extensions must not name the sandbox or the execroot.
while IFS= read -r ext; do
    if grep -a -q -E '/(sandbox|execroot)/' "$ext"; then
        echo "$ext names the sandbox or execroot path:" >&2
        grep -a -o -E '[^[:cntrl:]]*/(sandbox|execroot)/[^[:cntrl:]]*' "$ext" | sort -u | head -n 5 >&2
        exit 1
    fi
done < <(find -L "$bundle" -type f \( -name '*.so' -o -name '*.bundle' \))
