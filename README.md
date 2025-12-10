# Limner

Limner is a Ruby CLI tool that converts Markdown presentations to Google Slides, enabling continuous deck creation with content and design separation.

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
gem 'limner'
```

And then execute:

```bash
$ bundle install
```

Or install it yourself as:

```bash
$ gem install limner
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
$ limner new

# Create with a title and save ID to markdown file
$ limner new deck.md -t "My Presentation"

# Create from a base template
$ limner new deck.md -t "My Presentation" -b <base-presentation-id>
```

### Apply Markdown to Slides

```bash
# Apply markdown to presentation
$ limner apply deck.md

# Specify presentation ID via command line
$ limner apply deck.md -i <presentation-id>

# Apply specific pages
$ limner apply deck.md -p 1,3-5

# Watch mode - automatically apply on file changes
$ limner apply deck.md -w
```

### Other Commands

```bash
# List your presentations
$ limner ls

# List available layouts
$ limner ls-layouts deck.md

# Open presentation in browser
$ limner open deck.md

# Export to PDF
$ limner export deck.md -o presentation.pdf

# Check environment and configuration
$ limner doctor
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
- `~/.config/limner/config.yml`
- `~/.config/limner/config-{profile}.yml` (for profiles)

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
2. Save to `~/.local/share/limner/credentials.json`
3. Run any limner command - you'll be prompted to authorize

### Service Account

```bash
export LIMNER_SERVICE_ACCOUNT_KEY='{ "type": "service_account", ... }'
limner apply deck.md
```

### Application Default Credentials

```bash
export LIMNER_ENABLE_ADC=1
limner apply deck.md
```

### Access Token

```bash
export LIMNER_ACCESS_TOKEN="ya29...."
limner apply deck.md
```

## Profiles

Use profiles to manage multiple Google accounts:

```bash
# Use a specific profile
limner apply deck.md --profile work

# Profile files
~/.config/limner/config-work.yml
~/.local/share/limner/credentials-work.json
~/.local/state/limner/token-work.json
```

## Development

After checking out the repo, run:

```bash
bundle install
bundle exec rake spec  # Run tests
bundle exec limner     # Run CLI
```

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/ydah/limner.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Acknowledgments

This project is a Ruby port of [deck](https://github.com/k1LoW/deck) by k1LoW. The original Go implementation provided the specification and inspiration for this Ruby version.
