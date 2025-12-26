# frozen_string_literal: true

require 'google/apis/slides_v1'
require 'google/apis/drive_v3'
require 'googleauth'
require 'googleauth/stores/file_token_store'
require 'fileutils'

module Rdeck
  class Client
    SCOPES = [
      Google::Apis::SlidesV1::AUTH_PRESENTATIONS,
      Google::Apis::DriveV3::AUTH_DRIVE
    ].freeze

    attr_reader :profile

    def initialize(profile: nil)
      @profile = profile
      @slides_service = nil
      @drive_service = nil
    end

    def slides_service
      @slides_service ||= begin
        service = Google::Apis::SlidesV1::SlidesService.new
        service.authorization = authorization
        service
      end
    end

    def drive_service
      @drive_service ||= begin
        service = Google::Apis::DriveV3::DriveService.new
        service.authorization = authorization
        service
      end
    end

    private

    def authorization
      @authorization ||= if ENV['DECK_SERVICE_ACCOUNT_KEY'] || ENV['RDECK_SERVICE_ACCOUNT_KEY']
                           service_account_auth
                         elsif ENV['DECK_ENABLE_ADC'] || ENV['RDECK_ENABLE_ADC']
                           application_default_credentials
                         elsif ENV['DECK_ACCESS_TOKEN'] || ENV['RDECK_ACCESS_TOKEN']
                           access_token_auth
                         else
                           oauth2_auth
                         end
    end

    def service_account_auth
      key_content = ENV['DECK_SERVICE_ACCOUNT_KEY'] || ENV.fetch('RDECK_SERVICE_ACCOUNT_KEY', nil)
      key_io = StringIO.new(key_content)
      authorizer = Google::Auth::ServiceAccountCredentials.make_creds(
        json_key_io: key_io,
        scope: SCOPES
      )
      authorizer.fetch_access_token!
      authorizer
    end

    def application_default_credentials
      Google::Auth.get_application_default(SCOPES)
    end

    def access_token_auth
      token = ENV['DECK_ACCESS_TOKEN'] || ENV.fetch('RDECK_ACCESS_TOKEN', nil)
      Signet::OAuth2::Client.new(access_token: token)
    end

    def oauth2_auth
      credentials_path = credentials_file_path
      token_path = token_file_path

      unless File.exist?(credentials_path)
        raise Error, "Credentials file not found at #{credentials_path}. " \
                     'Please download OAuth2 credentials from Google Cloud Console.'
      end

      client_id = Google::Auth::ClientId.from_file(credentials_path)
      token_store = Google::Auth::Stores::FileTokenStore.new(file: token_path)
      authorizer = Google::Auth::UserAuthorizer.new(client_id, SCOPES, token_store)

      user_id = 'default'
      credentials = authorizer.get_credentials(user_id)

      if credentials.nil?
        url = authorizer.get_authorization_url(base_url: 'urn:ietf:wg:oauth:2.0:oob')
        puts 'Open the following URL in your browser and enter the resulting code:'
        puts url
        print 'Code: '
        code = $stdin.gets.chomp
        credentials = authorizer.get_and_store_credentials_from_code(
          user_id: user_id,
          code: code,
          base_url: 'urn:ietf:wg:oauth:2.0:oob'
        )
      end

      credentials
    end

    def credentials_file_path
      base = Config.xdg_data_home
      FileUtils.mkdir_p(File.join(base, 'rdeck'))

      if @profile
        File.join(base, 'rdeck', "credentials-#{@profile}.json")
      else
        File.join(base, 'rdeck', 'credentials.json')
      end
    end

    def token_file_path
      base = Config.xdg_state_home
      FileUtils.mkdir_p(File.join(base, 'rdeck'))

      if @profile
        File.join(base, 'rdeck', "token-#{@profile}.json")
      else
        File.join(base, 'rdeck', 'token.json')
      end
    end
  end
end
