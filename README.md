<div align="center">

# Rdeck

<p align="center">
  <a href="https://rubygems.org/gems/rdeck"><img src="https://img.shields.io/gem/v/rdeck?style=flat-square&amp;label=gem&amp;color=319e8c&amp;logo=rubygems&amp;logoColor=white" alt="RubyGems version"></a>
  <a href="https://rubygems.org/gems/rdeck"><img src="https://img.shields.io/gem/dt/rdeck?style=flat-square&amp;label=downloads&amp;color=4d69af" alt="Total RubyGems downloads"></a>
  <a href="rdeck.gemspec"><img src="https://img.shields.io/badge/Ruby-3.2%2B-cc342d?style=flat-square&amp;logo=ruby&amp;logoColor=white" alt="Ruby &gt;= 3.2.0"></a>
  <a href="https://github.com/ydah/rdeck/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/ydah/rdeck/ci.yml?style=flat-square&amp;branch=main&amp;label=CI" alt="CI status"></a>
  <a href="LICENSE.txt"><img src="https://img.shields.io/badge/license-MIT-356aa0?style=flat-square" alt="MIT license"></a>
</p>

<p align="center">
  <a href="https://github.com/ydah/rdeck/actions/workflows/codeql.yml"><img src="https://img.shields.io/github/actions/workflow/status/ydah/rdeck/codeql.yml?style=flat-square&amp;branch=main&amp;label=CodeQL" alt="CodeQL status"></a>
  <a href="https://github.com/ydah/rdeck/actions/workflows/zizmor.yml"><img src="https://img.shields.io/github/actions/workflow/status/ydah/rdeck/zizmor.yml?style=flat-square&amp;branch=main&amp;label=zizmor" alt="zizmor status"></a>
  <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/changelog-history-626b80?style=flat-square" alt="Changelog"></a>
  <a href="https://github.com/ydah/rdeck/issues"><img src="https://img.shields.io/github/issues/ydah/rdeck?style=flat-square&amp;label=issues" alt="Open issues"></a>
</p>

<p align="center">
  <a href="#features">Features</a> · <a href="#installation">Installation</a> · <a href="#usage">Usage</a> · <a href="#configuration">Configuration</a> · <a href="#development">Development</a>
</p>

</div>

Rdeck is a Ruby CLI tool that converts Markdown presentations to Google Slides, enabling continuous deck creation with content and design separation.

This is a Ruby implementation of the [deck](https://github.com/k1LoW/deck) tool originally written in Go.

## Features

- Convert Markdown files to Google Slides presentations
- Support for CommonMark and GitHub Flavored Markdown (GFM)
- Automatic slide layout detection
- Support for images, tables, and block quotes
- Code blocks with syntax highlighting (via external command)
- Incremental updates - only modify changed slides
- File watching mode for live updates
- Custom style support
- Multiple authentication methods (OAuth2, Service Account, ADC)
- Profile support for multiple Google accounts

## Installation

Add this line to your application's Gemfile:

```ruby
gem 'rdeck'
```

And then execute:

```bash
$ bundle install
```

Or install it yourself as:

```bash
$ gem install rdeck
```

## Prerequisites

### Google Cloud Setup

1. Create a project in [Google Cloud Console](https://console.cloud.google.com/)
2. Enable the Google Slides API and Google Drive API
3. Create OAuth2 credentials or a Service Account
4. Download the credentials file

### System Dependencies

- Ruby 3.1.0 or higher
- libvips (for image processing)

On macOS:
```bash
brew install vips
```

On Ubuntu/Debian:
```bash
sudo apt-get install libvips-dev
```

## Usage

### Create a New Presentation

```bash
# Create a blank presentation
$ rdeck new

# Create with a title and save ID to markdown file
$ rdeck new deck.md -t "My Presentation"

# Create from a base template
$ rdeck new deck.md -t "My Presentation" -b <base-presentation-id>
```

### Apply Markdown to Slides

```bash
# Apply markdown to presentation
$ rdeck apply deck.md

# Specify presentation ID via command line
$ rdeck apply deck.md -i <presentation-id>

# Apply specific pages
$ rdeck apply deck.md -p 1,3-5

# Watch mode - automatically apply on file changes
$ rdeck apply deck.md -w
```

### Other Commands

```bash
# List your presentations
$ rdeck ls

# List available layouts
$ rdeck ls-layouts deck.md

# Open presentation in browser
$ rdeck open deck.md

# Export to PDF
$ rdeck export deck.md -o presentation.pdf

# Check environment and configuration
$ rdeck doctor
```

## Markdown Format

### Basic Structure

```markdown
---
presentationID: your-presentation-id
title: My Presentation
---

# First Slide Title

This is the content of the first slide.

---

## Second Slide

- Bullet point 1
- Bullet point 2
  - Nested bullet

---

# Slide with Image

![alt text](path/to/image.png)

---

# Slide with Table

| Header 1 | Header 2 |
|----------|----------|
| Cell 1   | Cell 2   |
| Cell 3   | Cell 4   |
```

### Frontmatter Options

```yaml
---
presentationID: your-presentation-id  # Required for apply
title: My Presentation
breaks: true  # Treat single line breaks as <br>
codeBlockToImageCommand: "command to convert code"
defaults:
  - if: page == 1
    layout: title
  - if: titles.size() == 0
    layout: blank
---
```

### Page Configuration

Use HTML comments with JSON to configure individual pages:

```markdown
<!-- {"layout": "title-and-body"} -->
<!-- {"freeze": true} -->
<!-- {"skip": true} -->

# Slide Title

Content here

<!-- This is a speaker note -->
```

### Supported Markdown Features

- **Headers** (H1-H6): Mapped to title, subtitle, or body based on hierarchy
- **Bold** and *italic* text
- [Links](https://example.com)
- `Inline code`
- Bullet lists (ordered and unordered)
- Nested lists
- > Block quotes
- Tables
- Images
- ~~Strikethrough~~
- Horizontal rules (for page breaks: `---`)

## Configuration

Configuration files are located at:
- `~/.config/rdeck/config.yml`
- `~/.config/rdeck/config-{profile}.yml` (for profiles)

Example configuration:

```yaml
# Base presentation to copy from
basePresentationID: "abc123..."

# Default folder for new presentations
folderID: "xyz789..."

# Default line break behavior
breaks: true

# Command to convert code blocks to images
codeBlockToImageCommand: "code2img"

# Default conditions for layout selection
defaults:
  - if: page == 1
    layout: title
  - if: titles.size() == 1 && headings[2].size() == 1
    layout: section
```

## Authentication

### OAuth2 (Default)

1. Download OAuth2 credentials from Google Cloud Console
2. Save to `~/.local/share/rdeck/credentials.json`
3. Run any rdeck command - you'll be prompted to authorize

### Service Account

```bash
export RDECK_SERVICE_ACCOUNT_KEY='{ "type": "service_account", ... }'
rdeck apply deck.md
```

### Application Default Credentials

```bash
export RDECK_ENABLE_ADC=1
rdeck apply deck.md
```

### Access Token

```bash
export RDECK_ACCESS_TOKEN="ya29...."
rdeck apply deck.md
```

## Profiles

Use profiles to manage multiple Google accounts:

```bash
# Use a specific profile
rdeck apply deck.md --profile work

# Profile files
~/.config/rdeck/config-work.yml
~/.local/share/rdeck/credentials-work.json
~/.local/state/rdeck/token-work.json
```

## Development

After checking out the repo, run:

```bash
bundle install
bundle exec rake spec  # Run tests
bundle exec rdeck      # Run CLI
```

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/ydah/rdeck.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Acknowledgments

This project is a Ruby port of [deck](https://github.com/k1LoW/deck) by k1LoW. The original Go implementation provided the specification and inspiration for this Ruby version.
