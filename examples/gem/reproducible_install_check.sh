#!/usr/bin/env bash
set -euo pipefail

# Checks the installed bundle (the `vendor/bundle` directory of `@bundle`) for
# files that make `rb_bundle_install` outputs differ between sandboxes.
bundle="$(find -L "$TEST_SRCDIR" -type d -path '*/vendor/bundle' -print -quit)"
if [ -z "$bundle" ]; then
    echo "vendor/bundle not found under $TEST_SRCDIR" >&2
    exit 1
fi

# The build logs, Makefiles and build flags of native extensions name the sandbox, a temporary
# directory and the toolchain.
leftovers="$(find -L "$bundle" \( -name gem_make.out -o -name mkmf.log -o \( -name Makefile -o -name config.log -o -name config.status \) -path '*/ext/*' -o -path '*/build_info/*.info' \))"
if [ -n "$leftovers" ]; then
    echo "build files were left in the installed bundle:" >&2
    echo "$leftovers" >&2
    exit 1
fi

# On Windows the paths are not mapped out of compiler output.
case "$(uname -s)" in
    MINGW* | MSYS*) exit 0 ;;
esac

# The built extensions must not name the sandbox or the execroot.
while IFS= read -r ext; do
    if grep -a -q -E '/(sandbox|execroot)/' "$ext"; then
        echo "$ext names the sandbox or execroot path:" >&2
        grep -a -o -E '[^[:cntrl:]]*/(sandbox|execroot)/[^[:cntrl:]]*' "$ext" | sort -u | head -n 5 >&2
        exit 1
    fi
done < <(find -L "$bundle" -type f \( -name '*.so' -o -name '*.bundle' \))
