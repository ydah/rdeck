# frozen_string_literal: true

require "thor"

module Limner
  # CLI provides command-line interface using Thor
  class CLI < Thor
    class_option :profile, type: :string, desc: "Profile name"

    desc "apply DECK_FILE", "Apply deck written in markdown to Google Slides"
    option :presentation_id, aliases: "-i", type: :string, desc: "Presentation ID"
    option :title, aliases: "-t", type: :string, desc: "Presentation title"
    option :page, aliases: "-p", type: :string, desc: "Pages to apply (e.g., '1,3-5')"
    option :code_block_to_image_command, aliases: "-c", type: :string, desc: "Command to convert code blocks to images"
    option :folder_id, type: :string, desc: "Folder ID for temporary images"
    option :watch, aliases: "-w", type: :boolean, default: false, desc: "Watch file for changes"
    option :verbose, aliases: "-v", type: :boolean, default: false, desc: "Verbose output"
    def apply(deck_file)
      config = Config.load(options[:profile])
      parser = Markdown::Parser.new(File.dirname(deck_file))
      md = parser.parse_file(deck_file, config)

      presentation_id = options[:presentation_id] || md.frontmatter&.presentation_id
      raise Error, "Presentation ID is required (use -i or specify in frontmatter)" unless presentation_id

      client = Client.new(profile: options[:profile])
      presentation = Presentation.new(presentation_id, client: client)

      if options[:watch]
        watch_and_apply(deck_file, config, presentation)
      else
        slides = md.to_slides(options[:code_block_to_image_command])
        pages = parse_pages(options[:page], slides.size)
        apply_instance = Apply.new(presentation)
        apply_instance.apply(slides, pages: pages)
        puts "Applied to #{presentation_id}"
      end
    rescue StandardError => e
      handle_error(e)
    end

    desc "new [MARKDOWN_FILE]", "Create new presentation"
    option :title, aliases: "-t", type: :string, desc: "Presentation title"
    option :base, aliases: "-b", type: :string, desc: "Base presentation ID to copy from"
    option :folder_id, type: :string, desc: "Folder ID to create presentation in"
    def new(markdown_file = nil)
      config = Config.load(options[:profile])
      client = Client.new(profile: options[:profile])

      base_id = options[:base] || config.base_presentation_id
      folder_id = options[:folder_id] || config.folder_id

      presentation = if base_id
                       Presentation.create_from(base_id, client: client, folder_id: folder_id)
                     else
                       Presentation.create(client: client, folder_id: folder_id)
                     end

      presentation.update_title(options[:title]) if options[:title]

      if markdown_file
        title = options[:title] || "Untitled Presentation"
        Markdown::Frontmatter.apply_to_file(markdown_file, title, presentation.id)
        warn "Applied frontmatter to #{markdown_file}"
      end

      puts presentation.id
    rescue StandardError => e
      handle_error(e)
    end

    desc "ls", "List Google Slides presentations"
    def ls
      client = Client.new(profile: options[:profile])
      Presentation.list(client).each do |pres|
        puts "#{pres.id}\t#{pres.title}"
      end
    rescue StandardError => e
      handle_error(e)
    end

    desc "ls-layouts DECK_FILE_OR_ID", "List layouts of Google Slides presentation"
    option :presentation_id, aliases: "-i", type: :string, desc: "Presentation ID"
    def ls_layouts(deck_file_or_id = nil)
      presentation_id = resolve_presentation_id(deck_file_or_id, options[:presentation_id])
      raise Error, "Presentation ID is required" unless presentation_id

      client = Client.new(profile: options[:profile])
      presentation = Presentation.new(presentation_id, client: client)

      presentation.list_layouts.each { |layout| puts layout }
    rescue StandardError => e
      handle_error(e)
    end

    desc "open DECK_FILE_OR_ID", "Open Google Slides presentation in browser"
    option :presentation_id, aliases: "-i", type: :string, desc: "Presentation ID"
    def open(deck_file_or_id = nil)
      presentation_id = resolve_presentation_id(deck_file_or_id, options[:presentation_id])
      raise Error, "Presentation ID is required" unless presentation_id

      url = "https://docs.google.com/presentation/d/#{presentation_id}/"
      puts url

      # Try to open in browser
      if RUBY_PLATFORM.match?(/darwin/)
        system("open '#{url}'")
      elsif RUBY_PLATFORM.match?(/linux/)
        system("xdg-open '#{url}'")
      elsif RUBY_PLATFORM.match?(/mswin|mingw|cygwin/)
        system("start '#{url}'")
      end
    rescue StandardError => e
      handle_error(e)
    end

    desc "export DECK_FILE_OR_ID", "Export deck to PDF"
    option :presentation_id, aliases: "-i", type: :string, desc: "Presentation ID"
    option :out, aliases: "-o", type: :string, desc: "Output file path"
    def export(deck_file_or_id = nil)
      presentation_id = resolve_presentation_id(deck_file_or_id, options[:presentation_id])
      raise Error, "Presentation ID is required" unless presentation_id

      client = Client.new(profile: options[:profile])
      presentation = Presentation.new(presentation_id, client: client)

      output = options[:out] || begin
        base = deck_file_or_id && File.exist?(deck_file_or_id) ? File.basename(deck_file_or_id, ".*") : "deck"
        "#{base}.pdf"
      end

      File.binwrite(output, presentation.export_pdf)
      puts "Exported to #{output}"
    rescue StandardError => e
      handle_error(e)
    end

    desc "doctor", "Check limner environment and configuration"
    def doctor
      puts "Limner Doctor"
      puts "=" * 50

      # Check Ruby version
      puts "\nRuby version: #{RUBY_VERSION}"
      if Gem::Version.new(RUBY_VERSION) >= Gem::Version.new("3.1.0")
        puts "  ✓ Ruby version OK"
      else
        puts "  ✗ Ruby 3.1.0 or higher required"
      end

      # Check config files
      puts "\nConfiguration:"
      config_path = Config.find_config_path(options[:profile])
      if config_path
        puts "  ✓ Config found at: #{config_path}"
      else
        puts "  ✗ No config file found"
        puts "    Expected locations:"
        puts "      - #{File.join(Config.xdg_config_home, 'limner', 'config.yml')}"
        puts "      - #{File.join(Config.xdg_config_home, 'limner', 'config.yaml')}"
      end

      # Check credentials
      puts "\nCredentials:"
      client = Client.new(profile: options[:profile])
      credentials_path = client.send(:credentials_file_path)
      if File.exist?(credentials_path)
        puts "  ✓ Credentials found at: #{credentials_path}"
      else
        puts "  ✗ No credentials file found at: #{credentials_path}"
        puts "    Please download OAuth2 credentials from Google Cloud Console"
      end

      # Test API connection
      puts "\nAPI Connection:"
      begin
        presentations = Presentation.list(client)
        puts "  ✓ Successfully connected to Google APIs"
        puts "    Found #{presentations.size} presentations"
      rescue StandardError => e
        puts "  ✗ Failed to connect to Google APIs"
        puts "    Error: #{e.message}"
      end
    rescue StandardError => e
      handle_error(e)
    end

    desc "version", "Show version"
    def version
      puts "limner version #{Limner::VERSION}"
    end

    private

    def resolve_presentation_id(file_or_id, option_id)
      return option_id if option_id

      if file_or_id && File.exist?(file_or_id)
        parser = Markdown::Parser.new(File.dirname(file_or_id))
        md = parser.parse_file(file_or_id)
        return md.frontmatter&.presentation_id
      end

      file_or_id
    end

    def parse_pages(page_str, total)
      return (1..total).to_a unless page_str

      pages = []
      page_str.split(",").each do |part|
        if part.include?("-")
          range_parts = part.split("-")
          start_page = range_parts[0].empty? ? 1 : range_parts[0].to_i
          end_page = range_parts[1].empty? ? total : range_parts[1].to_i
          pages += (start_page..end_page).to_a
        else
          pages << part.to_i
        end
      end
      pages.uniq.sort
    end

    def watch_and_apply(deck_file, config, presentation)
      require "listen"

      parser = Markdown::Parser.new(File.dirname(deck_file))

      listener = Listen.to(File.dirname(deck_file), only: /#{Regexp.escape(File.basename(deck_file))}$/) do |modified, added, _removed|
        if modified.any? || added.any?
          begin
            md = parser.parse_file(deck_file, config)
            slides = md.to_slides(options[:code_block_to_image_command])
            apply_instance = Apply.new(presentation)
            apply_instance.apply(slides)
            puts "Applied changes at #{Time.now}"
          rescue StandardError => e
            warn "Error applying changes: #{e.message}"
          end
        end
      end

      puts "Watching #{deck_file} for changes..."
      puts "Press Ctrl+C to stop"
      listener.start
      sleep
    end

    def handle_error(error)
      case error
      when Limner::Error
        warn "Error: #{error.message}"
        exit 1
      when Google::Apis::Error
        warn "Google API Error: #{error.message}"
        exit 1
      else
        warn "Unexpected error: #{error.class}: #{error.message}"
        warn error.backtrace.join("\n") if options[:verbose]
        exit 1
      end
    end
  end
end
