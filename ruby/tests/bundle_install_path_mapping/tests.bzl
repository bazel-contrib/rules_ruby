"""Analysis tests for the paths in the install script of rb_bundle_install."""

load("@bazel_skylib//lib:unittest.bzl", "analysistest", "asserts")

def _output_paths_are_arguments_test_impl(ctx):
    env = analysistest.begin(ctx)
    actions = analysistest.target_actions(env)
    [script] = [a for a in actions if a.mnemonic == "TemplateExpand"]
    [install] = [a for a in actions if a.mnemonic == "BundleInstall"]

    output_root = analysistest.target_bin_dir_path(env).partition("/")[0]
    asserts.false(env, output_root in script.content, "the script names an output path:\n" + script.content)

    argv = " ".join(install.argv)
    for output in install.outputs.to_list():
        asserts.true(env, output.path in argv, "%s isn't an argument" % output.path)
    return analysistest.end(env)

output_paths_are_arguments_test = analysistest.make(_output_paths_are_arguments_test_impl)
