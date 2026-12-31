# frozen_string_literal: true

# Builds an extension with the script that rb_bundle_install loads into Ruby, and checks that the
# compiler and linker output names no paths. JRuby has no mkmf, and TruffleRuby its own flags.
exit unless RUBY_ENGINE == 'ruby'

require 'fileutils'
require 'rbconfig'
require 'tmpdir'

script = File.expand_path(ARGV.fetch(0))

EXTCONF = <<~'RUBY'
  require 'mkmf'
  $INCFLAGS << " -I#{ENV['RULES_RUBY_BUILD_ROOT']}/include"
  # Paths in compressed debug sections could not be found.
  $DLDFLAGS << ' -Wl,--compress-debug-sections=none' if RUBY_PLATFORM.include?('linux')
  create_makefile('example')
  system('make', exception: true)
RUBY

SOURCE = <<~C
  #include <ruby.h>
  #include <answer.h>
  void Init_example(void) { rb_define_global_const("ANSWER", INT2FIX(answer)); }
C

Dir.mktmpdir do |tmp|
  root = File.realpath(tmp)
  ext = "#{root}/bundle/ext"
  FileUtils.mkdir_p([ext, "#{root}/include"])
  File.write("#{root}/include/answer.h", 'int answer = 42;')
  File.write("#{ext}/example.c", SOURCE)
  File.write("#{ext}/extconf.rb", EXTCONF)
  env = { 'RULES_RUBY_BUILD_ROOT' => root, 'RULES_RUBY_BUNDLE_PATH' => "#{root}/bundle" }
  system(env, RbConfig.ruby, '-r', script, 'extconf.rb', chdir: ext, exception: true)

  object = File.binread("#{ext}/example.o")
  extension = File.binread("#{ext}/example.#{RbConfig::CONFIG['DLEXT']}")
  %w[/proc/self/cwd/include /vendor/bundle/ext /ruby/include].each do |path|
    abort "example.o does not name #{path}" unless object.include?(path)
  end
  abort 'example.o names the build directory' if object.include?(root)
  abort 'example.o names the directory of Ruby' if object.include?("#{RbConfig::CONFIG['prefix']}/")
  abort 'the extension names the build directory' if extension.include?(root)
  abort 'the extension has a debug map' if extension.include?('example.o')

  # The build directory can be below the prefix of a system Ruby.
  File.write("#{root}/prefix.rb", "RbConfig::CONFIG['prefix'] = '#{File.dirname(root)}'")
  File.delete("#{ext}/example.o")
  system(env, RbConfig.ruby, '-r', "#{root}/prefix.rb", '-r', script, 'extconf.rb', chdir: ext, exception: true)
  object = File.binread("#{ext}/example.o")
  abort 'example.o names the build directory below /ruby' if object.include?("/ruby/#{File.basename(root)}")
end
