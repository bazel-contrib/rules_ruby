load("@rules_ruby//ruby:defs.bzl", "rb_gem_build", "rb_gem_install")
load("@rules_shell//shell:sh_test.bzl", "sh_test")

rb_gem_build(
    name = "gem-build",
    data = ["bin/hello"],
    gemspec = "executable.gemspec",
)

rb_gem_install(
    name = "gem-install",
    gem = ":gem-build",
)

sh_test(
    name = "shebang_test",
    srcs = ["shebang_test.sh"],
    data = [":gem-install"],
)
