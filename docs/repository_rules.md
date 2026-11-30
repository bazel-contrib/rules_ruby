<!-- Generated with Stardoc: http://skydoc.bazel.build -->

Public API for repository rules

<a id="rb_register_toolchains"></a>

## rb_register_toolchains

<pre>
load("@rules_ruby//ruby:deps.bzl", "rb_register_toolchains")

rb_register_toolchains(<a href="#rb_register_toolchains-name">name</a>, <a href="#rb_register_toolchains-version">version</a>, <a href="#rb_register_toolchains-version_file">version_file</a>, <a href="#rb_register_toolchains-msys2_packages">msys2_packages</a>, <a href="#rb_register_toolchains-ruby_build_version">ruby_build_version</a>,
                       <a href="#rb_register_toolchains-portable_ruby">portable_ruby</a>, <a href="#rb_register_toolchains-portable_ruby_release_suffix">portable_ruby_release_suffix</a>, <a href="#rb_register_toolchains-portable_ruby_checksums">portable_ruby_checksums</a>,
                       <a href="#rb_register_toolchains-resolved_version">resolved_version</a>, <a href="#rb_register_toolchains-require_ruby_specific_platform_exec_constraints">require_ruby_specific_platform_exec_constraints</a>, <a href="#rb_register_toolchains-kwargs">**kwargs</a>)
</pre>

Create Ruby toolchain repositories and lazily download the Ruby interpreter.

Use the Ruby module extension to create these repositories, then register
the toolchains in `MODULE.bazel`.

* _(For MRI on Linux and macOS)_ Installed using [ruby-build](https://github.com/rbenv/ruby-build).
* _(For MRI on Windows)_ Installed using [RubyInstaller](https://rubyinstaller.org).
* _(For JRuby on any OS)_ Downloaded and installed directly from [official website](https://www.jruby.org).
* _(For TruffleRuby on Linux and macOS)_ Installed using [ruby-build](https://github.com/rbenv/ruby-build).
* _(With portable_ruby)_ Portable Ruby downloaded from [bazel-contrib/portable-ruby](https://github.com/bazel-contrib/portable-ruby).
* _(For "system")_ Ruby found on the PATH is used. Please note that builds are not hermetic in this case.

When `portable_ruby = True`, this function registers a Bazel toolchain per
supported execution platform so that builds resolve to the right
interpreter on remote execution and cross-platform setups. Per-platform
repositories `@<name>_<platform>` are created lazily — Bazel only fetches
the one matching the resolved exec platform. A hub repository `@<name>`
aliases the canonical targets (`:bundle`, `:gem`, `:ruby`, `:headers`,
`:jars`, etc.) via `select()`, preserving direct references like
`@ruby//:bundle`.

JRuby's archive is platform-independent (JVM-based), so it is registered
as a single unconstrained toolchain — no per-platform repos needed.

Other modes (ruby-build for MRI source compile, TruffleRuby, RubyInstaller,
`system`) remain single-platform host-only.

`MODULE.bazel`:
```bazel
ruby = use_extension("@rules_ruby//ruby:extensions.bzl", "ruby")

ruby.toolchain(
    name = "ruby",
    version = "3.4.11",
)
use_repo(ruby, "ruby", "ruby_toolchains")

register_toolchains("@ruby_toolchains//:all")
```

Once registered, you can use the toolchain directly as it provides all the binaries:

```output
$ bazel run @ruby -- -e "puts RUBY_VERSION"
$ bazel run @ruby//:bundle -- update
$ bazel run @ruby//:gem -- install rails
```

You can also use Ruby engine targets to `select()` depending on installed Ruby interpreter:

`BUILD`:
```bazel
rb_library(
    name = "my_lib",
    srcs = ["my_lib.rb"],
    deps = select({
        "@ruby//engine:jruby": [":my_jruby_lib"],
        "@ruby//engine:truffleruby": ["//:my_truffleruby_lib"],
        "@ruby//engine:ruby": ["//:my__lib"],
        "//conditions:default": [],
    }),
)
```


**PARAMETERS**


| Name  | Description | Default Value |
| :------------- | :------------- | :------------- |
| <a id="rb_register_toolchains-name"></a>name |  base name of resulting repositories, by default "ruby"   |  `"ruby"` |
| <a id="rb_register_toolchains-version"></a>version |  a semver version of MRI, or a string like [interpreter type]-[version], or "system"   |  `None` |
| <a id="rb_register_toolchains-version_file"></a>version_file |  .ruby-version or .tool-versions file to read version from   |  `None` |
| <a id="rb_register_toolchains-msys2_packages"></a>msys2_packages |  extra MSYS2 packages to install   |  `["libyaml"]` |
| <a id="rb_register_toolchains-ruby_build_version"></a>ruby_build_version |  version of [ruby-build](https://github.com/rbenv/ruby-build/releases) to install. You normally don't need to change this, unless `version` you pass is a new one which isn't available in this ruby-build yet.   |  `"20260924"` |
| <a id="rb_register_toolchains-portable_ruby"></a>portable_ruby |  when True, downloads portable Ruby from bazel-contrib/portable-ruby instead of compiling via ruby-build. Has no effect on JRuby, TruffleRuby, or Windows.   |  `False` |
| <a id="rb_register_toolchains-portable_ruby_release_suffix"></a>portable_ruby_release_suffix |  release suffix for portable Ruby (default "1", e.g. "2" downloads X.Y.Z-2).   |  `""` |
| <a id="rb_register_toolchains-portable_ruby_checksums"></a>portable_ruby_checksums |  platform checksums for portable Ruby downloads, overriding built-in checksums.   |  `{}` |
| <a id="rb_register_toolchains-resolved_version"></a>resolved_version |  the version string resolved from `version_file` by the module extension. Used to detect JRuby (which skips the multi-platform `portable_ruby` path since its archive is platform-independent).   |  `None` |
| <a id="rb_register_toolchains-require_ruby_specific_platform_exec_constraints"></a>require_ruby_specific_platform_exec_constraints |  when True, the proxy repository's `toolchain()` registrations additionally declare this ruby's source, version, and release as exec constraints from `ruby/constraints`, and the proxy declares an `extended_host` platform for registering it. See the attr of the same name on the `toolchain` tag.   |  `False` |
| <a id="rb_register_toolchains-kwargs"></a>kwargs |  additional parameters to the downloader for this interpreter type   |  none |


<a id="rb_bundle_fetch"></a>

## rb_bundle_fetch

<pre>
load("@rules_ruby//ruby:deps.bzl", "rb_bundle_fetch")

rb_bundle_fetch(<a href="#rb_bundle_fetch-name">name</a>, <a href="#rb_bundle_fetch-srcs">srcs</a>, <a href="#rb_bundle_fetch-data">data</a>, <a href="#rb_bundle_fetch-auth_patterns">auth_patterns</a>, <a href="#rb_bundle_fetch-binstubs">binstubs</a>, <a href="#rb_bundle_fetch-bundler_checksums">bundler_checksums</a>, <a href="#rb_bundle_fetch-bundler_remote">bundler_remote</a>, <a href="#rb_bundle_fetch-env">env</a>,
                <a href="#rb_bundle_fetch-env_file">env_file</a>, <a href="#rb_bundle_fetch-extra_args">extra_args</a>, <a href="#rb_bundle_fetch-gem_checksums">gem_checksums</a>, <a href="#rb_bundle_fetch-gemfile">gemfile</a>, <a href="#rb_bundle_fetch-gemfile_lock">gemfile_lock</a>, <a href="#rb_bundle_fetch-jar_checksums">jar_checksums</a>, <a href="#rb_bundle_fetch-netrc">netrc</a>,
                <a href="#rb_bundle_fetch-ruby">ruby</a>)
</pre>

Fetches Bundler dependencies to be automatically installed by other targets.

Currently doesn't support installing gems from Git repositories,
see https://github.com/bazel-contrib/rules_ruby/issues/62.

`MODULE.bazel`:
```bazel
ruby = use_extension("@rules_ruby//ruby:extensions.bzl", "ruby")

ruby.bundle_fetch(
    name = "bundle",
    gemfile = "//:Gemfile",
    gemfile_lock = "//:Gemfile.lock",
    srcs = [
        "//:gem.gemspec",
        "//:lib/gem/version.rb",
    ],
)
use_repo(ruby, "bundle")
```

Checksums for gems in Gemfile.lock are printed by the ruleset during the build.
It's recommended to add them to `gem_checksums` attribute.

`MODULE.bazel`:
```bazel
ruby.bundle_fetch(
    name = "bundle",
    gemfile = "//:Gemfile",
    gemfile_lock = "//:Gemfile.lock",
    gem_checksums = {
        "ast-2.4.2": "1e280232e6a33754cde542bc5ef85520b74db2aac73ec14acef453784447cc12",
        "concurrent-ruby-1.2.2": "3879119b8b75e3b62616acc256c64a134d0b0a7a9a3fcba5a233025bcde22c4f",
    },
)
```

All the installed gems can be accessed using `@bundle` target and additionally
gems binary files can also be used via BUILD rules or directly with `bazel run`:

`BUILD`:
```bazel
load("@rules_ruby//ruby:defs.bzl", "rb_test")

package(default_visibility = ["//:__subpackages__"])

rb_test(
    name = "rubocop",
    main = "@bundle//bin:rubocop",
    deps = ["@bundle"],
)
```

**ATTRIBUTES**


| Name  | Description | Type | Mandatory | Default |
| :------------- | :------------- | :------------- | :------------- | :------------- |
| <a id="rb_bundle_fetch-name"></a>name |  A unique name for this repository.   | <a href="https://bazel.build/concepts/labels#target-names">Name</a> | required |  |
| <a id="rb_bundle_fetch-srcs"></a>srcs |  List of Ruby source files necessary during installation.   | <a href="https://bazel.build/concepts/labels">List of labels</a> | optional |  `[]`  |
| <a id="rb_bundle_fetch-data"></a>data |  Labels (as canonical strings) referenced from `extra_args` via `$(location ...)`; forwarded to the generated rb_bundle_install `data`.   | List of strings | optional |  `[]`  |
| <a id="rb_bundle_fetch-auth_patterns"></a>auth_patterns |  A list of patterns to match against urls for which the auth object should be used.   | <a href="https://bazel.build/rules/lib/dict">Dictionary: String -> String</a> | optional |  `{}`  |
| <a id="rb_bundle_fetch-binstubs"></a>binstubs |  Forwarded to the generated rb_bundle_install `binstubs` (set False to skip `bundle binstubs --all` for cross-platform bundles).   | Boolean | optional |  `True`  |
| <a id="rb_bundle_fetch-bundler_checksums"></a>bundler_checksums |  Custom map from Bundler version to its SHA-256 checksum.   | <a href="https://bazel.build/rules/lib/dict">Dictionary: String -> String</a> | optional |  `{}`  |
| <a id="rb_bundle_fetch-bundler_remote"></a>bundler_remote |  Remote to fetch the bundler gem from.   | String | optional |  `"https://rubygems.org/"`  |
| <a id="rb_bundle_fetch-env"></a>env |  Environment variables to use during installation. Values support `$(location ...)` expansion against `data` (forwarded to the generated rb_bundle_install `env`).   | <a href="https://bazel.build/rules/lib/dict">Dictionary: String -> String</a> | optional |  `{}`  |
| <a id="rb_bundle_fetch-env_file"></a>env_file |  Optional file with KEY=VALUE lines providing environment variables for the installation (e.g. host toolchain selection for native extensions). Values are read at repository-rule time on the building machine, so the file can be generated by a repository rule (e.g. a machine-resolved toolchain path), and content changes invalidate the repository. The static `env` takes precedence for the same variable.   | <a href="https://bazel.build/concepts/labels">Label</a> | optional |  `None`  |
| <a id="rb_bundle_fetch-extra_args"></a>extra_args |  Extra arguments appended to the `bundle install` command line run by the generated rb_bundle_install target. Supports `$(location ...)` expansion against `data`.   | List of strings | optional |  `[]`  |
| <a id="rb_bundle_fetch-gem_checksums"></a>gem_checksums |  SHA-256 checksums for remote gems. Keys are gem names (e.g. foobar-1.2.3), values are SHA-256 checksums.   | <a href="https://bazel.build/rules/lib/dict">Dictionary: String -> String</a> | optional |  `{}`  |
| <a id="rb_bundle_fetch-gemfile"></a>gemfile |  Gemfile to install dependencies from.   | <a href="https://bazel.build/concepts/labels">Label</a> | required |  |
| <a id="rb_bundle_fetch-gemfile_lock"></a>gemfile_lock |  Gemfile.lock to install dependencies from.   | <a href="https://bazel.build/concepts/labels">Label</a> | required |  |
| <a id="rb_bundle_fetch-jar_checksums"></a>jar_checksums |  SHA-256 checksums for JAR dependencies. Keys are Maven coordinates (e.g. org.yaml:snakeyaml:1.33), values are SHA-256 checksums.   | <a href="https://bazel.build/rules/lib/dict">Dictionary: String -> String</a> | optional |  `{}`  |
| <a id="rb_bundle_fetch-netrc"></a>netrc |  Path to .netrc file to read credentials from   | String | optional |  `""`  |
| <a id="rb_bundle_fetch-ruby"></a>ruby |  Override Ruby toolchain to use for installation.   | <a href="https://bazel.build/concepts/labels">Label</a> | optional |  `None`  |


