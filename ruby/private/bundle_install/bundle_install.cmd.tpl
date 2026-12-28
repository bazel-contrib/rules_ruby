@echo off

{env}

rem The output paths are arguments, so that Bazel can map them.
set "BUNDLE_BIN={relative_dir}%~2"
set "BUNDLE_PATH={relative_dir}%~1"
set "BUNDLE_PATH=%BUNDLE_PATH:/=\%"
set "binstubs_dir=%~2"
set "binstubs_dir=%binstubs_dir:/=\%"
set "bundler_exe=%~3"
set "bundler_exe=%bundler_exe:/=\%"

{ruby_path} "%bundler_exe%" install --standalone --local {extra_args}
{binstubs_cmd}

:: vim: ft=dosbatch
