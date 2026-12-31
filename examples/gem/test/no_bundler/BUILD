load("@rules_ruby//ruby:defs.bzl", "rb_bundle_install")

# Without Bundler in `gems`, the Bundler of the toolchain installs the bundle.
rb_bundle_install(
    name = "no_bundler",
    gemfile = "Gemfile",
    gemfile_lock = "Gemfile.lock",
    gems = [],
)
