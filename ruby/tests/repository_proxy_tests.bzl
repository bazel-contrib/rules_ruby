"""Unit tests for the toolchain proxy repository."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("//ruby/private/toolchain:repository_proxy.bzl", "proxy_build_content")

def _platform_aliases_test_impl(ctx):
    env = unittest.begin(ctx)
    content = proxy_build_content(
        toolchains = ["ruby_x86_64_linux|x86_64_linux", "ruby_arm64_darwin|arm64_darwin"],
        toolchain_type = "@rules_ruby//ruby:toolchain_type",
        source_value = "",
        version_value = "",
        release_value = "",
    )
    asserts.equals(env, 2, content.count("toolchain("))
    for plat in ["x86_64_linux", "arm64_darwin"]:
        asserts.true(env, """alias(
    name = "{plat}",
    actual = "@ruby_{plat}//:toolchain",
""".format(plat = plat) in content, "no alias for " + plat)
    return unittest.end(env)

def _default_alias_test_impl(ctx):
    env = unittest.begin(ctx)
    content = proxy_build_content(
        toolchains = ["ruby|"],
        toolchain_type = "@rules_ruby//ruby:toolchain_type",
        source_value = "",
        version_value = "",
        release_value = "",
    )
    asserts.true(env, 'name = "toolchain_default"' in content)
    asserts.true(env, """alias(
    name = "default",
    actual = "@ruby//:toolchain",
""" in content)

    # No exec-constraint declaration: the registration is unconstrained
    # and nothing constraint-shaped appears.
    asserts.equals(env, "exec_compatible_with = []", _exec_cw_line(content))
    asserts.false(env, "extended_host" in content)
    asserts.false(env, "constraint_value(" in content)
    return unittest.end(env)

def _exec_cw_line(content):
    """The single-platform registration's exec_compatible_with line."""
    for line in content.splitlines():
        if line.startswith("    exec_compatible_with"):
            return line.strip().rstrip(",")
    return None

def _exec_constraints_test_impl(ctx):
    env = unittest.begin(ctx)

    # A constrained toolchain: the values (extending the static
    # settings), named by what they assert — the source member, the
    # version string, and the release, verbatim — the extended host
    # answering them, and the registrations declaring the values on
    # their exec side next to the machine constraints. Portable ruby's
    # release is its suffix.
    content = proxy_build_content(
        toolchains = ["ruby34_x86_64_linux|x86_64_linux", "ruby34_arm64_darwin|arm64_darwin"],
        toolchain_type = "@rules_ruby//ruby:toolchain_type",
        source_value = "portable",
        version_value = "3.4.11",
        release_value = "1",
    )
    asserts.true(
        env,
        'name = "portable"' in content and
        'constraint_setting = "@rules_ruby//ruby/constraints:ruby_source"' in content,
        "no source constraint value",
    )
    asserts.true(
        env,
        'name = "3.4.11"' in content and
        'constraint_setting = "@rules_ruby//ruby/constraints:ruby_version"' in content,
        "no version constraint value",
    )
    asserts.true(
        env,
        'name = "1"' in content and
        'constraint_setting = "@rules_ruby//ruby/constraints:ruby_release"' in content,
        "no release constraint value",
    )
    asserts.true(
        env,
        '''platform(
    name = "extended_host",
    parents = ["@@platforms//host:host"],
    constraint_values = [":portable", ":3.4.11", ":1"],
)''' in content,
        "no extended_host platform",
    )
    asserts.true(
        env,
        'exec_compatible_with = ["@platforms//os:linux", "@platforms//cpu:x86_64", ":portable", ":3.4.11", ":1"]' in content,
        "no values on the linux registration's exec side",
    )
    asserts.true(
        env,
        'exec_compatible_with = ["@platforms//os:macos", "@platforms//cpu:arm64", ":portable", ":3.4.11", ":1"]' in content,
        "no values on the macos registration's exec side",
    )

    # A compile's release is the ruby-build version, and dashes stay
    # verbatim: every value names its target exactly as spelled.
    content = proxy_build_content(
        toolchains = ["ruby34|"],
        toolchain_type = "@rules_ruby//ruby:toolchain_type",
        source_value = "ruby-build",
        version_value = "3.4.11",
        release_value = "20260924",
    )
    asserts.true(
        env,
        'constraint_values = [":ruby-build", ":3.4.11", ":20260924"]' in content,
        "compile release not verbatim",
    )

    # JRuby's version string fully identifies its artifact: source and
    # version, no release value.
    content = proxy_build_content(
        toolchains = ["jruby|"],
        toolchain_type = "@rules_ruby//ruby:toolchain_type",
        source_value = "jruby",
        version_value = "jruby-10.1.2.0",
        release_value = "",
    )
    asserts.true(
        env,
        'constraint_values = [":jruby", ":jruby-10.1.2.0"]' in content,
        "engine names not verbatim",
    )
    asserts.false(env, 'constraints:ruby_release"' in content)

    # The system ruby's version is unknowable: its constraint is the
    # source alone — one value, the host and the registration answer
    # just it.
    content = proxy_build_content(
        toolchains = ["system_ruby|"],
        toolchain_type = "@rules_ruby//ruby:toolchain_type",
        source_value = "system",
        version_value = "",
        release_value = "",
    )
    asserts.equals(env, 1, content.count("constraint_value("))
    asserts.false(env, 'constraints:ruby_version"' in content)
    asserts.true(
        env,
        'constraint_values = [":system"]' in content,
        "extended_host answers the source alone",
    )
    asserts.equals(
        env,
        'exec_compatible_with = [":system"]',
        _exec_cw_line(content),
    )
    return unittest.end(env)

platform_aliases_test = unittest.make(_platform_aliases_test_impl)
default_alias_test = unittest.make(_default_alias_test_impl)
exec_constraints_test = unittest.make(_exec_constraints_test_impl)

def repository_proxy_test_suite():
    unittest.suite(
        "repository_proxy_tests",
        platform_aliases_test,
        default_alias_test,
        exec_constraints_test,
    )
