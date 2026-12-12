"Repository rule for proxying registering Ruby interpreters"

load("//ruby/constraints:values.bzl", "RUBY_RELEASE_SETTING", "RUBY_SOURCE_SETTING", "RUBY_VERSION_SETTING")
load("//ruby/private/toolchain:platforms.bzl", "PLATFORM_CONSTRAINTS")

_TOOLCHAIN_TPL = """toolchain(
    name = "toolchain_{suffix}",
    toolchain = "{target}",
    toolchain_type = "{toolchain_type}",
    exec_compatible_with = {exec_compatible_with},
    visibility = ["//visibility:public"],
)
"""

_ALIAS_TPL = """alias(
    name = "{suffix}",
    actual = "{target}",
    visibility = ["//visibility:public"],
)
"""

# One constraint_value declaration per ruby-specific value (source,
# version, release), extending its static setting the same way
# @platforms//cpu:x86_64 extends the cpu setting. The value's target
# name is what it asserts, verbatim — dots and dashes are legal
# target-name characters — so a resolution error names exactly the
# value a platform must declare.
_CONSTRAINT_VALUE_TPL = """\
constraint_value(
    name = "{name}",
    constraint_setting = "{setting}",
)
"""

_EXTENDED_HOST_TPL = """\
# The build machine plus these values: registering this platform
# (register_execution_platforms) is what makes the toolchains above
# resolvable — they answer its values, and only platforms declaring
# the same values.
platform(
    name = "extended_host",
    parents = ["@@platforms//host:host"],
    constraint_values = {constraint_values},
)
"""

def proxy_build_content(toolchains, toolchain_type, source_value, version_value, release_value):
    """Returns the BUILD file of a toolchain proxy repository.

    The constraint values must form a prefix of (source, version,
    release): a version requires a source, a release requires a
    version. Anything else fails — a hole in the middle has no valid
    BUILD translation, and silently narrowing the declaration would
    assert less than the caller asked for.

    Args:
        toolchains: list of `repo|platform` entries.
        toolchain_type: label string of the Ruby toolchain type.
        source_value: the RUBY_SOURCES member this toolchain installs
            from (empty for no exec-constraint declaration).
        version_value: the version string, naming the generated value
            target (empty when the version is unknown, e.g. the system
            ruby — the source value is then the whole constraint).
        release_value: the artifact-identifying release — the portable
            release suffix, the ruby-build version for compiles, the
            pinned dist tarball's sha256 for JRuby — naming its value
            target (empty when there is none to declare: an unpinned
            JRuby version, or the system ruby).

    Returns:
        The BUILD file content:
        * per `repo|platform` entry, a `toolchain()` registration and
          an `alias()` (named by the platform, or "default" for an
          empty platform suffix), both forwarding to
          `@{repo}//:toolchain`;
        * when `source_value` is set: one `constraint_value()` per
          declared value, an `extended_host` platform answering them,
          and the value labels on every registration's
          `exec_compatible_with`, alongside the machine constraints of
          its platform (when it has any).
    """
    if version_value and not source_value:
        fail('version_value "{}" requires source_value'.format(version_value))
    if release_value and not version_value:
        fail('release_value "{}" requires version_value'.format(release_value))
    blocks = []
    value_labels = []
    if source_value:
        value_labels.append(":" + source_value)
        blocks.append(_CONSTRAINT_VALUE_TPL.format(
            name = source_value,
            setting = RUBY_SOURCE_SETTING,
        ))
        if version_value:
            value_labels.append(":" + version_value)
            blocks.append(_CONSTRAINT_VALUE_TPL.format(
                name = version_value,
                setting = RUBY_VERSION_SETTING,
            ))
            if release_value:
                value_labels.append(":" + release_value)
                blocks.append(_CONSTRAINT_VALUE_TPL.format(
                    name = release_value,
                    setting = RUBY_RELEASE_SETTING,
                ))
        blocks.append(_EXTENDED_HOST_TPL.format(
            constraint_values = repr(value_labels),
        ))
    for entry in toolchains:
        repo, _, plat = entry.partition("|")
        if plat:
            if plat not in PLATFORM_CONSTRAINTS:
                fail("Unknown platform key for toolchain proxy: {}".format(plat))
            suffix = plat
            exec_cw = repr(PLATFORM_CONSTRAINTS[plat] + value_labels)
        else:
            suffix = "default"
            exec_cw = repr(value_labels)
        blocks.append(_TOOLCHAIN_TPL.format(
            suffix = suffix,
            target = "@{}//:toolchain".format(repo),
            toolchain_type = toolchain_type,
            exec_compatible_with = exec_cw,
        ))
        blocks.append(_ALIAS_TPL.format(
            suffix = suffix,
            target = "@{}//:toolchain".format(repo),
        ))
    return "\n".join(blocks)

def _rb_toolchain_repository_proxy_impl(repository_ctx):
    repository_ctx.file("BUILD", proxy_build_content(
        toolchains = repository_ctx.attr.toolchains,
        toolchain_type = repository_ctx.attr.toolchain_type,
        source_value = repository_ctx.attr.source_value,
        version_value = repository_ctx.attr.version_value,
        release_value = repository_ctx.attr.release_value,
    ))

rb_toolchain_repository_proxy = repository_rule(
    implementation = _rb_toolchain_repository_proxy_impl,
    attrs = {
        "toolchains": attr.string_list(
            mandatory = True,
            doc = "List of `repo|platform` entries. An empty platform suffix " +
                  "registers an unconstrained toolchain (legacy single-platform mode).",
        ),
        "toolchain_type": attr.string(mandatory = True),
        "source_value": attr.string(
            default = "",
            doc = "The RUBY_SOURCES member this toolchain installs from; " +
                  "empty declares no ruby-specific exec constraints.",
        ),
        "version_value": attr.string(
            default = "",
            doc = "The version string, naming the generated value target; empty " +
                  "when the version is unknown (the source value is the whole " +
                  "constraint).",
        ),
        "release_value": attr.string(
            default = "",
            doc = "The artifact-identifying release, naming its generated value " +
                  "target; empty when there is none to declare.",
        ),
    },
    doc = """
A proxy repository containing one or more `toolchain()` declarations that
forward to per-platform Ruby repositories. Per-platform constraints come from
`PLATFORM_CONSTRAINTS`. This indirection lets Bazel resolve a Ruby toolchain
lazily (only the platform that matches gets materialized).

Each platform also gets an `alias()` named after it (for example
`:x86_64_linux`, or `:default` in single-platform mode) that points at the
toolchain target. Use it to declare your own `toolchain()` targets, for example
with `target_settings`, instead of registering `//:all`.

With ruby-specific exec constraints (the `toolchain` tag's
`require_ruby_specific_platform_exec_constraints` attr), the registrations
additionally declare the ruby's source, version, and release values on their
exec side, the repository declares the values (extending the static settings in
`@rules_ruby//ruby/constraints`) and an `extended_host` platform answering
them — register that platform to make the toolchains resolvable.
    """,
)
