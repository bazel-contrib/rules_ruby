# frozen_string_literal: true

# Loads the library with require_relative, which MRI resolves through the real
# path of this file instead of its runfiles symlink.
require_relative '../lib/gem/subtract'

raise 'GEM::Subtract is wrong' unless GEM::Subtract.new(3, 1).result == 2
