"""Analysis tests for the Java runtime of Ruby toolchains."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")
load("//ruby:toolchain.bzl", "rb_toolchain")
load("//ruby/private:utils.bzl", "require_java_runtime")

def _subject_impl(ctx):
    require_java_runtime(ctx.attr.toolchain[platform_common.ToolchainInfo])
    return []

_subject = rule(
    implementation = _subject_impl,
    attrs = {"toolchain": attr.label(providers = [platform_common.ToolchainInfo])},
)

def _missing_java_runtime_test_impl(ctx):
    env = analysistest.begin(ctx)
    asserts.expect_failure(env, "has no `java_runtime`; set `java_runtime` on its rb_toolchain()")
    return analysistest.end(env)

_missing_java_runtime_test = analysistest.make(_missing_java_runtime_test_impl, expect_failure = True)

def java_runtime_test_suite(name):
    rb_toolchain(
        name = name + "_toolchain",
        ruby = "java_runtime_tests.bzl",
        version = "jruby-10.1.2.0",
        tags = ["manual"],
    )
    _subject(
        name = name + "_subject",
        toolchain = ":" + name + "_toolchain",
        tags = ["manual"],
    )
    _missing_java_runtime_test(
        name = name + "_missing_test",
        target_under_test = ":" + name + "_subject",
    )
