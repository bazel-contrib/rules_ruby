#!/usr/bin/env bash

# Native extensions change directories before invoking their build tools.
bundle_build_path=""
for tool in "$@"; do
    tool="$PWD/$tool"
    bundle_build_path+="${tool%/*}:"
done

{env}

{ruby_path} {bundler_exe} install --standalone --local {extra_args}
{binstubs_cmd}

# vim: ft=bash
