load("@rules_cc//cc:defs.bzl", "cc_library")
load("@rules_java//java:defs.bzl", "java_import")
load("@rules_ruby//ruby:defs.bzl", "rb_binary", "rb_library")
load("@rules_ruby//ruby:toolchain.bzl", "rb_toolchain")

package(default_visibility = ["//visibility:public"])

filegroup(
    name = "ruby_file",
    srcs = select({
        "@platforms//os:windows": ["dist/bin/{ruby_binary_name}.exe"],
        "//conditions:default": ["dist/bin/{ruby_binary_name}"],
    }),
)

# The Ruby install tree (bin/, lib/, include/, ...) without the ri docs and the
# files that differ on every fetch. This is the single
# definition of that tree: rb_toolchain's `files` attribute below consumes it
# rather than re-globbing, so the toolchain and anything depending on this
# target can never drift apart.
#
# Exposed as a target because ToolchainInfo.files is only reachable from a rule
# implementation that resolves the toolchain — a BUILD file that wants the tree
# (e.g. to package the interpreter into a container image) has no way to ask for
# it otherwise. portable-ruby is relocatable via relative rpaths, so this tars
# cleanly to e.g. /usr/local.
filegroup(
    name = "files",
    srcs = glob(
        ["dist/**/*"],
        allow_empty = True,
        # RubyInstaller's MSYS2 setup writes files that differ on every fetch (random pacman keyring, install
        # dates, logs, copies of the host's /etc files); as inputs they would change every action's cache key.
        exclude = [
            "dist/unins*.dat",
            "dist/msys64/etc/hosts",
            "dist/msys64/etc/networks",
            "dist/msys64/etc/protocols",
            "dist/msys64/etc/services",
            "dist/msys64/etc/pacman.d/gnupg/**",
            "dist/msys64/var/**",
            "dist/msys64/**/etc/pki/ca-trust/extracted/java/**",
            # Over 10,000 files with docs that only `ri` and `irb` show.
            "dist/share/ri/**",
        ],
    ),
)

# The interpreter's own rbconfig.rb (a single file). Because portable-ruby is
# relocatable (rbconfig computes TOPDIR from __FILE__), passing this unmodified
# to `gem install --target-rbconfig` cross-compiles source gems for THIS Ruby's
# platform — its rubyhdrdir/libdir auto-resolve to the staged `dist` tree. Under
# a platform transition it resolves to the target arch's Ruby.
rb_library(
    name = "rbconfig",
    srcs = glob(
        ["dist/lib/ruby/*/*/rbconfig.rb"],
        allow_empty = True,
    ),
)

rb_binary(
    name = "ruby",
    main = ":ruby_file",
)

cc_library(
    name = "headers",
    hdrs = glob(
        ["dist/include/**/*.h"],
        allow_empty = True,
    ),
    includes = {includes},
)

java_import(
    name = "jars",
    jars = glob(
        ["dist/lib/**/*.jar"],
        allow_empty = True,
    ),
    neverlink = True,
)

rb_toolchain(
    name = "toolchain",
    bundle = select({
        "@platforms//os:windows": "dist/bin/bundle.cmd",
        "//conditions:default": "dist/bin/bundle",
    }),
    bundle_build_env = {bundle_build_env},
    env = {env},
    files = [":files"],
    gem = select({
        "@platforms//os:windows": "dist/bin/{gem_binary_name}.cmd",
        "//conditions:default": "dist/bin/{gem_binary_name}",
    }),
    ruby = ":ruby_file",
    version = "{version}",
)

[
    rb_binary(
        name = file.removeprefix("dist/bin/"),
        data = glob(
            ["dist/share/ri/**"],
            allow_empty = True,
        ) if file in ["dist/bin/ri", "dist/bin/irb", "dist/bin/jirb"] else [],
        main = file,
    )
    for file in glob(
        ["dist/bin/*"],
        exclude = [
            "dist/bin/ruby",
            "dist/bin/jruby",
        ] + glob([
            "dist/bin/*.exe",
        ], allow_empty = True) + glob([
            "dist/bin/*.cmd",
        ], allow_empty = True) + glob([
            "dist/bin/*.bat",
        ], allow_empty = True),
    )
]

# vim: ft=bzl
