"Repository rule for fetching Ruby interpreters"

load("//ruby/private:portable_ruby_checksums.bzl", "PORTABLE_RUBY_CHECKSUMS", "PORTABLE_RUBY_DEFAULT_SUFFIXES")
load(
    "//ruby/private/toolchain:platforms.bzl",
    "MULTI_PLATFORM_RUBY_PLATFORMS",
    "PORTABLE_RUBY_PLATFORMS",
)

RUBY_BUILD_VERSION = "20260924"

_JRUBY_BINARY_URL = "https://repo1.maven.org/maven2/org/jruby/jruby-dist/{version}/jruby-dist-{version}-bin.tar.gz"
_RUBY_BUILD_URL = "https://github.com/rbenv/ruby-build/archive/refs/tags/v{version}.tar.gz"
_RUBY_INSTALLER_URL = "https://github.com/oneclick/rubyinstaller2/releases/download/RubyInstaller-{version}-1/rubyinstaller-devkit-{version}-1-x64.exe"
_PORTABLE_RUBY_NAME = "ruby-{version}.{platform}.tar.gz"
_PORTABLE_RUBY_URL = "https://github.com/bazel-contrib/portable-ruby/releases/download/{release}/{name}"

# Maintained JRuby versions integrity from https://repo1.maven.org/maven2/org/jruby/jruby-dist.
# Run the following script to update the list:
# ruby -rjson -rnet/http -e 'puts ARGV.each_with_object({}) { |v, h| h[v] = Net::HTTP.get(URI("https://repo1.maven.org/maven2/org/jruby/jruby-dist/#{v}/jruby-dist-#{v}-bin.tar.gz.sha256")) }.to_json' <version>
_JRUBY_VERSIONS = {
    "9.3.0.0": "2dc1f85936d3ff3adc20d90e5f4894499c585a7ea5fedec67154e2f9ecb1bc9b",
    "9.3.1.0": "4a9778c114452c0227e10e6718b2c5e128b310b9c6551be93bdd938888f3c418",
    "9.3.2.0": "26699ca02beeafa8326573c1125c57a5971ba8b94d15f84e6b3baf2594244f33",
    "9.3.3.0": "3da828cbe287d5468507f1c2c42bef6cf34bc5361bcd6a5d99c207b21b9fdc5c",
    "9.3.4.0": "531544d327a87155d8c804f153a2df3cf04f0182561cb2dd2c9372f48605b65c",
    "9.3.5.0": "074850cee0fb827a52b7805150275edf0421a9cf08895fb76e4d69bcbbd9dc8e",
    "9.3.6.0": "747af6af99a674f208f40da8db22d77c6da493a83280e990b52d523abd9499e2",
    "9.3.7.0": "94a7a8b3beeac2253a8876e73adfac6bececb2b54d2ddfa68f245dc81967d0c1",
    "9.3.8.0": "674a4d1308631faa5f0124d01d73eb1edc89346ee7de21c70e14305bd61b46df",
    "9.3.9.0": "251e6dd8d1d2f82922c8c778d7857e1bef82fe5ca2cf77bc09356421d0b05ab8",
    "9.3.10.0": "c78c127e0aa166f257eeab03c4733ba3d96a445314eff7e5dc1f8154d2b5ae45",
    "9.3.11.0": "655f120c8f29ee81c24b98f2932f6384e317062bcd40720dd8bfef555f97eac9",
    "9.3.12.0": "abe413f1ab7014e3a0d7736619ec02659f07a1f0427c22d4ee9f18e0e4369f61",
    "9.3.13.0": "da60d6cb5c4e4d191abe20448e337b394b27bf0e095133966bcab8ac1191f51d",
    "9.3.14.0": "04c482511d497f41c335345247ee52985be9a8174c042e306dc4c24fac81a9f9",
    "9.3.15.0": "0f8f8e4ed2fe97976d1c68350e967b937a860001fe3cbb42247a8612ab246628",
    "9.4.0.0": "897bb8a98ad43adcbf5fd3aa75ec85b3312838c949592ca3f623dc1f569d2870",
    "9.4.1.0": "5e0cce40b7c42f8ad0f619fdd906460fe3ef13444707f70eb8abfc6481e0d6b6",
    "9.4.2.0": "c2b065c5546d398343f86ddea68892bb4a4b4345e6c8875e964a97377733c3f1",
    "9.4.3.0": "b097e08c5669e8a188288e113911d12b4ad2bd67a2c209d6dfa8445d63a4d8c9",
    "9.4.4.0": "6ab12670afd8e5c8ac9305fabe42055795c5ddf9f8e8f1a1e60e260f2d724cc0",
    "9.4.5.0": "a40f78c4641ccc86752e16b2da247fd6bc9fbcf9a4864cf1be36f7ff7b35684c",
    "9.4.6.0": "2da14de4152b71fdbfa35ba4687a46ef12cd465740337b549cc1fe6c7c139813",
    "9.4.7.0": "f1c39f8257505300a528ff83fe4721fbe61a855abb25e3d27d52d43ac97a4d80",
    "9.4.8.0": "347b6692bd9c91c480a45af25ce88d77be8b6e4ac4a77bc94870f2c5b54bc929",
    "9.4.9.0": "8d64736e66a3c0e1e1ea813b6317219c5d43769e5d06a4417311e2baa8b40ef7",
    "9.4.10.0": "0b325bb6e64896dfcf235bbc6506ca9b5af78f1c8fec7f048bc4188b1793b5e0",
    "9.4.11.0": "cf4067bdc3a6ab518c786588e2486adc047b9cea0b96a43218b03ac651d26e11",
    "9.4.12.0": "05c5d203d6990c92671cc42f57d2fa1c1083bbfd16fa7023dc5848cdb8f0aa2e",
    "9.4.12.1": "b7fbaf1dda7a9d477cccda9197273fac85dc1f6dcb4046e1f7aa5b11a48d148b",
    "9.4.13.0": "226d9c3a2e332f8f249838f96c20e87e0df2b9a464a11477b47be6dafb66412c",
    "9.4.14.0": "7ea2be8d0c5989714c795b4544492bf9941c9576e7a78f593a19c85567bc0452",
    "9.4.15.0": "c8b8c5a7a1581fdba3ba73f7c375f793f6528117b444cc6baf6fb29bbcf9696d",
    "10.0.0.0": "427d9827ed23fe6b4d11fe61665c75dd7476ba36a0438376eb310ce2a8d24733",
    "10.0.0.1": "0ba34ac5dfec7c22659b14db668a06284db7fc1c820c49c04b92271a6636bafb",
    "10.0.1.0": "22174ed408aa19340fc3c609b67f5a83374539ecc50053153d60f6e1f81faa9d",
    "10.0.2.0": "b8a026f38aa98461a04ed0aa0b20891ce257ecbe53e124719ce9ee5b804525f1",
    "10.0.3.0": "0edb5b02c3f482205d1cf8358f38e31d9e4c6d93a210039224750c72501e4717",
    "10.0.4.0": "d0260ebc753a5e9ae49be1eec0e4eec907aaf2b7184faaafc879b0ec3253ca24",
    "10.0.5.0": "6b3aa0340bd60a2b131e12490bb498c45359d9c91e477f5760c3aa18e37d1988",
    "10.0.6.0": "58c0d10b8a6b0b74a6119109f094ce073a6a6e813c7368c3876d71967e3a877f",
    "10.0.7.0": "a5cbec1a3b854d92a64ce3be58d638daff26e6ce8ee80104c840a1f5bd895a4e",
    "10.1.0.0": "9c14a0ce81f3a312fd98c415986982132e91d36b12cb8d74a3dfdae93fe984ac",
    "10.1.1.0": "1e08bff6a7f0134a4774fba37d8cf88b9dd4a7317bd49fca5af696a327450148",
    "10.1.2.0": "6dcb361bc1df554803fdd0243dc7c7a42723ac88a4b6f66830026afe82db28a8",
}

_JRUBY_INTEGRITY_MISSING = """

Missing integrity for JRuby {version} ({sha256}).
Please raise an issue at https://github.com/bazel-contrib/rules_ruby.

"""

_JRUBY_ARCHIVE_ENABLED = """

Could not turn off the class-data archive of JRuby {version}, so parallel actions might fail.
Please raise an issue at https://github.com/bazel-contrib/rules_ruby.

"""

_BUNDLE_BINSTUB = """#!/usr/bin/env ruby
#
# This file was generated by RubyGems.
#
# The application 'bundler' is installed as part of a gem, and
# this file is here to facilitate running it.
#

require 'rubygems'

version = ">= 0.a"

str = ARGV.first
if str
  str = str.b[/\\A_(.*)_\\z/, 1]
  if str and Gem::Version.correct?(str)
    version = str
    ARGV.shift
  end
end

if Gem.respond_to?(:activate_bin_path)
load Gem.activate_bin_path('bundler', 'bundle', version)
else
gem "bundler", version
load Gem.bin_path("bundler", "bundle", version)
end
"""

def _resolve_platform(repository_ctx):
    """Return the canonical platform key (e.g. 'x86_64_linux').

    Honors the explicit `platform` attr when set; otherwise infers from host.
    """
    if repository_ctx.attr.platform:
        return repository_ctx.attr.platform

    os_name = repository_ctx.os.name
    if os_name.startswith("mac"):
        os_key = "darwin"
    elif os_name.startswith("linux"):
        os_key = "linux"
    elif os_name.startswith("windows"):
        os_key = "windows"
    else:
        os_key = os_name

    arch = repository_ctx.os.arch
    if arch in ["amd64", "x86_64"]:
        arch_key = "x86_64"
    elif arch in ["arm64", "aarch64"]:
        arch_key = "arm64"
    else:
        arch_key = arch

    return "{}_{}".format(arch_key, os_key)

def _rb_download_impl(repository_ctx):
    if repository_ctx.attr.version and not repository_ctx.attr.version_file:
        version = repository_ctx.attr.version
    elif repository_ctx.attr.version_file and not repository_ctx.attr.version:
        version = _read_version_from_file(repository_ctx)
    elif repository_ctx.attr.version_file and repository_ctx.attr.version:
        fail("only one of mandatory attributes 'version' or 'version_file' is allowed")
    else:
        fail("missing value for one of mandatory attributes 'version' or 'version_file'")

    engine = "ruby"
    env = {}
    bundle_build_env = {}
    sha256 = None
    ruby_binary_name = "ruby"
    gem_binary_name = "gem"

    platform = _resolve_platform(repository_ctx)
    is_windows_target = platform.endswith("_windows")

    if version.startswith("jruby"):
        sha256 = _install_jruby(repository_ctx, version)

        engine = "jruby"
        ruby_binary_name = "jruby"
        gem_binary_name = "jgem"

        # JRuby might fail with "Errno::EACCES: Permission denied - NUL" on Windows:
        # https://github.com/jruby/jruby/issues/7182#issuecomment-1112953015
        env.update({"JAVA_OPTS": "-Djdk.io.File.enableADS=true"})
    elif version.startswith("truffleruby"):
        _install_via_ruby_build(repository_ctx, version)

        engine = "truffleruby"

        # TruffleRuby needs explicit locale
        # https://www.graalvm.org/dev/reference-manual/ruby/UTF8Locale/
        env.update({"LANG": "en_US.UTF-8"})

        # Resolve native libraries before entering the build sandbox. Older
        # TruffleRuby releases discover these prefixes in rbconfig; 40+ needs
        # explicit Bundler build options for gems using Homebrew libraries.
        brew = repository_ctx.which("brew") if repository_ctx.os.name.startswith("mac") else None
        for variable, formula, library, gem in [
            ("LIBYAML_PREFIX", "libyaml", "libyaml", "PSYCH"),
            ("OPENSSL_PREFIX", "openssl@3", "openssl", "OPENSSL"),
        ]:
            prefix = _execute_command(repository_ctx, ["dist/bin/ruby", "-rrbconfig", "-e", "puts ENV['%s']" % variable])
            if not prefix and brew:
                result = repository_ctx.execute([brew, "--prefix", formula], quiet = True)
                if result.return_code == 0 and repository_ctx.path(result.stdout.strip()).exists:
                    prefix = result.stdout.strip()
            if prefix:
                env[variable] = prefix
                env["BUNDLE_BUILD__" + gem] = "--with-%s-dir=%s" % (library, prefix)
    elif version == "system":
        engine = _symlink_system_ruby(repository_ctx)
    elif is_windows_target:
        # Windows MRI uses RubyInstaller — portable-ruby does not publish
        # Windows tarballs. Applies whether the platform was inferred from the
        # host (single-platform mode) or set explicitly via the `platform` attr
        # (multi-platform mode picking the Windows per-platform repo).
        _install_via_rubyinstaller(repository_ctx, version)
    elif repository_ctx.attr.portable_ruby:
        sha256 = _install_portable_ruby(
            repository_ctx,
            version,
            platform,
            repository_ctx.attr.portable_ruby_checksums,
        )

        # Portable Ruby may ship with libyaml and openssl which are needed to compile the
        # psych and openssl gems respectively when built with --incompatible_strict_action_env).
        # The paths are relative to this repository and are made absolute when the action
        # runs (see `resolve_bundle_build_env`), so the repository has no absolute paths.
        bundle_build_env = portable_ruby_bundle_build_env(
            has_libyaml = repository_ctx.path("dist/include/yaml.h").exists,
            has_openssl = repository_ctx.path("dist/include/openssl").exists,
        )
    else:
        _install_via_ruby_build(repository_ctx, version)

    includes = []
    if repository_ctx.path("dist/include").exists:
        for hdrdir in repository_ctx.path("dist/include").readdir():
            if hdrdir.is_dir:
                includes.append("dist/include/%s" % hdrdir.basename)
                for archdir in hdrdir.readdir():
                    if archdir.is_dir and archdir.basename != "ruby":
                        includes.append("dist/include/%s/%s" % (hdrdir.basename, archdir.basename))

    repository_ctx.template(
        "BUILD",
        repository_ctx.attr._build_tpl,
        executable = False,
        substitutions = {
            "{version}": version,
            "{ruby_binary_name}": ruby_binary_name,
            "{gem_binary_name}": gem_binary_name,
            "{env}": repr(env),
            "{bundle_build_env}": repr(bundle_build_env),
            "{includes}": repr(includes),
        },
    )

    repository_ctx.template(
        "engine/BUILD",
        repository_ctx.attr._build_engine_tpl,
        executable = False,
        substitutions = {
            "{ruby_engine}": engine,
        },
    )

    # Bazel 8.3+ can reuse the repository from the repository cache when it is
    # marked reproducible. Only do that when nothing host-specific was written.
    if hasattr(repository_ctx, "repo_metadata") and is_reproducible(
        version = version,
        portable_ruby = repository_ctx.attr.portable_ruby,
        is_windows_target = is_windows_target,
        platform = repository_ctx.attr.platform,
        sha256 = sha256,
    ):
        return repository_ctx.repo_metadata(reproducible = True)
    return None

def portable_ruby_bundle_build_env(has_libyaml, has_openssl):
    """Returns Bundler build options for libraries shipped with portable Ruby.

    Values are `<flag>=<path relative to the repository root>`. Rules that
    compile native extensions turn the path into an absolute one at action time
    with `resolve_bundle_build_env`.

    Args:
        has_libyaml: whether `dist/` ships libyaml headers
        has_openssl: whether `dist/` ships openssl headers

    Returns:
        dict of environment variable name to relative value
    """
    env = {}
    if has_libyaml:
        env["BUNDLE_BUILD__PSYCH"] = "--with-libyaml-dir=dist"
    if has_openssl:
        env["BUNDLE_BUILD__OPENSSL"] = "--with-openssl-dir=dist"
    return env

def is_reproducible(version, portable_ruby, is_windows_target, platform, sha256):
    """Returns whether the downloaded Ruby repository is reproducible.

    Portable Ruby is, when the archive is pinned by sha256 and the platform is
    set explicitly rather than detected from the host. JRuby is, when its
    archive is pinned by sha256; the archive is the same on every platform, so
    neither `portable_ruby` nor `platform` matter. System Ruby depends on the
    host, TruffleRuby records Homebrew prefixes, and Windows and ruby-build
    installs are not covered.

    Args:
        version: Ruby version string
        portable_ruby: value of the `portable_ruby` attribute
        is_windows_target: whether the repository targets Windows
        platform: value of the `platform` attribute (empty when detected from the host)
        sha256: sha256 the downloaded archive was verified against, or None

    Returns:
        bool
    """
    if not sha256:
        return False
    if version.startswith("jruby"):
        return True
    if not portable_ruby or is_windows_target or not platform:
        return False
    if version == "system" or version.startswith("truffleruby"):
        return False
    return True

def _read_version_from_file(repository_ctx):
    version = repository_ctx.read(repository_ctx.attr.version_file).strip("\r\n")
    if repository_ctx.attr.version_file.name == ".tool-versions":
        return _parse_version_from_tool_versions(version)
    else:
        return version

def _parse_version_from_tool_versions(file):
    for line in file.splitlines():
        if line.startswith("ruby"):
            version = line.partition(" ")[-1]
            return version
    return None

def disable_jruby_archive(launcher):
    """Makes a JRuby launcher script run without its class-data archive.

    Args:
        launcher: content of the launcher script

    Returns:
        The changed content, or the same content when the launcher has no
        `--nocache` option.
    """
    if "--nocache)" not in launcher:
        return launcher
    return launcher.replace('set -- $JRUBY_OPTS "$@"', 'set -- --nocache $JRUBY_OPTS "$@"')

def _install_jruby(repository_ctx, version):
    version = version.removeprefix("jruby-")
    repository_ctx.report_progress("Downloading JRuby %s" % version)

    kwargs = {}
    sha256 = None
    if version in _JRUBY_VERSIONS:
        sha256 = _JRUBY_VERSIONS[version]
        kwargs["sha256"] = sha256

    download = repository_ctx.download_and_extract(
        url = _JRUBY_BINARY_URL.format(version = version),
        output = "dist/",
        stripPrefix = "jruby-%s" % version,
        **kwargs
    )

    if sha256 != download.sha256:
        print(_JRUBY_INTEGRITY_MISSING.format(sha256 = download.sha256, version = version))  # buildifier: disable=print

    # JVMs replace the shared archive in dist/lib on exit, which breaks parallel actions.
    for name in ["jruby", "jruby.sh"]:
        path = "dist/bin/%s" % name
        launcher = repository_ctx.read(path)
        patched = disable_jruby_archive(launcher)
        if patched != launcher:
            repository_ctx.file(path, patched, executable = True)
        elif "AutoCreateSharedArchive" in launcher:
            print(_JRUBY_ARCHIVE_ENABLED.format(version = version))  # buildifier: disable=print

    # Always create the Windows `.cmd` wrappers — JRuby's archive is the same
    # across platforms, and the BUILD.tpl select picks `bundle.cmd` / `jgem.cmd`
    # when consumed at a Windows target config. They are copies rather than
    # symlinks, which would point to an absolute path and keep the repository
    # from being reproducible. They are harmless on Unix.
    for name in ["bundle", "jgem"]:
        repository_ctx.file(
            "dist/bin/%s.cmd" % name,
            repository_ctx.read("dist/bin/%s.bat" % name),
            executable = True,
        )

    return sha256

# https://github.com/oneclick/rubyinstaller2/wiki/FAQ#q-how-do-i-perform-a-silentunattended-install-with-the-rubyinstaller
def _install_via_rubyinstaller(repository_ctx, version):
    repository_ctx.report_progress("Downloading RubyInstaller")
    repository_ctx.download(
        url = _RUBY_INSTALLER_URL.format(version = version),
        output = "ruby-installer.exe",
    )

    repository_ctx.report_progress("Installing Ruby %s" % version)
    _execute_command(repository_ctx, [
        "./ruby-installer.exe",
        "/components=ruby,msys2",
        "/currentuser",
        "/dir=dist",
        "/tasks=nomodpath,noassocfiles",
        "/verysilent",
    ])
    repository_ctx.delete("ruby-installer.exe")

    _execute_command(repository_ctx, ["./dist/bin/ridk.cmd", "install", "1", "3"])

    if len(repository_ctx.attr.msys2_packages) > 0:
        mingw_package_prefix = _execute_command(repository_ctx, [
            "./dist/bin/ruby.exe",
            "-rruby_installer",
            "-e",
            "puts RubyInstaller::Runtime::Msys2Installation.new.mingw_package_prefix",
        ])

        packages = ["%s-%s" % (mingw_package_prefix, package) for package in repository_ctx.attr.msys2_packages]
        _execute_command(repository_ctx, ["./dist/bin/ridk.cmd", "exec", "pacman", "--sync", "--noconfirm"] + packages)

    # Ruby 3.0 compatibility
    binpath = repository_ctx.path("dist/bin")
    if not binpath.get_child("bundle.cmd").exists:
        repository_ctx.symlink(
            "{}/bundle.bat".format(binpath),
            "{}/bundle.cmd".format(binpath),
        )
    if not binpath.get_child("bundle").exists:
        repository_ctx.file("dist/bin/bundle", _BUNDLE_BINSTUB)

def _install_via_ruby_build(repository_ctx, version):
    repository_ctx.report_progress("Downloading ruby-build %s" % repository_ctx.attr.ruby_build_version)
    repository_ctx.download_and_extract(
        url = _RUBY_BUILD_URL.format(version = repository_ctx.attr.ruby_build_version),
        output = "ruby-build",
        stripPrefix = "ruby-build-%s" % repository_ctx.attr.ruby_build_version,
    )

    repository_ctx.report_progress("Installing Ruby %s" % version)
    _execute_command(
        repository_ctx,
        ["ruby-build/bin/ruby-build", "--verbose", version, "dist", "--", "--disable-install-doc"],
        timeout = 1200,
        quiet = not repository_ctx.os.environ.get("RUBY_RULES_DEBUG", default = False),
    )

    repository_ctx.delete("ruby-build")

def _install_portable_ruby(repository_ctx, ruby_version, platform, checksums):
    """Install portable Ruby from bazel-contrib/portable-ruby project.

    Args:
        repository_ctx: Repository context
        ruby_version: Ruby version (e.g., "3.4.8")
        platform: Canonical platform key (e.g., "x86_64_linux")
        checksums: Dict mapping artifact names to SHA256 checksums

    Returns:
        The sha256 the archive was verified against, or None when unknown.
    """
    if platform not in PORTABLE_RUBY_PLATFORMS:
        fail("portable Ruby is not available for platform {}; supported: {}".format(
            platform,
            sorted(PORTABLE_RUBY_PLATFORMS),
        ))

    # Determine release suffix: explicit attr overrides built-in default
    suffix = repository_ctx.attr.portable_ruby_release_suffix
    if not suffix:
        suffix = PORTABLE_RUBY_DEFAULT_SUFFIXES.get(ruby_version, "1")

    artifact_name = _PORTABLE_RUBY_NAME.format(
        version = ruby_version,
        platform = platform,
    )

    # Get checksum if provided (Bazel will warn if not provided)
    kwargs = {}
    if artifact_name in checksums:
        kwargs["sha256"] = checksums[artifact_name]
    elif suffix in PORTABLE_RUBY_CHECKSUMS and artifact_name in PORTABLE_RUBY_CHECKSUMS[suffix]:
        kwargs["sha256"] = PORTABLE_RUBY_CHECKSUMS[suffix][artifact_name]

    repository_ctx.report_progress(
        "Downloading portable Ruby %s-%s for %s" % (ruby_version, suffix, platform),
    )
    repository_ctx.download_and_extract(
        url = _PORTABLE_RUBY_URL.format(
            release = ruby_version + "-" + suffix,
            name = artifact_name,
        ),
        output = "dist/",
        stripPrefix = "ruby-{}".format(ruby_version),
        **kwargs
    )
    return kwargs.get("sha256")

def _symlink_system_ruby(repository_ctx):
    _symlink_system_ruby_dir("bindir", repository_ctx)
    _symlink_system_ruby_dir("libdir", repository_ctx)
    _symlink_system_ruby_dir("rubyhdrdir", repository_ctx)

    engine = _execute_command(repository_ctx, ["ruby", "-e", "puts RbConfig::CONFIG['RUBY_BASE_NAME']"])
    return engine

def _symlink_system_ruby_dir(dirname, repository_ctx):
    prefix = _execute_command(repository_ctx, ["ruby", "-e", "puts RbConfig::CONFIG['prefix']"])
    path = _execute_command(repository_ctx, ["ruby", "-e", "puts RbConfig::CONFIG['{dirname}']".format(dirname = dirname)])
    src = repository_ctx.path(path)
    dirname = path.removeprefix(prefix).removeprefix("/")
    dst = repository_ctx.path("dist/{dirname}".format(dirname = dirname))
    if not dst.exists:
        repository_ctx.symlink(src, dst)

def _execute_command(repository_ctx, command, timeout = 600, quiet = False):
    result = repository_ctx.execute(command, timeout = timeout, quiet = quiet)
    if result.return_code != 0:
        fail("Command '{command}' failed ({code} exit code):\n{stdout}\n{stderr}".format(
            command = " ".join(command),
            code = result.return_code,
            stdout = result.stdout,
            stderr = result.stderr,
        ))
    return result.stdout.strip()

rb_download = repository_rule(
    implementation = _rb_download_impl,
    attrs = {
        "version": attr.string(
            doc = "Ruby version to install.",
        ),
        "version_file": attr.label(
            allow_single_file = [".ruby-version", ".tool-versions"],
            doc = "File to read Ruby version from.",
        ),
        "msys2_packages": attr.string_list(
            default = ["libyaml"],
            doc = """
Extra MSYS2 packages to install.

By default, contains `libyaml` (dependency of a `psych` gem).
""",
        ),
        "ruby_build_version": attr.string(
            default = RUBY_BUILD_VERSION,
            doc = """
Version of [ruby-build](https://github.com/rbenv/ruby-build/releases)
to install. You normally don't need to change this, unless `version` you pass is a new one
which isn't available in this ruby-build yet.
            """,
        ),
        "portable_ruby": attr.bool(
            default = False,
            doc = """
When set to True, downloads portable Ruby from bazel-contrib/portable-ruby instead of compiling via ruby-build.
Has no effect on JRuby, TruffleRuby, or Windows (which use their own installation methods).
""",
        ),
        "portable_ruby_release_suffix": attr.string(
            default = "",
            doc = """
Release suffix for portable Ruby downloads from bazel-contrib/portable-ruby.
The release tag is constructed as `{version}-{suffix}` (e.g. `4.0.2-1`).
When empty (default), the built-in PORTABLE_RUBY_DEFAULT_SUFFIXES mapping is used.
Set explicitly to pin to a specific rebuild (e.g. `"2"` for `4.0.2-2`).
""",
        ),
        "portable_ruby_checksums": attr.string_dict(
            default = {},
            doc = """
Platform checksums for portable Ruby downloads, overriding built-in checksums. Can be generated by running `bazel run @rules_ruby//tools/generate_portable_ruby_checksums`.

Keys: artifact names (e.g., ruby-3.4.8.x86_64_linux.tar.gz, ruby-3.4.8.arm64_darwin.tar.gz).
Values: SHA256 checksums for the corresponding platform.
""",
        ),
        "platform": attr.string(
            doc = """
Explicit canonical platform key (e.g. `x86_64_linux`). When set, overrides host
auto-detection and is used to select the right portable Ruby download. Used by
`rb_register_toolchains` when registering per-platform toolchains.
""",
            values = [""] + MULTI_PLATFORM_RUBY_PLATFORMS,
        ),
        "_build_tpl": attr.label(
            allow_single_file = True,
            default = "@rules_ruby//:ruby/private/download/BUILD.tpl",
        ),
        "_build_engine_tpl": attr.label(
            allow_single_file = True,
            default = "@rules_ruby//:ruby/private/download/BUILD.engine.tpl",
        ),
    },
)
