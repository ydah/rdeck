# frozen_string_literal: true

RSpec.describe Rdeck::CLI do
  let(:cli) { described_class.new }

  describe '#run' do
    context 'with no arguments' do
      it 'shows help' do
        expect { cli.run([]) }.to output(/rdeck - Convert Markdown presentations to Google Slides/).to_stdout
      end
    end

    context 'with help command' do
      it 'shows help for help' do
        expect { cli.run(['help']) }.to output(/rdeck - Convert Markdown presentations to Google Slides/).to_stdout
      end

      it 'shows help for --help' do
        expect { cli.run(['--help']) }.to output(/rdeck - Convert Markdown presentations to Google Slides/).to_stdout
      end

      it 'shows help for -h' do
        expect { cli.run(['-h']) }.to output(/rdeck - Convert Markdown presentations to Google Slides/).to_stdout
      end
    end

    context 'with version command' do
      it 'shows version for version' do
        expect { cli.run(['version']) }.to output(/rdeck version #{Rdeck::VERSION}/).to_stdout
      end

      it 'shows version for --version' do
        expect { cli.run(['--version']) }.to output(/rdeck version #{Rdeck::VERSION}/).to_stdout
      end

      it 'shows version for -v' do
        expect { cli.run(['-v']) }.to output(/rdeck version #{Rdeck::VERSION}/).to_stdout
      end
    end

    context 'with unknown command' do
      it 'shows error and exits' do
        expect do
          cli.run(['unknown'])
        rescue SystemExit
          nil
        end.to output(/Unknown command: unknown/).to_stderr
      end
    end
  end

  describe '#run_apply' do
    let(:config) { instance_double(Rdeck::Config) }
    let(:parser) { instance_double(Rdeck::Markdown::Parser) }
    let(:markdown_document) { instance_double('MarkdownDocument') }
    let(:frontmatter) { instance_double('Frontmatter', presentation_id: 'test-id') }
    let(:client) { instance_double(Rdeck::Client) }
    let(:presentation) { instance_double(Rdeck::Presentation) }
    let(:apply_instance) { instance_double(Rdeck::Apply) }
    let(:slides) { [] }

    before do
      allow(Rdeck::Config).to receive(:load).and_return(config)
      allow(Rdeck::Markdown::Parser).to receive(:new).and_return(parser)
      allow(parser).to receive(:parse_file).and_return(markdown_document)
      allow(markdown_document).to receive(:frontmatter).and_return(frontmatter)
      allow(markdown_document).to receive(:to_slides).and_return(slides)
      allow(Rdeck::Client).to receive(:new).and_return(client)
      allow(Rdeck::Presentation).to receive(:new).and_return(presentation)
      allow(Rdeck::Apply).to receive(:new).and_return(apply_instance)
      allow(apply_instance).to receive(:apply)
      allow(File).to receive(:dirname).and_return('/test/dir')
    end

    it 'applies deck with presentation ID option' do
      expect(apply_instance).to receive(:apply).with(slides, pages: [])

      expect do
        cli.run(['apply', 'test.md', '-i', 'test-id'])
      rescue SystemExit
        nil
      end.to output(/Applied to test-id/).to_stdout
    end

    it 'uses frontmatter presentation ID if option not provided' do
      expect(Rdeck::Presentation).to receive(:new).with('test-id', client: client)

      expect do
        cli.run(['apply', 'test.md'])
      rescue SystemExit
        nil
      end.to output(/Applied to test-id/).to_stdout
    end

    it 'raises error if no presentation ID available' do
      allow(frontmatter).to receive(:presentation_id).and_return(nil)

      expect do
        cli.run(['apply', 'test.md'])
      rescue SystemExit
        nil
      end.to output(/Presentation ID is required/).to_stderr
    end

    it 'shows error if DECK_FILE is missing' do
      expect do
        cli.run(['apply'])
      rescue SystemExit
        nil
      end.to output(/DECK_FILE is required/).to_stderr
    end
  end

  describe '#run_new' do
    let(:config) { instance_double(Rdeck::Config, base_presentation_id: nil, folder_id: nil) }
    let(:client) { instance_double(Rdeck::Client) }
    let(:presentation) { instance_double(Rdeck::Presentation, id: 'new-id') }

    before do
      allow(Rdeck::Config).to receive(:load).and_return(config)
      allow(Rdeck::Client).to receive(:new).and_return(client)
      allow(Rdeck::Presentation).to receive(:create).and_return(presentation)
      allow(Rdeck::Presentation).to receive(:create_from).and_return(presentation)
    end

    it 'creates new presentation without markdown file' do
      expect(Rdeck::Presentation).to receive(:create).with(client: client, folder_id: nil)

      expect do
        cli.run(['new'])
      rescue SystemExit
        nil
      end.to output(/new-id/).to_stdout
    end

    it 'creates new presentation with title' do
      expect(presentation).to receive(:update_title).with('My Title')

      expect do
        cli.run(['new', '-t', 'My Title'])
      rescue SystemExit
        nil
      end.to output(/new-id/).to_stdout
    end

    it 'creates presentation from base' do
      expect(Rdeck::Presentation).to receive(:create_from).with('base-id', client: client, folder_id: nil)

      expect do
        cli.run(['new', '-b', 'base-id'])
      rescue SystemExit
        nil
      end.to output(/new-id/).to_stdout
    end

    it 'applies frontmatter to markdown file' do
      allow(Rdeck::Markdown::Frontmatter).to receive(:apply_to_file)
      expect(Rdeck::Markdown::Frontmatter).to receive(:apply_to_file).with('deck.md', 'My Title', 'new-id')
      expect(presentation).to receive(:update_title).with('My Title')

      expect do
        cli.run(['new', 'deck.md', '-t', 'My Title'])
      rescue SystemExit
        nil
      end.to output(/new-id/).to_stdout
    end
  end

  describe '#run_ls' do
    let(:client) { instance_double(Rdeck::Client) }
    let(:presentation1) { instance_double('Presentation', id: 'id1', title: 'Title 1') }
    let(:presentation2) { instance_double('Presentation', id: 'id2', title: 'Title 2') }

    before do
      allow(Rdeck::Client).to receive(:new).and_return(client)
      allow(Rdeck::Presentation).to receive(:list).with(client).and_return([presentation1, presentation2])
      allow(Rdeck::Config).to receive(:load).and_return(instance_double(Rdeck::Config))
    end

    it 'lists presentations' do
      expect do
        cli.run(['ls'])
      rescue SystemExit
        nil
      end.to output(/id1\tTitle 1\nid2\tTitle 2/).to_stdout
    end
  end

  describe '#run_ls_layouts' do
    let(:client) { instance_double(Rdeck::Client) }
    let(:presentation) { instance_double(Rdeck::Presentation) }

    before do
      allow(Rdeck::Client).to receive(:new).and_return(client)
      allow(Rdeck::Presentation).to receive(:new).and_return(presentation)
      allow(presentation).to receive(:list_layouts).and_return(['TITLE', 'TITLE_AND_BODY'])
      allow(Rdeck::Config).to receive(:load).and_return(instance_double(Rdeck::Config))
    end

    it 'lists layouts for presentation ID' do
      expect do
        cli.run(['ls-layouts', '-i', 'test-id'])
      rescue SystemExit
        nil
      end.to output(/TITLE\nTITLE_AND_BODY/).to_stdout
    end

    it 'raises error if no presentation ID provided' do
      expect do
        cli.run(['ls-layouts'])
      rescue SystemExit
        nil
      end.to output(/Presentation ID is required/).to_stderr
    end
  end

  describe '#run_open' do
    let(:client) { instance_double(Rdeck::Client) }

    before do
      allow(Rdeck::Client).to receive(:new).and_return(client)
      allow(Rdeck::Config).to receive(:load).and_return(instance_double(Rdeck::Config))
      allow_any_instance_of(Kernel).to receive(:system)
    end

    it 'opens presentation URL' do
      expect do
        cli.run(['open', 'test-id'])
      rescue SystemExit
        nil
      end.to output(%r{https://docs.google.com/presentation/d/test-id/}).to_stdout
    end

    it 'raises error if no presentation ID provided' do
      expect do
        cli.run(['open'])
      rescue SystemExit
        nil
      end.to output(/Presentation ID is required/).to_stderr
    end
  end

  describe '#run_export' do
    let(:client) { instance_double(Rdeck::Client) }
    let(:presentation) { instance_double(Rdeck::Presentation) }
    let(:pdf_data) { 'PDF content' }

    before do
      allow(Rdeck::Client).to receive(:new).and_return(client)
      allow(Rdeck::Presentation).to receive(:new).and_return(presentation)
      allow(presentation).to receive(:export_pdf).and_return(pdf_data)
      allow(File).to receive(:binwrite)
      allow(Rdeck::Config).to receive(:load).and_return(instance_double(Rdeck::Config))
    end

    it 'exports presentation to PDF' do
      expect(File).to receive(:binwrite).with('deck.pdf', pdf_data)

      expect do
        cli.run(['export', 'test-id'])
      rescue SystemExit
        nil
      end.to output(/Exported to deck.pdf/).to_stdout
    end

    it 'exports to custom output file' do
      expect(File).to receive(:binwrite).with('custom.pdf', pdf_data)

      expect do
        cli.run(['export', 'test-id', '-o', 'custom.pdf'])
      rescue SystemExit
        nil
      end.to output(/Exported to custom.pdf/).to_stdout
    end
  end

  describe '#run_doctor' do
    let(:client) { instance_double(Rdeck::Client) }
    let(:config) { instance_double(Rdeck::Config) }

    before do
      allow(Rdeck::Config).to receive(:load).and_return(config)
      allow(Rdeck::Config).to receive(:find_config_path).and_return('/path/to/config.yml')
      allow(Rdeck::Config).to receive(:xdg_config_home).and_return('/home/user/.config')
      allow(Rdeck::Client).to receive(:new).and_return(client)
      allow(client).to receive(:send).with(:credentials_file_path).and_return('/path/to/credentials.json')
      allow(File).to receive(:exist?).and_return(true)
      allow(Rdeck::Presentation).to receive(:list).and_return([])
    end

    it 'runs doctor checks' do
      expect do
        cli.run(['doctor'])
      rescue SystemExit
        nil
      end.to output(/Rdeck Doctor/).to_stdout
    end

    it 'checks Ruby version' do
      expect do
        cli.run(['doctor'])
      rescue SystemExit
        nil
      end.to output(/Ruby version:/).to_stdout
    end

    it 'checks configuration' do
      expect do
        cli.run(['doctor'])
      rescue SystemExit
        nil
      end.to output(/Configuration:/).to_stdout
    end

    it 'checks API connection' do
      expect do
        cli.run(['doctor'])
      rescue SystemExit
        nil
      end.to output(/API Connection:/).to_stdout
    end
  end

  describe '#parse_pages' do
    it 'returns all pages if no page string provided' do
      result = cli.send(:parse_pages, nil, 5)
      expect(result).to eq([1, 2, 3, 4, 5])
    end

    it 'parses single page' do
      result = cli.send(:parse_pages, '3', 5)
      expect(result).to eq([3])
    end

    it 'parses comma-separated pages' do
      result = cli.send(:parse_pages, '1,3,5', 10)
      expect(result).to eq([1, 3, 5])
    end

    it 'parses page ranges' do
      result = cli.send(:parse_pages, '2-4', 10)
      expect(result).to eq([2, 3, 4])
    end

    it 'parses mixed pages and ranges' do
      result = cli.send(:parse_pages, '1,3-5,8', 10)
      expect(result).to eq([1, 3, 4, 5, 8])
    end

    it 'handles open-ended ranges' do
      result = cli.send(:parse_pages, '3-', 5)
      expect(result).to eq([3, 4, 5])
    end

    it 'handles ranges from beginning' do
      result = cli.send(:parse_pages, '-3', 5)
      expect(result).to eq([1, 2, 3])
    end

    it 'removes duplicates and sorts' do
      result = cli.send(:parse_pages, '5,2,3,2,1', 10)
      expect(result).to eq([1, 2, 3, 5])
    end
  end

  describe '#resolve_presentation_id' do
    it 'returns option_id if provided' do
      result = cli.send(:resolve_presentation_id, nil, 'option-id')
      expect(result).to eq('option-id')
    end

    it 'returns file_or_id if no option and file does not exist' do
      allow(File).to receive(:exist?).and_return(false)
      result = cli.send(:resolve_presentation_id, 'some-id', nil)
      expect(result).to eq('some-id')
    end

    it 'extracts presentation ID from markdown file' do
      parser = instance_double(Rdeck::Markdown::Parser)
      md = instance_double('MarkdownDocument')
      frontmatter = instance_double('Frontmatter', presentation_id: 'file-id')

      allow(File).to receive(:exist?).with('deck.md').and_return(true)
      allow(File).to receive(:dirname).and_return('/test/dir')
      allow(Rdeck::Markdown::Parser).to receive(:new).and_return(parser)
      allow(parser).to receive(:parse_file).and_return(md)
      allow(md).to receive(:frontmatter).and_return(frontmatter)

      result = cli.send(:resolve_presentation_id, 'deck.md', nil)
      expect(result).to eq('file-id')
    end
  end

  describe 'error handling' do
    it 'handles Rdeck::Error' do
      allow(Rdeck::Config).to receive(:load).and_raise(Rdeck::Error.new('Config error'))

      expect do
        begin
          cli.run(['apply', 'test.md'])
        rescue SystemExit
          # Expected to exit
        end
      end.to output(/Error: Config error/).to_stderr
    end

    it 'handles Google::Apis::Error' do
      allow(Rdeck::Config).to receive(:load).and_raise(Google::Apis::Error.new('API error'))

      expect do
        begin
          cli.run(['apply', 'test.md'])
        rescue SystemExit
          # Expected to exit
        end
      end.to output(/Google API Error: API error/).to_stderr
    end

    it 'handles unexpected errors' do
      allow(Rdeck::Config).to receive(:load).and_raise(StandardError.new('Unexpected error'))

      expect do
        begin
          cli.run(['apply', 'test.md'])
        rescue SystemExit
          # Expected to exit
        end
      end.to output(/Unexpected error: StandardError: Unexpected error/).to_stderr
    end
  end
end
