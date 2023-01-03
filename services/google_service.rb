require "googleauth"
require "googleauth/stores/file_token_store"
require "google/cloud/secret_manager"


PROJECT_ID = '781899185754'

TOKEN_PATH = '/tmp/tokens.yaml'

CREDENTIALS_PATH = '/tmp/credentials.json'

APP_SECRETS = {
  GOOGLE_TOKEN: TOKEN_PATH,
  PROJECT_CREDENTIALS: CREDENTIALS_PATH,
}

class GoogleService
  def initialize
    client = Google::Cloud::SecretManager.secret_manager_service

    APP_SECRETS.each do |token, path|
      secret_id = "projects/#{PROJECT_ID}/secrets/#{token}/versions/latest"
      request   = Google::Cloud::SecretManager::V1::AccessSecretVersionRequest.new name: secret_id
      response  = client.access_secret_version request
      value     = response.payload.data

      prepare_api_token value, path
    end
  end

  def authorize(scope)
    client_id   = Google::Auth::ClientId.from_file CREDENTIALS_PATH
    token_store = Google::Auth::Stores::FileTokenStore.new file: TOKEN_PATH
    authorizer  = Google::Auth::UserAuthorizer.new(client_id, scope, token_store)

    authorizer.get_credentials 'default'
  end

  private

  def prepare_api_token(token_value, token_path)
    IO.write token_value, token_path # Copy API tokens to a writeable location
  end
end
