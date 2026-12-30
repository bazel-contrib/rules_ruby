# frozen_string_literal: true

require_relative 'spec_helper'

RSpec.describe 'JRuby', if: RUBY_ENGINE == 'jruby' do
  it 'does not share a class-data archive between processes' do
    jvm_arguments = java.lang.management.ManagementFactory.getRuntimeMXBean.getInputArguments

    expect(jvm_arguments.grep(/SharedArchive/)).to be_empty
  end
end
