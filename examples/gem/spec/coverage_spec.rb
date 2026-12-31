# frozen_string_literal: true

require_relative 'spec_helper'
require 'bazel/runfiles'
require 'English'
require 'tmpdir'

module CoverageHelper
  def env(dir)
    helper = Bazel::Runfiles.create.rlocation(ENV.fetch('COVERAGE_HELPER'))
    {
      'BAZEL_TARGET' => nil,
      'COVERAGE' => '1',
      'COVERAGE_DIR' => dir,
      'COVERAGE_SRC_FILE' => 'counted.rb',
      'JRUBY_OPTS' => '--debug',
      'RUBYLIB' => [File.dirname(helper), ENV.fetch('RUBYLIB', nil)].compact.join(File::PATH_SEPARATOR),
      'RUBYOPT' => "-rrules_ruby_coverage #{ENV.fetch('RUBYOPT', nil)}"
    }
  end

  # Returns the exit status and the hits of the counted method in the report.
  def coverage(files)
    Dir.mktmpdir do |dir|
      files = { 'counted.rb' => "def counted\n  1\nend\ndef forked\n  counted\nend\ncounted\n",
                'child.rb' => "require_relative 'counted'\n" }.merge(files)
      files.each { |name, content| File.write(File.join(dir, name), content) }
      env = env(dir)
      # On Windows, JRuby ignores the chdir option of system and has no Process.waitall.
      Dir.chdir(dir) { system(env, RbConfig.ruby, 'parent.rb') }
      [$CHILD_STATUS.exitstatus, File.read(File.join(dir, 'ruby.dat')).scan(/^DA:2,(\d+)/).flatten]
    end
  end

  # Calls the counted method in the parent and in a forked process, which alone
  # covers the forked method.
  def fork_coverage(config, in_fork: 'forked')
    coverage('.simplecov' => config,
             'parent.rb' => "require_relative 'counted'\nProcess.wait(Process.fork { #{in_fork} })\n")
  end
end

RSpec.describe 'rules_ruby_coverage.rb' do
  include CoverageHelper

  it 'counts processes that run at the same time' do
    expect(coverage('parent.rb' => <<~RUBY)).to eq([0, %w[4]])
      require_relative 'counted'
      Array.new(3) { Thread.new { system(RbConfig.ruby, 'child.rb') } }.each(&:join)
    RUBY
  end

  it 'counts a process that ends while another one makes its report' do
    expect(coverage('parent.rb' => <<~RUBY)).to eq([0, %w[2]])
      require_relative 'counted'
      SimpleCov.at_exit { SimpleCov.result.tap { system(RbConfig.ruby, 'child.rb') }.format! }
    RUBY
  end

  it 'makes the report when the test sets the formatters' do
    expect(coverage('parent.rb' => <<~RUBY)).to eq([0, %w[1]])
      SimpleCov.formatters = [SimpleCov::Formatter::SimpleFormatter, SimpleCov::Formatter::LcovFormatter]
      require_relative 'counted'
    RUBY
  end
end

RSpec.describe 'rules_ruby_coverage.rb with other settings' do
  include CoverageHelper

  it 'keeps the results of all processes when a child has another directory' do
    expect(coverage('parent.rb' => <<~RUBY)).to eq([0, %w[2]])
      require_relative 'counted'
      system(RbConfig.ruby, 'child.rb')
      Dir.mkdir('other')
      Dir.chdir('other') { system(RbConfig.ruby, '-e', '0') }
    RUBY
  end

  it 'keeps the results of all processes when a child has other filters' do
    expect(coverage('parent.rb' => <<~RUBY)).to eq([0, %w[2]])
      require_relative 'counted'
      system(RbConfig.ruby, 'child.rb')
      system({ 'COVERAGE_FILTERS' => 'counted' }, RbConfig.ruby, '-e', '0')
    RUBY
  end

  it 'reports the test when it turns merging off' do
    expect(coverage('parent.rb' => <<~RUBY)).to eq([0, %w[1]])
      SimpleCov.use_merging false
      require_relative 'counted'
      system(RbConfig.ruby, '-e', '0')
    RUBY
  end
end

RSpec.describe 'rules_ruby_coverage.rb with stored results' do
  include CoverageHelper

  { 900 => 800, 60 => 500 }.each do |timeout, age|
    it "counts a process that ended #{age} seconds ago with a test timeout of #{timeout} seconds" do
      expect(coverage('.simplecov' => "ENV['TEST_TIMEOUT'] = '#{timeout}'\n", 'parent.rb' => <<~RUBY)).to eq([0, %w[2]])
        require_relative 'counted'
        system(RbConfig.ruby, 'child.rb')
        results = File.read('.resultset.json')
        File.write('.resultset.json', results.gsub(/"timestamp": ?\\K\\d+/) { |time| time.to_i - #{age} })
      RUBY
    end
  end

  # Without a sandbox, they are still in the working directory.
  it 'leaves out the results of an earlier run' do
    expect(coverage('parent.rb' => <<~RUBY)).to eq([0, %w[1]])
      system({ 'COVERAGE_DIR' => Dir.mkdir('earlier') && 'earlier' }, RbConfig.ruby, 'child.rb')
      require_relative 'counted'
    RUBY
  end
end

RSpec.describe 'rules_ruby_coverage.rb without stored results' do
  include CoverageHelper

  it 'reports a result that the test makes at exit' do
    expect(coverage('parent.rb' => <<~RUBY)).to eq([0, %w[1]])
      require_relative 'counted'
      SimpleCov.at_exit do
        SimpleCov::Result.new(Coverage.result.select { |file, _| file.end_with?('counted.rb') }).format!
      end
    RUBY
  end

  it 'reports a result that the test makes before it ends' do
    expect(coverage('parent.rb' => <<~RUBY)).to eq([0, %w[1]])
      require_relative 'counted'
      SimpleCov::Result.new(Coverage.result(stop: false, clear: false)).format!
    RUBY
  end
end

RSpec.describe 'rules_ruby_coverage.rb with parallel processes' do
  include CoverageHelper

  it 'makes the report in the first of several parallel workers' do
    workers = "ENV.update('PARALLEL_TEST_GROUPS' => '2', 'SIMPLECOV_RUN_ID' => '1')\nENV['TEST_ENV_NUMBER'] ||= ''\n"
    expect(coverage('.simplecov' => workers, 'parent.rb' => <<~RUBY)).to eq([0, %w[2]])
      system({ 'TEST_ENV_NUMBER' => '2' }, RbConfig.ruby, 'child.rb')
      require_relative 'counted'
    RUBY
  end

  # The child ends during the sleep if it does not wait for the report.
  it 'does not replace a newer report' do
    expect(coverage('parent.rb' => <<~RUBY)).to eq([0, %w[2]])
      require_relative 'counted'
      SimpleCov.at_exit do
        result = SimpleCov.result
        child = nil
        SimpleCov::ResultMerger.singleton_class.prepend(Module.new do
          define_method(:merged_result) do
            super().tap { (child = Thread.new { system(RbConfig.ruby, 'child.rb') }) && sleep(3) }
          end
        end)
        result.format!
        child.join
      end
    RUBY
  end
end

RSpec.describe 'rules_ruby_coverage.rb with forked processes', if: Process.respond_to?(:fork) do
  include CoverageHelper

  it 'counts them and checks the minimum for all processes together' do
    expect(fork_coverage("SimpleCov.enable_for_subprocesses true\nSimpleCov.minimum_coverage 90\n"))
      .to eq([0, %w[2]])
  end

  it 'counts them with a custom at_fork' do
    at_fork = "SimpleCov.command_name 'worker'; SimpleCov.start"
    expect(fork_coverage("SimpleCov.enable_for_subprocesses true\nSimpleCov.at_fork { #{at_fork} }\n"))
      .to eq([0, %w[2]])
  end

  # Rails does this in its parallel tests.
  it 'counts workers that store their own result' do
    expect(fork_coverage('', in_fork: "forked; SimpleCov.command_name 'worker'; SimpleCov.result"))
      .to eq([0, %w[2]])
  end
end
