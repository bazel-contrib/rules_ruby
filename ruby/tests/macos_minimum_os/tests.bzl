"""Analysis tests for `--macos_minimum_os` in the install rules."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")

def _deployment_target_test_impl(ctx):
    env = analysistest.begin(ctx)
    [script] = [a for a in analysistest.target_actions(env) if a.mnemonic == "TemplateExpand"]
    asserts.true(env, "MACOSX_DEPLOYMENT_TARGET=12.0" in script.content, script.content)
    return analysistest.end(env)

deployment_target_test = analysistest.make(
    _deployment_target_test_impl,
    config_settings = {"//command_line_option:macos_minimum_os": "12.0"},
)
