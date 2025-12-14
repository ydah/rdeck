# frozen_string_literal: true

require_relative "lib/limner/version"

Gem::Specification.new do |spec|
  spec.name = "limner"
  spec.version = Limner::VERSION
  spec.authors = ["Yudai Takada"]
  spec.email = [""]

  spec.summary = "Convert Markdown presentations to Google Slides"
  spec.description = "A CLI tool that applies Markdown-written presentations to Google Slides, " \
                     "enabling continuous deck creation with content and design separation."
  spec.homepage = "https://github.com/ydah/limner"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"

  spec.files = Dir.glob(%w[
    LICENSE.txt
    README.md
    CHANGELOG.md
    lib/**/*.rb
    exe/*
  ]).reject { |f| File.directory?(f) }

  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  # Core dependencies
  spec.add_dependency "google-apis-slides_v1", "~> 0.20"
  spec.add_dependency "google-apis-drive_v3", "~> 0.50"
  spec.add_dependency "googleauth", "~> 1.8"
  spec.add_dependency "thor", "~> 1.3"
  spec.add_dependency "commonmarker", ">= 1", "< 3"
  spec.add_dependency "listen", "~> 3.8"
  spec.add_dependency "ruby-vips", "~> 2.2"
  spec.add_dependency "pstore", "~> 0.1"
  spec.add_dependency "ostruct", "~> 0.6"

  # Development dependencies
  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.12"
  spec.add_development_dependency "webmock", "~> 3.18"
  spec.add_development_dependency "vcr", "~> 6.2"
end
