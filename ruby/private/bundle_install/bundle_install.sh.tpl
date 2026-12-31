#!/usr/bin/env bash

{env}

export RULES_RUBY_BUILD_ROOT="$(pwd -P)"
export RULES_RUBY_BUNDLE_PATH="$RULES_RUBY_BUILD_ROOT/{bundle_path}"
case "$PWD" in
  *" "*) ;;
  *) export RUBYOPT="-r$PWD/{reproducible_paths}${RUBYOPT:+ $RUBYOPT}" ;;
esac

{ruby_path} {bundler_exe} install --standalone --local {extra_args}
install_status=$?
{binstubs_cmd}
binstubs_status=$?

# The build logs name the sandbox and a random temporary directory.
find "{bundle_path}" -name gem_make.out -delete

# The script has no `set -e`: report the first failure, not the cleanup's status.
if [ "$install_status" -ne 0 ]; then exit "$install_status"; fi
exit "$binstubs_status"

# vim: ft=bash
