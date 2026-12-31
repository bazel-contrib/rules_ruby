# frozen_string_literal: true

# Fails if a bundle has native gems and Ruby runs on another platform than the target.
bundle, marker, *target = ARGV
installed_for = RbConfig::CONFIG['arch']
# Apple's Ruby builds native gems for both CPUs.
installed_for += ' (arm64, x86_64)' if installed_for.start_with?('universal-')

unless target.all? { |pattern| installed_for.match?(pattern) }
  gems = Dir.glob('*/*/extensions/*/*/*', base: bundle)
  gems += Dir.glob('*/*/gems/*', base: bundle).grep(/-(x86|x86_64|x64|arm|arm64|aarch64)-(linux|darwin|mingw)/)
  unless gems.empty?
    names = gems.map { |gem| File.basename(gem) }.uniq.sort.join(', ')
    abort "These gems are installed for #{installed_for}, but the target platform is #{target.join(' ')}: #{names}"
  end
end

File.write(marker, '')
