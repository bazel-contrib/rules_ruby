"""Select Ruby toolchains, allowing root modules to override the fallback."""

_TOOLCHAIN_ATTRIBUTES = [
    "version",
    "version_file",
    "msys2_packages",
    "ruby_build_version",
    "portable_ruby",
    "portable_ruby_release_suffix",
    "portable_ruby_checksums",
    "require_ruby_specific_platform_exec_constraints",
]

def ruby_source_name(version, portable_ruby):
    """The RUBY_SOURCES member a toolchain declaration installs from.

    Mirrors the install-mode branching of the download repository rule
    (ruby/private/download.bzl), from what the MODULE declaration
    knows: engine-prefixed versions are their engines, "system" is
    the PATH ruby, portable_ruby is the prebuilt download, everything
    else a ruby-build compile.

    The one divergence: Windows MRI installs via RubyInstaller, but
    that fact only exists inside the download repository (it depends
    on the resolved platform, which the MODULE declaration cannot
    see), so a Windows MRI toolchain asserting its exec constraints
    says "ruby-build". The vocabulary carries the rubyinstaller value
    for when a per-platform declarer can use it.

    Args:
        version: the resolved version string, or None.
        portable_ruby: whether the declaration downloads portable Ruby.

    Returns:
        A member of RUBY_SOURCES.
    """
    if version != None and version.startswith("jruby"):
        return "jruby"
    if version != None and version.startswith("truffleruby"):
        return "truffleruby"
    if version == "system":
        return "system"
    if portable_ruby:
        return "portable"
    return "ruby-build"

def select_toolchains(modules):
    """Return toolchain configurations, with root declarations taking precedence.

    Args:
        modules: Module extension's participating modules, in breadth-first order.

    Returns:
        A dict mapping repository names to toolchain attribute dicts.
    """
    registrations = {}
    root_names = {}

    # The ruleset's built-in toolchain is a fallback even when rules_ruby appears
    # before another dependency in the module graph.
    ordered = [mod for mod in modules if mod.is_root]
    ordered += [mod for mod in modules if not mod.is_root and mod.name != "rules_ruby"]
    ordered += [mod for mod in modules if not mod.is_root and mod.name == "rules_ruby"]
    for mod in ordered:
        for toolchain in mod.tags.toolchain:
            name = toolchain.name
            if name != "ruby" and not mod.is_root:
                fail("Only the root module may provide a name for the ruby toolchain.")
            if not mod.is_root and (name in root_names or (mod.name == "rules_ruby" and name in registrations)):
                continue
            config = {attr: getattr(toolchain, attr) for attr in _TOOLCHAIN_ATTRIBUTES}
            if name in registrations and config != registrations[name]:
                fail("Multiple conflicting toolchains declared for name {}: {} and {}".format(
                    name,
                    registrations[name],
                    config,
                ))
            registrations[name] = config
            if mod.is_root:
                root_names[name] = True
    return registrations
