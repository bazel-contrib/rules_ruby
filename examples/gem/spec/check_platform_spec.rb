# frozen_string_literal: true

require_relative 'spec_helper'
require 'bazel/runfiles'
require 'fileutils'
require 'open3'
require 'tmpdir'

module CheckPlatformHelper
  def install(*dirs)
    dirs.each { |dir| FileUtils.mkdir_p(File.join(bundle, 'ruby/4.0.0', dir)) }
  end

  def check(*target, options: [])
    marker = File.join(bundle, 'marker')
    # The check runs without Bundler, which would look for gems for the platform set in `options`.
    output, status = Open3.capture2e({ 'RUBYOPT' => nil }, RbConfig.ruby, *options, script, bundle, marker, *target)
    [status.success?, output]
  end
end

RSpec.describe 'check_platform.rb' do
  include CheckPlatformHelper

  let(:script) { Bazel::Runfiles.create.rlocation(ENV.fetch('CHECK_PLATFORM')) }
  let(:bundle) { Dir.mktmpdir }

  after { FileUtils.remove_entry(bundle) }

  it 'accepts gems without native extensions for another platform' do
    install('gems/rake-13.2.1')

    expect(check('other')).to match([true, anything])
  end

  it 'accepts native gems for the platform of Ruby' do
    install('extensions/x86_64-linux/4.0.0/json-2.9.1')

    expect(check(Regexp.escape(RbConfig::CONFIG['arch']))).to match([true, anything])
  end

  it 'accepts native gems of a universal Ruby for both CPUs of macOS only' do
    install('extensions/universal-darwin-22/2.6.0/json-2.9.1')
    universal = File.join(bundle, 'universal.rb')
    File.write(universal, "RbConfig::CONFIG['arch'] = 'universal-darwin22'")
    results = [%w[aarch64|arm64 darwin], %w[x86_64|x64 darwin], %w[x86_64|x64 linux]].map do |target|
      check(*target, options: ['-r', universal]).first
    end

    expect(results).to eq([true, true, false])
  end

  it 'names the native gems for another platform' do
    install('extensions/x86_64-linux/4.0.0/json-2.9.1', 'gems/nokogiri-1.18.0-x86_64-linux-gnu')

    expect(check('other')).to match([false, /json-2.9.1, nokogiri-1.18.0-x86_64-linux-gnu$/])
  end
end
