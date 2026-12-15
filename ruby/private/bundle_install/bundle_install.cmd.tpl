@echo off

:: Resolve tool directories before native extensions change directories.
set "bundle_build_path="
:collect_build_tools
if "%~1"=="" goto install_bundle
set "bundle_build_path=%bundle_build_path%%~dp1;"
shift
goto collect_build_tools
:install_bundle
{env}

{ruby_path} {bundler_exe} install --standalone --local {extra_args}
{binstubs_cmd}

:: vim: ft=dosbatch
