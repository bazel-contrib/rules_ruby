#!/usr/bin/env bash
# Bazel's own merger would drop the libraries under test, as the default
# --instrumentation_filter only covers the packages of the tests.
set -euo pipefail

for arg in "$@"; do
  case "$arg" in
    --coverage_dir=*) coverage_dir="${arg#*=}" ;;
    --output_file=*) output_file="${arg#*=}" ;;
  esac
done

if [[ -f "$coverage_dir/ruby.dat" ]]; then
  cat "$coverage_dir/ruby.dat" >"$output_file"
fi
