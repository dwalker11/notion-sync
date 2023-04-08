require "googleauth"
require "googleauth/stores/file_token_store"
require "google/cloud/secret_manager"
require "singleton"


class GoogleService
  include Singleton

  attr_reader :project_id, :token_path, :credentials_path

  def initialize
    @project_id       = '781899185754'
    @token_path       = '/tmp/tokens.yaml'
    @credentials_path = '/tmp/credentials.json'

    client = Google::Cloud::SecretManager.secret_manager_service

    {
      GOOGLE_TOKEN: @token_path,
      PROJECT_CREDENTIALS: @credentials_path,
    }.each do |name, path|
      secret_id = "projects/#{@project_id}/secrets/#{name}/versions/latest"
      request   = Google::Cloud::SecretManager::V1::AccessSecretVersionRequest.new(name: secret_id)
      response  = client.access_secret_version(request)
      token     = response.payload.data

      IO.write path, token # Copy API tokens to a writeable location
    end
  end

  def authorize(scope)
    client_id   = Google::Auth::ClientId.from_file(@credentials_path)
    token_store = Google::Auth::Stores::FileTokenStore.new(file: @token_path)
    authorizer  = Google::Auth::UserAuthorizer.new(client_id, scope, token_store)

    authorizer.get_credentials 'default'
  end
end
