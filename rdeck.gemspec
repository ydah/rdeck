# frozen_string_literal: true

require_relative 'lib/rdeck/version'

Gem::Specification.new do |spec|
  spec.name = 'rdeck'
  spec.version = Rdeck::VERSION
  spec.authors = ['Yudai Takada']
  spec.email = ['t.yudai92@gmail.com']

  spec.summary = 'Convert Markdown presentations to Google Slides'
  spec.description = 'A CLI tool that applies Markdown-written presentations to Google Slides, ' \
                     'enabling continuous deck creation with content and design separation.'
  spec.homepage = 'https://github.com/ydah/rdeck'
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 3.2.0'

  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = spec.homepage
  spec.metadata['changelog_uri'] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata['rubygems_mfa_required'] = 'true'

  spec.files = Dir.glob(%w[LICENSE.txt README.md CHANGELOG.md lib/**/*.rb exe/*]).reject { |f| File.directory?(f) }

  spec.bindir = 'exe'
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ['lib']

  spec.add_dependency 'commonmarker', '>= 2.6', '< 4.0'
  spec.add_dependency 'google-apis-drive_v3', '~> 0.76'
  spec.add_dependency 'google-apis-slides_v1', '~> 0.31'
  spec.add_dependency 'googleauth', '~> 1.16'
  spec.add_dependency 'listen', '~> 3.9'
  spec.add_dependency 'ostruct', '~> 0.6'
  spec.add_dependency 'pstore', '~> 0.2'
  spec.add_dependency 'ruby-vips', '~> 2.3'
end
