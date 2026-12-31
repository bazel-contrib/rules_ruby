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

    # Processes may end at the same time, so each report has all results stored
    # so far, and the last one has all of them.
    module RulesRubyMergedReport
      def format(result)
        # SimpleCov 1.x deprecates use_merging in favor of merging.
        return super unless SimpleCov.public_send(SimpleCov.respond_to?(:merging) ? :merging : :use_merging)

        SimpleCov::ResultMerger.synchronize_resultset do
          super(SimpleCov::ResultMerger.merged_result || result)
        end
      end
    end

    # A test can also set this formatter itself, so change the class and not a subclass.
    SimpleCov::Formatter::LcovFormatter.prepend(RulesRubyMergedReport)
    SimpleCov::Formatter::LcovFormatter.config do |config|
      config.report_with_single_file = true
      config.single_report_path = File.join(ENV.fetch('COVERAGE_DIR'), 'ruby.dat')
    end

    SimpleCov.formatter = SimpleCov::Formatter::LcovFormatter
    # SimpleCov merges the results of all processes, but only under different names.
    SimpleCov.command_name "#{ENV['BAZEL_TARGET'] || 'ruby'} (#{Process.pid})"
    # By default it ignores processes that ended more than 10 minutes ago.
    SimpleCov.merge_timeout [600, ENV['TEST_TIMEOUT'].to_i].max
    # With its own coverage_dir, SimpleCov 1.4 makes no report in parallel workers by default.
    SimpleCov.finalize_merge true if SimpleCov.respond_to?(:finalize_merge)

    # SimpleCov 1.x deprecates add_filter in favor of skip, which 0.22 lacks.
    skip_filter = SimpleCov.respond_to?(:skip) ? :skip : :add_filter

    SimpleCov.start do
      coverage_dir ENV.fetch('COVERAGE_DIR')

      if RUBY_ENGINE == 'jruby'
        # JRuby resolves files to their absolute realpaths (outside the sandbox).
        # We must set root to match these realpaths.
        src_file = ENV['COVERAGE_SRC_FILE']
        src_file_real_path = File.realpath(File.join(Dir.pwd, src_file))
        workspace_root = src_file_real_path.delete_suffix(src_file)
        root workspace_root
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
