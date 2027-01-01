# frozen_string_literal: true

# Runs an extconf.rb with the script that rb_bundle_install loads into Ruby, and checks which
# RUNPATHs the Makefile keeps. JRuby builds no C extensions, and TruffleRuby adds no RUNPATH to its lib.
exit unless RUBY_ENGINE == 'ruby'

require 'fileutils'
require 'rbconfig'
require 'tmpdir'

script = File.expand_path(ARGV.fetch(0))

# Ruby has no RPATHFLAG on macOS, so this sets one. mkmf joins both flags, and `-L%s` cannot be
# mixed with `%1$-s`.
SETUP = <<~RUBY
  require 'mkmf'
  if RPATHFLAG.empty?
    LIBPATHFLAG.replace(' -L%1$-s')
    RPATHFLAG.replace(' -Wl,-rpath,%1$-s')
  end
RUBY

EXTCONF = <<~RUBY
  dir_config('foo')
  dir_config('ruby-copy')
  abort 'foo was not found' unless have_library('foo', 'foo')
  # The program must find the shared library when it runs.
  abort 'a program with foo does not run' unless try_run('int foo(void); int main(void) { return foo(); }')
  $LIBPATH << '$(libdir)/sub'
  create_makefile('example')
RUBY

# A Ruby to build for, with another shared library in its lib directory.
TARGET_RBCONFIG = <<~RUBY
  module RbConfig
    LIBDIR = { 'libdir' => File.join(__dir__, 'foo/lib') }.freeze
    CONFIG = ::RbConfig::CONFIG.merge(LIBDIR)
    MAKEFILE_CONFIG = ::RbConfig::MAKEFILE_CONFIG.merge(LIBDIR)
    def self.expand(val, config = CONFIG) = ::RbConfig.expand(val, config)
  end
RUBY

def check(condition, message)
  abort "#{message}:\n#{File.read('Makefile')[/^LIBPATH = .*/]}" unless condition
end

def check_target(env, script)
  File.write('extconf.rb', "#{SETUP}create_makefile('example')\n")
  File.write('target.rb', TARGET_RBCONFIG)
  system(env, RbConfig.ruby, '-r', script, 'extconf.rb', "--target-rbconfig=#{Dir.pwd}/target.rb", exception: true)
  check(File.read('Makefile')[/^LIBPATH = .*/].include?('-Wl,-rpath,$(libdir)'),
        'a target lib directory with another shared library is gone from the RUNPATH')
end

Dir.mktmpdir do |tmp|
  root = File.realpath(tmp)
  Dir.chdir(root)
  FileUtils.mkdir_p(%w[foo/lib ruby-copy/lib])
  %w[foo ruby-copy].each { |dir| File.write("#{dir}/lib/libruby-static.a", '') }
  File.write('foo.c', 'int foo(void) { return 0; }')
  soext = RbConfig::CONFIG['SOEXT']
  library = "#{root}/foo/lib/libfoo.#{soext}"
  name = soext == 'dylib' ? ['-install_name', '@rpath/libfoo.dylib'] : []
  system('cc', '-shared', '-fPIC', *name, '-o', library, 'foo.c', exception: true)
  File.delete('foo.c')
  File.write('extconf.rb', SETUP + EXTCONF)
  env = { 'RULES_RUBY_BUILD_ROOT' => root, 'RULES_RUBY_BUNDLE_PATH' => "#{root}/bundle" }
  system(env, RbConfig.ruby, '-r', script, 'extconf.rb', "--with-foo-dir=#{root}/foo",
         "--with-ruby-copy-dir=#{root}/ruby-copy", exception: true)

  rpaths = File.read('Makefile').scan(/-Wl,-rpath,(\S+)/).flatten
  lib = Dir.children(RbConfig::CONFIG['libdir']).grep(/\.(so|dylib)/)
  only_ruby = lib.all? { |file| file.start_with?('libruby') }
  check(!only_ruby || !rpaths.include?('$(libdir)'), "Ruby's lib directory is still in the RUNPATH")
  check(!rpaths.include?("#{root}/ruby-copy/lib"), 'the copy of Ruby is still in the RUNPATH')
  check(rpaths.include?("#{root}/foo/lib"), 'a directory with another shared library is gone from the RUNPATH')
  check(rpaths.include?('$(libdir)/sub'), 'a directory below that of Ruby is gone from the RUNPATH')
  check(File.read('Makefile')[/^LIBPATH = .*/].include?('-L$(libdir) '), 'the -L flag of Ruby is gone')
  check_target(env, script) if RUBY_VERSION >= '3.4' # when mkmf got --target-rbconfig
end
