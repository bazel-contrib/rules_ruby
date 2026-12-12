"""
Exported constants for ruby constraints and the list of supported ruby sources
"""

# Where a ruby came from. The static constraint values in BUILD.bazel
# are named by these members; a source not in this enum has no source
# value to declare.
RUBY_SOURCES = [
    "portable",
    "ruby-build",
    "jruby",
    "truffleruby",
    "rubyinstaller",
    "system",
]

# The constraint settings (BUILD.bazel). A constraint_value extending
# one of these may be declared in any package — which is how the
# toolchain proxies declare per-toolchain values and how the hermetic
# hub declares the values for pins beyond the source table.
RUBY_SOURCE_SETTING = "@rules_ruby//ruby/constraints:ruby_source"
RUBY_VERSION_SETTING = "@rules_ruby//ruby/constraints:ruby_version"
RUBY_RELEASE_SETTING = "@rules_ruby//ruby/constraints:ruby_release"
