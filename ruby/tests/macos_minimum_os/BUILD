load("@bazel_skylib//rules:write_file.bzl", "write_file")
load("//ruby:defs.bzl", "rb_bundle_install", "rb_gem_install")
load(":tests.bzl", "deployment_target_test")

# In a package of its own: every rb_bundle_install writes `bin/private` and `vendor/bundle`.
[
    write_file(
        name = "write_" + file,
        out = file,
        tags = ["manual"],
    )
    for file in [
        "Gemfile",
        "Gemfile.lock",
        "example-1.0.0.gem",
    ]
]

rb_bundle_install(
    name = "bundle",
    gemfile = "Gemfile",
    gemfile_lock = "Gemfile.lock",
    gems = [],
    tags = ["manual"],
)

rb_gem_install(
    name = "gem",
    gem = "example-1.0.0.gem",
    tags = ["manual"],
)

deployment_target_test(
    name = "bundle_install_test",
    target_under_test = ":bundle",
)

deployment_target_test(
    name = "gem_install_test",
    target_under_test = ":gem",
)
