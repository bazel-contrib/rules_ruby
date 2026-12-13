"""Unit tests for bundle_install."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("//ruby/private:bundle_install.bzl", "REPRODUCIBLE_PATHS_RB")

def _reproducible_paths_quotes_probe_path_test_impl(ctx):
    env = unittest.begin(ctx)

    # The temporary directory may contain spaces, so the probe output path must
    # be shell-escaped before it is interpolated into the compiler command.
    asserts.true(env, 'require "shellwords"' in REPRODUCIBLE_PATHS_RB)
    asserts.true(env, '-o #{Shellwords.escape("#{dir}/probe")} -' in REPRODUCIBLE_PATHS_RB)
    asserts.false(env, "-o #{dir}/probe" in REPRODUCIBLE_PATHS_RB)

    return unittest.end(env)

reproducible_paths_quotes_probe_path_test = unittest.make(_reproducible_paths_quotes_probe_path_test_impl)

def bundle_install_test_suite():
    unittest.suite(
        "bundle_install_tests",
        reproducible_paths_quotes_probe_path_test,
    )
