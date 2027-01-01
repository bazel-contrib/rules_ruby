#!/usr/bin/env bash
set -euo pipefail

# Runs the script of `rb_bundle_install` with a fake `bundle install`. A failed install must fail
# the script and keep the build logs; one that works must delete them.
template="$PWD/$1"
cd "$(mktemp -d "$TEST_TMPDIR/install.XXXXXX")"

case "$template" in
    *.cmd.tpl)
        install="call fake.cmd"
        binstubs='if not exist "bin" mkdir "bin"'
        script=install.cmd
        run=(cmd.exe //c "$script")
        # Bazel makes the output directories before the action.
        mkdir bin
        cat >fake.cmd <<'EOF'
@if not exist bundle\ruby\ext\lib mkdir bundle\ruby\ext\lib bundle\ruby\3.4.0\build_info
@for %%F in (gem_make.out mkmf.log ext\extconf.rb ext\Makefile ext\lib\Makefile ext\lib\config.log ext\lib\config.status 3.4.0\build_info\gem.info) do @echo x>bundle\ruby\%%F
@exit /b %FAKE_STATUS%
EOF
        ;;
    *)
        install="bash fake.sh"
        binstubs="mkdir -p bin"
        script=install.sh
        run=(bash "$script")
        cat >fake.sh <<'EOF'
mkdir -p bundle/ruby/ext/lib bundle/ruby/3.4.0/build_info
cd bundle/ruby
touch gem_make.out mkmf.log ext/extconf.rb ext/Makefile ext/lib/Makefile ext/lib/config.log ext/lib/config.status 3.4.0/build_info/gem.info
exit "$FAKE_STATUS"
EOF
        ;;
esac
sed -e "s/{ruby_path} {bundler_exe}/$install/" -e "s/{binstubs_cmd}/$binstubs/" \
    -e 's/{bundle_path}/bundle/' -e 's/{env}//' -e 's/{extra_args}//' "$template" >"$script"

check() {
    local status=0
    FAKE_STATUS="$1" "${run[@]}" || status=$?
    if [ "$status" -ne "$1" ]; then
        echo "the install exited with $1, but the script with $status" >&2
        exit 1
    fi
    for file in gem_make.out mkmf.log ext/Makefile ext/lib/Makefile ext/lib/config.log ext/lib/config.status 3.4.0/build_info/gem.info; do
        if [ "$1" -ne 0 ] && [ ! -e "bundle/ruby/$file" ]; then
            echo "$file is gone after a failed install" >&2
            exit 1
        elif [ "$1" -eq 0 ] && [ -e "bundle/ruby/$file" ]; then
            echo "$file is left after the install" >&2
            exit 1
        fi
    done
}

check 3
check 0
