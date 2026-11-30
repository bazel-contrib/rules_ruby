#!/usr/bin/env bash

{env}

{ruby_path} {bundler_exe} install --standalone --local {extra_args}
status=$?
if [ "$status" -ne 0 ]; then
  echo "bundle install failed with exit code $status" >&2
  exit "$status"
fi
{binstubs_cmd}

# vim: ft=bash
