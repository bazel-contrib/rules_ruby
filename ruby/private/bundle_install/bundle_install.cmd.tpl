@echo off

{env}

{ruby_path} {bundler_exe} install --standalone --local {extra_args}
if %ERRORLEVEL% NEQ 0 exit /b %ERRORLEVEL%
{binstubs_cmd}

:: vim: ft=dosbatch
