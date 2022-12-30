require "googleauth"
require "googleauth/stores/file_token_store"


CREDENTIALS_SECRET_PATH = '/secrets/project/PROJECT_CREDENTIALS'
TOKEN_SECRET_PATH = '/secrets/google/GOOGLE_TOKEN'
TOKEN_PATH = '/tmp/tokens.yaml'

class GoogleService
  def prepare_api_token
    IO.copy_stream(TOKEN_SECRET_PATH, TOKEN_PATH) # Copy API tokens to a writeable location
  end

  def authorize(scope)
    prepare_api_token

    client_id = Google::Auth::ClientId.from_file CREDENTIALS_SECRET_PATH
    token_store = Google::Auth::Stores::FileTokenStore.new file: TOKEN_PATH
    authorizer = Google::Auth::UserAuthorizer.new(client_id, scope, token_store)

    authorizer.get_credentials 'default'
  end
end
