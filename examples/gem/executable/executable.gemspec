# frozen_string_literal: true

Gem::Specification.new do |s|
  s.name = 'executable'
  s.version = '0.1.0'

  s.authors = ['Foo Bar']
  s.license = 'MIT'
  s.metadata['rubygems_mfa_required'] = 'true'

  s.summary = 'Example gem with an executable'

  s.bindir = 'bin'
  s.executables = ['hello']
  s.required_ruby_version = '>= 3.0'
end
