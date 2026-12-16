# frozen_string_literal: true

if ENV['COVERAGE'] == '1'
  # Targets without a bundle have no BUNDLE_GEMFILE. Bundler would then look
  # for a Gemfile above the working directory and raise an error that
  # `rescue LoadError` does not catch.
  if ENV['BUNDLE_GEMFILE']
    begin
      require 'bundler/setup'
    rescue StandardError, LoadError => e
      warn "Coverage enabled but Bundler setup failed: #{e.message}"
    end
  end

  begin
    require 'simplecov'
    require 'simplecov-lcov'

    SimpleCov::Formatter::LcovFormatter.config do |config|
      config.report_with_single_file = true
      config.single_report_path = ENV['COVERAGE_OUTPUT_FILE']
    end

    SimpleCov.formatter = SimpleCov::Formatter::LcovFormatter
    SimpleCov.command_name ENV['BAZEL_TARGET'] if ENV['BAZEL_TARGET']

    # SimpleCov 1.x deprecates add_filter in favor of skip, which 0.22 lacks.
    skip_filter = SimpleCov.respond_to?(:skip) ? :skip : :add_filter

    # MRI loads a file required with require_relative from the real path of the
    # requiring file, outside the runfiles directory that is the SimpleCov root.
    # Report such files by their runfiles path, so the root filter keeps them.
    src_file = ENV['COVERAGE_SRC_FILE'].to_s
    src_path = File.join(Dir.pwd, src_file)
    src_real_path = File.file?(src_path) ? File.realpath(src_path) : src_path
    if RUBY_ENGINE != 'jruby' && src_real_path != src_path && src_real_path.end_with?("/#{src_file}")
      require 'coverage'
      real_root = src_real_path.delete_suffix(src_file)
      runfiles_root = "#{Dir.pwd}/"
      to_runfiles = ->(file) { file.start_with?(real_root) ? runfiles_root + file.delete_prefix(real_root) : file }
      # A file loaded through both paths has two entries; add up their counts.
      merge = lambda do |key, a, b|
        case a
        when Hash then a.merge(b) { |k, x, y| merge.call(k, x, y) }
        when Integer then a + b
        when Array
          # Line numbers for oneshot_lines, per-line counts otherwise.
          next a | b if key == :oneshot_lines

          a.zip(b).map { |x, y| (x || y) && (x.to_i + y.to_i) }
        else b
        end
      end
      normalize = lambda do |result|
        result.each_with_object({}) do |(file, coverage), normalized|
          file = to_runfiles.call(file)
          normalized[file] = normalized.key?(file) ? merge.call(nil, normalized[file], coverage) : coverage
        end
      end
      Coverage.singleton_class.prepend(Module.new do
        define_method(:result) { |**kwargs| normalize.call(super(**kwargs)) }
        define_method(:peek_result) { normalize.call(super()) }
      end)
    end

    SimpleCov.start do
      if RUBY_ENGINE == 'jruby'
        # JRuby resolves files to their absolute realpaths (outside the sandbox).
        # We must set root to match these realpaths.
        src_file = ENV['COVERAGE_SRC_FILE']
        src_file_real_path = File.realpath(File.join(Dir.pwd, src_file))
        workspace_root = src_file_real_path.delete_suffix(src_file)
        root workspace_root
        # Redirect output to writable sandbox.
        coverage_dir Dir.pwd
      else
        # MRI preserves the loaded paths (the symlinks in the sandbox).
        # We must set root to the sandbox root.
        root Dir.pwd
      end

      SimpleCov.public_send(skip_filter, '/external/')
      SimpleCov.public_send(skip_filter, '/spec/')
      SimpleCov.public_send(skip_filter, '/test/')

      if ENV['COVERAGE_FILTERS']
        ENV['COVERAGE_FILTERS'].split(',').each do |filter|
          SimpleCov.public_send(skip_filter, filter.strip)
        end
      end
    end
  rescue LoadError => e
    warn "Coverage enabled but simplecov or simplecov-lcov gems not found: #{e.message}"
  end
end
