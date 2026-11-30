"""Regression tests for default Ruby toolchain selection."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("//ruby/constraints:values.bzl", "RUBY_SOURCES")
load("//ruby/private/toolchain:selection.bzl", "ruby_source_name", "select_toolchains")

def _toolchain(version = "4.0.7", name = "ruby", **kwargs):
    attrs = dict(
        name = name,
        version = version,
        version_file = None,
        msys2_packages = ["libyaml"],
        ruby_build_version = "20260924",
        portable_ruby = True,
        portable_ruby_release_suffix = "",
        portable_ruby_checksums = {},
        require_ruby_specific_platform_exec_constraints = False,
    )
    attrs.update(kwargs)
    return struct(**attrs)

def _module(name, *toolchains, **kwargs):
    return struct(name = name, is_root = kwargs.get("is_root", False), tags = struct(toolchain = toolchains))

def _selection_test_impl(ctx):
    env = unittest.begin(ctx)
    fallback = _module("rules_ruby", _toolchain())
    custom = _module("app", _toolchain("jruby-10.1.2.0"), is_root = True)
    dependency = _module("dependency", _toolchain("3.4.11"))

    asserts.equals(env, "4.0.7", select_toolchains([fallback])["ruby"]["version"])
    asserts.equals(env, "jruby-10.1.2.0", select_toolchains([custom, fallback, dependency])["ruby"]["version"])

    # A dependency's explicit version wins over the built-in fallback in either order.
    for modules in [[fallback, dependency], [dependency, fallback]]:
        asserts.equals(env, "3.4.11", select_toolchains(modules)["ruby"]["version"])

    # Matching declarations from different dependencies are accepted.
    matching = _module("matching", _toolchain("3.4.11"))
    asserts.equals(env, "3.4.11", select_toolchains([dependency, matching, fallback])["ruby"]["version"])

    # Root settings override the complete configuration, including version files
    # and the choice to compile from source, rather than just the version string.
    custom = _module("app", _toolchain("", version_file = Label("//:.ruby-version"), portable_ruby = False), is_root = True)
    config = select_toolchains([custom, fallback])["ruby"]
    asserts.equals(env, Label("//:.ruby-version"), config["version_file"])
    asserts.false(env, config["portable_ruby"])

    # A differently named root toolchain leaves the fallback available.
    custom = _module("app", _toolchain("3.4.11", name = "other_ruby"), is_root = True)
    configs = select_toolchains([custom, fallback])
    asserts.equals(env, "3.4.11", configs["other_ruby"]["version"])
    asserts.equals(env, "4.0.7", configs["ruby"]["version"])

    # The exec-constraints attr rides the config like every other
    # toolchain attribute (the extension forwards the whole config),
    # so it participates in the conflicting-declaration check and
    # reaches rb_register_toolchains.
    custom = _module("app", _toolchain("3.4.11", name = "other_ruby", require_ruby_specific_platform_exec_constraints = True), is_root = True)
    configs = select_toolchains([custom, fallback])
    asserts.true(env, configs["other_ruby"]["require_ruby_specific_platform_exec_constraints"])
    asserts.false(env, configs["ruby"]["require_ruby_specific_platform_exec_constraints"])
    return unittest.end(env)

def _ruby_source_name_test_impl(ctx):
    env = unittest.begin(ctx)

    # The install-mode source from what the MODULE declaration knows,
    # one case per declaration shape: engine-prefixed versions are
    # their engines (winning over portable_ruby — their dists are not
    # portable-ruby tarballs), "system" is the PATH ruby, and the
    # portable/compile split rides the flag alone when the version is
    # still unresolved (a version_file).
    # (description, version, portable_ruby, expected source)
    cases = [
        ("jruby", "jruby-10.1.2.0", False, "jruby"),
        ("jruby, portable_ruby", "jruby-10.1.2.0", True, "jruby"),
        ("truffleruby", "truffleruby-40.0.0", False, "truffleruby"),
        ("truffleruby, portable_ruby", "truffleruby-40.0.0", True, "truffleruby"),
        ("system", "system", False, "system"),
        ("system, portable_ruby", "system", True, "system"),
        ("unresolved version, portable_ruby", None, True, "portable"),
        ("unresolved version, compile", None, False, "ruby-build"),
        ("portable_ruby", "3.4.11", True, "portable"),
        ("compile", "3.4.11", False, "ruby-build"),
    ]
    for description, version, portable_ruby, expected in cases:
        asserts.equals(
            env,
            expected,
            ruby_source_name(version, portable_ruby),
            "%s should install from %s" % (description, expected),
        )

    # Completeness: every RUBY_SOURCES member is spoken for, except
    # rubyinstaller — no MODULE declaration can name it. Windows MRI
    # installs via RubyInstaller, but that fact only exists inside the
    # download repository (the resolved platform is invisible here),
    # so a Windows MRI toolchain says "ruby-build" (the compile case
    # above). The value waits for a per-platform declarer.
    reachable = [expected for _, _, _, expected in cases]
    unreachable = [source for source in RUBY_SOURCES if source not in reachable]
    asserts.equals(env, ["rubyinstaller"], unreachable)
    return unittest.end(env)

selection_test = unittest.make(_selection_test_impl)
ruby_source_name_test = unittest.make(_ruby_source_name_test_impl)

def toolchain_selection_test_suite():
    unittest.suite(
        "toolchain_selection_tests",
        selection_test,
        ruby_source_name_test,
    )
