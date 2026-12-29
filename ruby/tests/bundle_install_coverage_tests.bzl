"""Analysis tests for rb_bundle_install under `bazel coverage`."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")
load("@bazel_skylib//rules:write_file.bzl", "write_file")
load("//ruby/private:bundle_install.bzl", "rb_bundle_install")

def _coverage_probe_impl(ctx):
    out = ctx.actions.declare_file("coverage_on" if ctx.configuration.coverage_enabled else "coverage_off")
    ctx.actions.write(out, "")
    return DefaultInfo(files = depset([out]))

# Stands in for a library in `data`: the name of its output tells if it was built with coverage.
_coverage_probe = rule(implementation = _coverage_probe_impl)

def _data_without_coverage_test_impl(ctx):
    env = analysistest.begin(ctx)
    [install] = [a for a in analysistest.target_actions(env) if a.mnemonic == "BundleInstall"]
    probes = [f.basename for f in install.inputs.to_list() if f.basename.startswith("coverage_")]
    asserts.equals(env, ["coverage_off"], probes)
    return analysistest.end(env)

data_without_coverage_test = analysistest.make(
    _data_without_coverage_test_impl,
    config_settings = {"//command_line_option:collect_code_coverage": True},
)

def bundle_install_coverage_test_suite(name):
    """Declares the test and the bundle that it analyzes.

    Args:
        name: The name of the test.
    """
    for file in ["Gemfile", "Gemfile.lock"]:
        write_file(
            name = "coverage_" + file,
            out = "coverage/" + file,
            tags = ["manual"],
        )
    _coverage_probe(
        name = "coverage_probe",
        tags = ["manual"],
    )
    rb_bundle_install(
        name = "coverage_bundle",
        data = [":coverage_probe"],
        gemfile = "coverage/Gemfile",
        gemfile_lock = "coverage/Gemfile.lock",
        gems = [],
        tags = ["manual"],
    )
    data_without_coverage_test(
        name = name,
        target_under_test = ":coverage_bundle",
    )
