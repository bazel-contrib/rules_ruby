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

# The script has no `set -e`: report the first failure. The build logs stay for it.
if [ "$install_status" -ne 0 ]; then exit "$install_status"; fi
if [ "$binstubs_status" -ne 0 ]; then exit "$binstubs_status"; fi

# These name the sandbox, a random temporary directory and the Ruby toolchain. Only a build reads them.
find "{bundle_path}" \( -name gem_make.out -o -name mkmf.log \) -delete
find "{bundle_path}" -name extconf.rb | while IFS= read -r extconf; do
  find "${extconf%/*}" \( -name Makefile -o -name config.log -o -name config.status \) -delete
done
rm -f "{bundle_path}"/*/*/build_info/*.info

# vim: ft=bash
