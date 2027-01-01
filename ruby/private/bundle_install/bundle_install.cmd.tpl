@echo off

{env}

{ruby_path} {bundler_exe} install --standalone --local {extra_args}
if %ERRORLEVEL% NEQ 0 exit /b %ERRORLEVEL%

rem These name the output base and a random temporary directory. Only a build reads them.
set "bundle_dir=%CD%\{bundle_path}"
set "bundle_dir=%bundle_dir:/=\%"
for /r "%bundle_dir%" %%G in (gem_make.out mkmf.log) do if exist "%%G" del "%%G"
for /r "%bundle_dir%" %%G in (extconf.rb) do if exist "%%G" del /s /q "%%~dpGMakefile" "%%~dpGconfig.log" "%%~dpGconfig.status" >nul 2>&1
for /d %%G in ("%bundle_dir%\*") do for /d %%H in ("%%G\*") do if exist "%%H\build_info\*.info" del /q "%%H\build_info\*.info"

rem Last, as the exit code of this command is the exit code of the script.
{binstubs_cmd}

:: vim: ft=dosbatch
