load("//ruby:defs.bzl", "rb_bundle_install")
load(":tests.bzl", "output_paths_are_arguments_test")

# In a package of its own: every rb_bundle_install writes `bin/private` and `vendor/bundle`.
rb_bundle_install(
    name = "bundle",
    gemfile = "Gemfile",
    gemfile_lock = "Gemfile.lock",
    gems = [],
    tags = ["manual"],
)

output_paths_are_arguments_test(
    name = "output_paths_are_arguments_test",
    target_under_test = ":bundle",
)
