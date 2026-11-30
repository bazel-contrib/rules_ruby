# Ruby Rules for Bazel

## Overview

This repository hosts [Ruby][1] language ruleset for [Bazel][2].

The ruleset is known to work with:

- Bazel 9 _(tested on CI)_.
- Bazel 8 using Bzlmod _(no longer tested on CI)_.
- Bazel 7 using Bzlmod _(no longer tested on CI)_.

## Getting Started

### Starter repo

The fastest way to try this in an empty project is to click the green "Use this template" button on https://github.com/bazel-starters/ruby.

1. Install ruleset following Bzlmod instructions on the [latest release][13].
2. Start defining your library, binary and test targets in `BUILD` files. A default
   MRI 4.0.7 toolchain is registered automatically, using portable Ruby on Linux
   and macOS and RubyInstaller on Windows.
3. _(Optional)_ Download and install Bundler dependencies:

```bazel
# MODULE.bazel
ruby = use_extension("@rules_ruby//ruby:extensions.bzl", "ruby")
ruby.bundle_fetch(
    name = "bundle",
    gemfile = "//:Gemfile",
    gemfile_lock = "//:Gemfile.lock",
)
use_repo(ruby, "bundle")
```

To select a different Ruby version or engine, override the default toolchain in
your root `MODULE.bazel` using the name `ruby`:

```bazel
ruby = use_extension("@rules_ruby//ruby:extensions.bzl", "ruby")
ruby.toolchain(
    name = "ruby",
    portable_ruby = True,
    version = "3.4.11",
    # Alternatively, load the version from a .ruby-version file:
    # version_file = "//:.ruby-version",
)
use_repo(ruby, "ruby", "ruby_toolchains")
register_toolchains("@ruby_toolchains//:all")
```

The root module's configuration takes precedence over toolchains declared by
its dependencies. Use a different name and register it explicitly to add another
toolchain alongside the default. To use a specific ruby as part of toolchain
resolution (several rubies registered, or remote execution), see
[Binding a ruby to a specific execution platform](#binding-a-ruby-to-a-specific-execution-platform).

## Documentation

- See [repository rules][3] for the rules used by the Ruby module extension.
- See [rules][4] for the documentation of `BUILD` rules.
- See [rails][18] for the documentation of Ruby on Rails rules.

## Examples

See [`examples`][14] directory for a comprehensive set of examples how to use the ruleset.

## Toolchains

The following toolchains are known to work and tested on CI.

| Ruby             | Linux | macOS | Windows |
| ---------------- | ----- | ----- | ------- |
| MRI 4.0          | 🟩    | 🟩    | 🟩      |
| MRI 3.4          | 🟩    | 🟩    | 🟩      |
| MRI 3.3          | 🟩    | 🟩    | 🟩      |
| JRuby 10.1       | 🟩    | 🟩    | 🟩      |
| TruffleRuby 40.0 | 🟩    | 🟩    | 🟥      |

The following toolchains were previously known to work but _no longer tested on CI_.

| Ruby             | Linux | macOS | Windows |
| ---------------- | ----- | ----- | ------- |
| MRI 3.2          | 🟩    | 🟩    | 🟩      |
| MRI 3.1          | 🟩    | 🟩    | 🟩      |
| MRI 3.0          | 🟩    | 🟩    | 🟩      |
| MRI 2.7          | 🟩    | 🟩    | 🟩      |
| JRuby 10.0       | 🟩    | 🟩    | 🟩      |
| JRuby 9.4        | 🟩    | 🟩    | 🟩      |
| JRuby 9.3        | 🟩    | 🟩    | 🟩      |
| TruffleRuby 34.0 | 🟩    | 🟩    | 🟥      |
| TruffleRuby 33.0 | 🟩    | 🟩    | 🟥      |
| TruffleRuby 25.0 | 🟩    | 🟩    | 🟥      |
| TruffleRuby 24.0 | 🟩    | 🟩    | 🟥      |
| TruffleRuby 23.0 | 🟩    | 🟩    | 🟥      |
| TruffleRuby 22.0 | 🟩    | 🟩    | 🟥      |

### MRI

On Linux and macOS, [ruby-build][5] is used to install MRI from sources.
Keep in mind, that it takes some time for compilation to complete.

On Windows, [RubyInstaller][6] is used to install MRI.

#### Fast Installation with Portable Ruby

For faster MRI installation on Linux and macOS, you can use portable Ruby
binaries from [bazel-contrib/portable-ruby][19] instead of compiling from source. This significantly
reduces installation time and ensures consistent, portable Ruby environments.

To enable portable Ruby, set `portable_ruby = True` in your toolchain declaration:

```bazel
ruby = use_extension("@rules_ruby//ruby:extensions.bzl", "ruby")
ruby.toolchain(
    name = "ruby",
    portable_ruby = True,
    version_file = "//:.ruby-version",
)
```

This ruleset ships with [default checksums][20] to securely download and properly cache
the Ruby binaries. If you want to use Ruby version not available with ruleset release,
you should use `portable_ruby_release_suffix` and `portable_ruby_checksums` attribute.

We have provided the `generate_portable_ruby_checksums` utility to add/update these
attributes for you. The utility needs to know the version of Ruby to download.
By default, it will use the Ruby version specified in the `.ruby-version` file.

```bash
bazel run @rules_ruby//tools/generate_portable_ruby_checksums -- --ruby-version 3.4.11
```

After running the utility, the toolchain declaration in your `MODULE.bazel`
should look something like the following:

```bazel
ruby = use_extension("@rules_ruby//ruby:extensions.bzl", "ruby")
ruby.toolchain(
    name = "ruby",
    version_file = "//:.ruby-version",
    portable_ruby = True,
    portable_ruby_release_suffix = "2",  # default is 1
    portable_ruby_checksums = {
        "ruby-3.2.8.arm64_darwin.tar.gz": "4b5343a5513523409b4cc1b285ebaeb75356c758080e45d99f506a827492a8fb",
        "ruby-3.4.8.arm64_linux.tar.gz": "8348296d8148acbc6e5a170861810b693fb6ea72e1d59cc7b82f0369bffa9870",
        "ruby-3.2.8.x86_64_darwin.tar.gz": "75b72e64e42bb36a80e3382751c74bfe379efcf28880ed3c4c86657cac9d8462",
        "ruby-3.2.8.x86_64_linux.tar.gz": "2a2f40774634abed8eb32b762b8f440f85c6add74b5c14f28e70b42f49537464",
    },
)
```

**Notes:**

- Portable Ruby is only supported on Linux (arm64, x86_64) and macOS (arm64, x86_64).
- Setting `portable_ruby = True` has no effect on JRuby, TruffleRuby, or Windows.
- On Windows, the toolchain automatically falls back to RubyInstaller.
- Find available portable Ruby releases at https://github.com/bazel-contrib/portable-ruby/releases
- Portable Ruby toolchains are multi-platform and can be used for [Remote Build Execution][15].

#### Binding a ruby to a specific execution platform

By default, nothing in the build graph says which ruby a build resolves to.
With several toolchains registered — the built-in fallback plus your own, or
MRI alongside JRuby — Bazel picks by registration order: you can neither
select one deliberately nor see which one a target got. With remote
execution, the remote platform runs whatever ruby its image happens to
contain, and a mismatch with the ruby your build expects — native
extensions, version-specific stdlib behaviour — stays invisible until it
fails at runtime.

Binding the ruby puts its identity into toolchain resolution. Set
`require_ruby_specific_platform_exec_constraints = True`: the toolchain
registrations additionally declare the ruby's source, version, and release as
exec constraints, and an `extended_host` platform that must be registered to
resolve that ruby on the host. Example toolchain and execution platform
registration:

```bazel
ruby = use_extension("@rules_ruby//ruby:extensions.bzl", "ruby")
ruby.toolchain(
    name = "ruby",
    portable_ruby = True,
    version = "3.4.11",
    require_ruby_specific_platform_exec_constraints = True,
)
use_repo(ruby, "ruby", "ruby_toolchains")
register_toolchains("@ruby_toolchains//:all")
register_execution_platforms("@ruby_toolchains//:extended_host")
```

Resolution then requires an execution platform declaring the same values — the
registered `extended_host` for local builds, or a remote execution platform
carrying the same `constraint_values`. Selection is by declared identity
rather than registration order, and a remote platform whose ruby differs from
the declared one is a resolution error, not a silent mismatch.

The constraints describe what the `MODULE.bazel` declaration knows: a Windows MRI
toolchain declares the `ruby-build` source — that it actually installs via
RubyInstaller is only knowable inside the download repository, where the platform
is resolved.

### JRuby

On all operating systems, JRuby is downloaded manually.
It uses Bazel runtime Java toolchain as JDK.
JRuby toolchain is cross-platform and fully supports [Remote Build Execution][15].

### TruffleRuby

On Linux and macOS, [ruby-build][5] is used to install TruffleRuby.
Windows is not supported.

### Other

On Linux and macOS, you can potentially use any Ruby distribution that is supported by [ruby-build][5].
However, some are known not to work or work only partially (e.g. mRuby has no bundler support).

## Known Issues

- JRuby/TruffleRuby might need `HOME` variable exposed.
  See [`examples/gem/.bazelrc`][7] to learn how to do that.
  This is to be fixed in [`jruby/jruby#5661`][9] and [`oracle/truffleruby#2784`][10].
- JRuby might fail with `Errno::EACCES: Permission denied - NUL` error on Windows.
  You need to configure JDK to allow proper access.
  This is described in [`jruby/jruby#7182`][11].
- RuboCop < 1.55 crashes with `LoadError` on Windows.
  This is fixed in [`rubocop/rubocop#12062`][12].
- REPL doesn't work when used with `bazel test`.
  To work it around, use a debugger with remote client support such as [`ruby/debug`][8] .
  See [`examples/gem/.bazelrc`][7] to learn how to do that.
- Some gems contain files with spaces which cause Bazel error `link or target filename contains space`.
  To work it around, use [`--experimental_inprocess_symlink_creation`][16] Bazel flag.
  See [`bazelbuild/bazel#4327`][17] for more details.

## Code Coverage

Ruby rules support Bazel's native coverage collection using [SimpleCov][21] and [simplecov-lcov][22].

To enable coverage:

1. Add `simplecov` and `simplecov-lcov` gems to your `Gemfile`.
2. Run your tests with the `coverage` command:

```bash
bazel coverage //...
```

The rules automatically configure SimpleCov to use the LCOV formatter and output reports to the location expected by Bazel. Coverage reports will have workspace-relative paths, allowing Bazel to aggregate results from multiple targets.

For JRuby, coverage requires `--debug` mode, which is automatically enabled by the rules when coverage is requested.

You can add additional coverage filters using `coverage_filters` attribute in `rb_test` or `rb_binary`:

```python
rb_test(
    name = "my_test",
    ...
    coverage_filters = ["/vendor/", "/custom/"],
)
```


[1]: https://www.ruby-lang.org
[2]: https://bazel.build
[3]: docs/repository_rules.md
[4]: docs/rules.md
[5]: https://github.com/rbenv/ruby-build
[6]: https://rubyinstaller.org
[7]: examples/gem/.bazelrc
[8]: https://github.com/ruby/debug
[9]: https://github.com/jruby/jruby/issues/5661
[10]: https://github.com/oracle/truffleruby/issues/2784
[11]: https://github.com/jruby/jruby/issues/7182#issuecomment-1112953015
[12]: https://github.com/rubocop/rubocop/pull/12062
[13]: https://github.com/bazel-contrib/rules_ruby/releases/latest
[14]: examples/
[15]: https://bazel.build/remote/rbe
[16]: https://bazel.build/reference/command-line-reference#flag--experimental_inprocess_symlink_creation
[17]: https://github.com/bazelbuild/bazel/issues/4327
[18]: docs/rails.md
[19]: https://github.com/bazel-contrib/portable-ruby
[20]: ruby/private/portable_ruby_checksums.bzl
[21]: https://github.com/simplecov-ruby/simplecov
[22]: https://github.com/fortissimo1997/simplecov-lcov
