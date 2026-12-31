"Helpers to get location of files in runfiles. Vendored from aspect_bazel_lib"

# https://github.com/aspect-build/bazel-lib/blob/ddac9c46c3bff4cf8d0118a164c75390dbec2da9/lib/paths.bzl
BASH_RLOCATION_FUNCTION = r"""
# --- begin runfiles.bash initialization v2 ---
set -uo pipefail; f=bazel_tools/tools/bash/runfiles/runfiles.bash
source "${RUNFILES_DIR:-/dev/null}/$f" 2>/dev/null || \
source "$(grep -sm1 "^$f " "${RUNFILES_MANIFEST_FILE:-/dev/null}" | cut -f2- -d' ')" 2>/dev/null || \
source "$0.runfiles/$f" 2>/dev/null || \
source "$(grep -sm1 "^$f " "$0.runfiles_manifest" | cut -f2- -d' ')" 2>/dev/null || \
source "$(grep -sm1 "^$f " "$0.exe.runfiles_manifest" | cut -f2- -d' ')" 2>/dev/null || \
{ echo>&2 "ERROR: cannot find $f"; exit 1; }; f=; set -e
# --- end runfiles.bash initialization v2 ---
"""

# https://github.com/aspect-build/bazel-lib/blob/ddac9c46c3bff4cf8d0118a164c75390dbec2da9/lib/windows_utils.bzl
# Normalized to CRLF; cmd.exe can't reliably find batch labels in LF-only .cmd files.
BATCH_RLOCATION_FUNCTION = r"""
rem Usage of rlocation function:
rem        call :rlocation <runfile_path> <abs_path> [<fallback>]
rem        The rlocation function maps the given <runfile_path> to its absolute
rem        path and stores the result in a variable named <abs_path>.
rem        If the <runfile_path> doesn't exist in the runfiles, this function
rem        stores <fallback>, or fails if there is none.
:: Start of rlocation
goto :rlocation_end
:rlocation
if "%~2" equ "" (
  echo>&2 ERROR: Expected two arguments for rlocation function.
  exit 1
)
if "%RUNFILES_MANIFEST_ONLY%" neq "1" (
  set %~2=%~1
  exit /b 0
)
if exist "%RUNFILES_DIR%" (
  set RUNFILES_MANIFEST_FILE=%RUNFILES_DIR%_manifest
)
if "%RUNFILES_MANIFEST_FILE%" equ "" (
  set RUNFILES_MANIFEST_FILE=%~f0.runfiles\MANIFEST
)
if not exist "%RUNFILES_MANIFEST_FILE%" (
  set RUNFILES_MANIFEST_FILE=%~f0.runfiles_manifest
)
set MF=%RUNFILES_MANIFEST_FILE:/=\%
set runfile_path=%~1
set abs_path=
if not exist "%MF%" (
  set RUNFILES_MANIFEST_FILE=
  goto :rlocation_tree
)
for /F "tokens=1* usebackq" %%i in (`%SYSTEMROOT%\system32\findstr.exe /l /c:"!runfile_path! " "%MF%"`) do (
  set abs_path=%%j
)
:: The manifest has no entries for files inside directories (e.g. Bundler
:: binstubs under `bin/private`), so look up the nearest parent directory entry
:: and append the rest of the path to it.
if "!abs_path!" equ "" (
  set "rlocation_dir=!runfile_path!"
  set "rlocation_rest="
  call :rlocation_parent
)
if not exist "!abs_path!" goto :rlocation_tree
set %~2=!abs_path!
exit /b 0
:: Without a manifest, or with one from another machine, look in the runfiles
:: tree. Use the target of a symlink, because Windows can't start ruby.exe
:: through one.
:rlocation_tree
if "%~3" neq "" set "abs_path=%~3"
set "rlocation_root=!RUNFILES_DIR!"
if not defined RUNFILES_DIR set "rlocation_root=%~f0.runfiles"
for %%i in ("!rlocation_root!\%~1") do if exist "%%~fi" (
  set "RUNFILES_DIR=!rlocation_root!"
  set RUNFILES_MANIFEST_FILE=
  set "abs_path=%%~fi"
  if not exist "%%~fi\" for /F "tokens=2 delims=[]" %%j in ('dir /a:l "%%~fi" 2^>nul') do set "abs_path=%%j"
)
if "!abs_path!" equ "" (
  echo>&2 ERROR: !runfile_path! not found in the runfiles
  exit 1
)
set "abs_path=!abs_path:\\?\=!"
set "%~2=!abs_path:\=/!"
exit /b 0
:rlocation_parent
if "!rlocation_dir!" equ "" exit /b 0
set "rlocation_char=!rlocation_dir:~-1!"
set "rlocation_dir=!rlocation_dir:~0,-1!"
if "!rlocation_char!" neq "/" (
  set "rlocation_rest=!rlocation_char!!rlocation_rest!"
  goto :rlocation_parent
)
for /F "tokens=1* usebackq" %%i in (`%SYSTEMROOT%\system32\findstr.exe /b /l /c:"!rlocation_dir! " "%MF%"`) do (
  set abs_path=%%j
)
if "!abs_path!" neq "" (
  set "abs_path=!abs_path!/!rlocation_rest!"
  exit /b 0
)
set "rlocation_rest=/!rlocation_rest!"
goto :rlocation_parent
:rlocation_end
:: End of rlocation
""".replace("\r\n", "\n").replace("\n", "\r\n")

def is_windows(ctx):
    windows_constraint = ctx.attr._windows_constraint[platform_common.ConstraintValueInfo]
    return ctx.target_platform_has_constraint(windows_constraint)

def convert_env_to_script(ctx, env):
    """Converts an env dictionary to a string of batch/shell commands.

    Args:
        ctx: rule context
        env: dictionary of environment variables

    Returns:
        a string with export environment variables commands.
    """
    environment = []
    if is_windows(ctx):
        export_command = "set"
        newline = "\r\n"  # keep the generated .cmd CRLF; see BATCH_RLOCATION_FUNCTION
    else:
        export_command = "export"
        newline = "\n"

    for (name, value) in env.items():
        command = "{command} {name}={value}".format(command = export_command, name = name, value = value)
        environment.append(command)

    return newline.join(environment)

def resolve_bundle_build_env(ruby_path, bundle_build_env):
    """Makes the relative paths in `bundle_build_env` absolute at action time.

    Each value has the form `<flag>=<path>`, with `<path>` relative to the
    toolchain root: the directory two levels above the `ruby` binary
    (`<root>/dist/bin/ruby`). The result is a shell value that prefixes the
    path with `$PWD`, the execroot when the action starts. Paths are resolved on
    the machine that runs the action, so this also works with remote execution.

    Only for shell scripts. Windows toolchains never set `bundle_build_env`.

    Args:
        ruby_path: exec path of the toolchain `ruby` binary
        bundle_build_env: dict of environment variable name to relative value

    Returns:
        dict of environment variable name to a quoted shell value
    """
    root = ruby_path.rpartition("/")[0].rpartition("/")[0].rpartition("/")[0]
    resolved = {}
    for name, value in bundle_build_env.items():
        flag, sep, path = value.partition("=")
        if not sep:
            fail("invalid bundle_build_env value for %s: %r (expected <flag>=<path>)" % (name, value))
        if root:
            path = root + "/" + path
        resolved[name] = '"%s=$PWD/%s"' % (flag, path)
    return resolved

def normalize_path(ctx, path):
    """Converts path to an OS-specific equivalent.

    Args:
        ctx: rule context
        path: filepath string

    Returns:
        an OS-specific path.
    """
    if is_windows(ctx):
        return path.replace("/", "\\")
    else:
        return path.replace("\\", "/")

def join_and_indent(items, indentation_level = 2):
    """Converts a list or dict of strings into a pretty indented BUILD literal.

    Lists produce `["a", "b", ...]`; dicts produce `{"k": "v", ...}` — both
    multi-line with each entry on its own line.

    Args:
        items: list of strings, or dict of string -> string
        indentation_level: how many 4 spaces to indent with

    Returns:
        indented string
    """
    indentation = "    " * indentation_level
    close_indentation = indentation[:-4]

    if type(items) == "dict":
        body = "".join([
            '\n%s"%s": "%s",' % (indentation, k, v)
            for k, v in items.items()
        ])
        return "{" + body + "\n" + close_indentation + "}"

    body = "".join([
        '\n%s"%s",' % (indentation, item)
        for item in items
    ])
    return "[" + body + "\n" + close_indentation + "]"

def normalize_bzlmod_repository_name(name):
    """Converts Bzlmod repostory to its private name.

    This is needed to define a target that is called the same as the repository.
    For example, given a canonical name "rules_ruby+override+ruby+bundle" or
    "rules_ruby~override~ruby~bundle",
    the function would return "bundle" as the name.

    This is a hacky workaround and will be fixed upstream.
    See https://github.com/bazelbuild/bazel/issues/20486.

    Args:
        name: canonical repository name

    Returns:
        repository name
    """
    if "+" in name:
        return name.rpartition("+")[-1]

    return name.rpartition("~")[-1]

def to_rlocation_path(ctx, source):
    """Returns source path that can be used with runfiles library.

    Args:
        ctx: The rule context.
        source: The source file.

    Returns:
        A string representing the path in runfiles.
    """
    if source.short_path.startswith("../"):
        return source.short_path[3:]

    # For files in the same workspace as the rule being evaluated.
    workspace_name = source.owner.workspace_name
    if not workspace_name:
        workspace_name = ctx.workspace_name

    if workspace_name:
        return workspace_name + "/" + source.short_path

    return source.short_path
