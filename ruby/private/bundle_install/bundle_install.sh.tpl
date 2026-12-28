#!/usr/bin/env bash

{env}

# The output paths are arguments, so that Bazel can map them.
bundle_dir="$1"
binstubs_dir="$2"
bundler_exe="$3"
export BUNDLE_BIN="{relative_dir}$binstubs_dir"
export BUNDLE_PATH="{relative_dir}$bundle_dir"

{ruby_path} "$bundler_exe" install --standalone --local {extra_args}
{binstubs_cmd}

# vim: ft=bash
