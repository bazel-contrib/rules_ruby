load("@bazel_skylib//rules:write_file.bzl", "write_file")
load("@rules_ruby//ruby:defs.bzl", "rb_library", "rb_test")
load("@rules_ruby//ruby/private:bundle_install.bzl", "REPRODUCIBLE_PATHS_RB")  # buildifier: disable=bzl-visibility

package(default_visibility = ["//:__pkg__"])

rb_library(
    name = "spec_helper",
    srcs = ["spec_helper.rb"],
    deps = [
        "//lib:gem",
        "@bundle",
    ],
)

rb_test(
    name = "add",
    size = "small",
    timeout = "moderate",  # JRuby startup can be slow
    srcs = ["add_spec.rb"],
    args = ["spec/add_spec.rb"],
    main = "@bundle//bin:rspec",
    deps = [":spec_helper"],
)

rb_test(
    name = "plain",
    size = "small",
    timeout = "moderate",  # JRuby startup can be slow
    srcs = ["plain_test.rb"],
    main = "plain_test.rb",
)

write_file(
    name = "reproducible_paths",
    out = "reproducible_paths.rb",
    content = [REPRODUCIBLE_PATHS_RB],
)

rb_test(
    name = "native_extension",
    size = "small",
    timeout = "moderate",  # JRuby startup can be slow
    srcs = ["native_extension_test.rb"],
    args = ["$(rootpath :reproducible_paths)"],
    data = [":reproducible_paths"],
    main = "native_extension_test.rb",
    target_compatible_with = select({
        # The install script for Windows does not load the file.
        "@platforms//os:windows": ["@platforms//:incompatible"],
        "//conditions:default": [],
    }),
)

rb_test(
    name = "runpath",
    size = "small",
    timeout = "moderate",  # JRuby startup can be slow
    srcs = ["runpath_test.rb"],
    args = ["$(rootpath :reproducible_paths)"],
    data = [":reproducible_paths"],
    main = "runpath_test.rb",
    target_compatible_with = select({
        # The install script for Windows does not load the file.
        "@platforms//os:windows": ["@platforms//:incompatible"],
        "//conditions:default": [],
    }),
)

rb_library(
    name = "env_spec",
    srcs = ["env_spec.rb"],
)

rb_test(
    name = "env",
    size = "small",
    timeout = "moderate",  # JRuby startup can be slow
    srcs = [":env_spec"],
    args = ["spec/env_spec.rb"],
    data = ["//spec/support:file"],
    env = {
        "EXAMPLE": "ENV",
        "LOCATION_SRC": "$(location :env_spec)",
        "LOCATION_DEP": "$(location //lib/gem:add)",
        "LOCATION_DATA": "$(location //spec/support:file)",
    } | select({
        "@ruby//engine:jruby": {"RUBY_ENGINE": "jruby"},
        "@ruby//engine:truffleruby": {"RUBY_ENGINE": "truffleruby"},
        "//conditions:default": {"RUBY_ENGINE": "ruby"},
    }),
    env_inherit = [
        "USER",  # POSIX
        "USERNAME",  # Windows
    ],
    main = "@bundle//bin:rspec",
    deps = [
        ":spec_helper",
        "//lib/gem:add",
    ],
)

rb_test(
    name = "runfiles",
    size = "small",
    timeout = "moderate",  # JRuby startup can be slow
    srcs = ["runfiles_spec.rb"],
    args = ["spec/runfiles_spec.rb"],
    data = ["//spec/support:file"],
    env = {
        "RLOCATIONPATH_DATA": "$(rlocationpath //spec/support:file)",
        "RLOCATIONPATH_DEP": "$(rlocationpath //lib/gem:add)",
    },
    main = "@bundle//bin:rspec",
    deps = [
        ":spec_helper",
        "//lib/gem:add",
    ],
)

rb_test(
    name = "support",
    size = "small",
    timeout = "moderate",  # JRuby startup can be slow
    srcs = ["support_spec.rb"],
    args = ["spec/support_spec.rb"],
    data = ["//spec/support:file"],
    main = "@bundle//bin:rspec",
    deps = [":spec_helper"],
)

rb_test(
    name = "subtract",
    size = "small",
    timeout = "moderate",  # JRuby startup can be slow
    srcs = ["subtract_spec.rb"],
    args = ["spec/subtract_spec.rb"],
    main = "@bundle//bin:rspec",
    deps = [":spec_helper"],
)
