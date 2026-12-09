require "rails_helper"

# The avatar is sent in the background by the Stimulus "avatar-cropper" (fetch, then page reload):
# the server answers without a redirect, otherwise fetch follows it as a PATCH to a route that does not exist
RSpec.describe "User avatar", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user) }

  before { sign_in user }

  describe "PATCH /users/:id/avatar" do
    it "saves the photo and answers without a redirect" do
      photo = fixture_file_upload("artist.png", "image/png")

      patch avatar_user_path(user), params: { avatar: photo }

      expect(response).to have_http_status(:no_content)
      expect(user.reload.avatar).to be_attached
      expect(flash[:notice]).to eq("Photo de profil mise à jour.")
    end

    it "answers with an error when no photo is sent" do
      patch avatar_user_path(user)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(user.reload.avatar).not_to be_attached
    end
  end
end
