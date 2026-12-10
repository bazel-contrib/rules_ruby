#!/usr/bin/env bash

{rlocation_function}

warn() {
  if [[ "${#}" -gt 0 ]]; then
    echo >&2 "${@}"
  else
    cat >&2
  fi
}

# shellcheck disable=SC2120
fail() {
  local cmd=(warn)
  if [[ "${#}" -gt 0 ]]; then
    cmd+=("${@}")
  fi
  "${cmd[@]}"
  exit 1
}

# Provide a realpath implementation for macOS.
realpath() (
  OURPWD=$PWD
  cd "$(dirname "$1")"
  LINK=$(readlink "$(basename "$1")")
  while [ "$LINK" ]; do
    cd "$(dirname "$LINK")"
    LINK=$(readlink "$(basename "$1")")
  done
  REALPATH="$PWD/$(basename "$1")"
  cd "$OURPWD"
  echo "$REALPATH"
)

export RUNFILES_DIR="$(realpath "${RUNFILES_DIR:-$0.runfiles}")"

# Set RUBYLIB to include the runfiles library.
export RUBYLIB="$(dirname "$(dirname "$(rlocation "{runfiles_helper}")")")${RUBYLIB:+:${RUBYLIB}}"

# Find location of Ruby in runfiles.
export PATH=$(dirname $(rlocation {ruby})):$PATH

# Find location of JAVA_HOME in runfiles.
if [ -n "{java_bin}" ]; then
  export JAVA_HOME=$(dirname $(dirname $(rlocation "{java_bin}")))
fi

# Bundler expects the $HOME directory to be writable and produces misleading
# warnings if it isn't. This isn't the case in every situation (e.g. remote
# execution) and Bazel recommends using $TEST_TMPDIR when it's available:
# https://bazel.build/reference/test-encyclopedia#initial-conditions
#
# We set $HOME prior to setting environment variables from the target itself so
# that users can override this behavior if they desire.
if [ -n "${TEST_TMPDIR:-}" ]; then
  export HOME=$TEST_TMPDIR
fi

# Set environment variables.
{env}

# Find location of Bundle path in runfiles.
if [ -n "{bundler_command}" ]; then
  export BUNDLE_GEMFILE=$(rlocation $BUNDLE_GEMFILE)
  export BUNDLE_PATH=$(rlocation $BUNDLE_PATH)
  if [ -n "${JARS_HOME:-}" ]; then
    JARS_HOME="$(rlocation "$JARS_HOME")"
    if [ -n "{jars_home_strip_suffix}" ]; then
      case "$JARS_HOME" in
        *"{jars_home_strip_suffix}") JARS_HOME="${JARS_HOME%{jars_home_strip_suffix}}" ;;
      esac
    fi
    export JARS_HOME
  fi
fi

if [ "{locate_binary_in_runfiles}" = "true" ]; then
  binary="$(rlocation "{binary}")" \
    || (fail "Failed to locate {binary} in the runfiles." \
      "Did you forget to add the binary to the deps?")
elif [ "{locate_binary_in_runfiles}" = "fallback" ]; then
  binary="$(rlocation "{binary}" 2>/dev/null || true)"
  if [ -z "$binary" ] || [ ! -f "$binary" ]; then
    binary="{binary_fallback}"
  elif [[ "${COVERAGE:-}" == "1" && "$binary" -ef "{binary_fallback}" ]]; then
    # On MRI, SimpleCov's root is the working directory. With only a runfiles
    # manifest, rlocation returns main's source path outside it, so coverage
    # would drop main and the files it loads relative to itself.
    binary="./{binary_fallback}"
  fi
else
  binary="{binary}"
fi

if [[ "${COVERAGE:-}" == "1" ]]; then
  export RUBYLIB="$(dirname "$(rlocation "{coverage_helper}")")${RUBYLIB:+:${RUBYLIB}}"
  export RUBYOPT="-rrules_ruby_coverage ${RUBYOPT:-}"
  if [ -n "{is_jruby}" ]; then
    export JRUBY_OPTS="--debug ${JRUBY_OPTS:-}"
  fi
fi

exec {bundler_command} {ruby_binary_name} $binary {args} "$@"

# vim: ft=bash
