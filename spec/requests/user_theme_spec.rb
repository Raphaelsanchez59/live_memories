require "rails_helper"

RSpec.describe "User theme", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user) { create(:user, nickname: "Guillaume") }

  before { sign_in user }

  describe "PATCH /users/:id/theme" do
    it "saves the chosen theme and goes back to the profile" do
      patch theme_user_path(user), params: { user: { theme: "backstage" } }

      expect(user.reload.theme).to eq("backstage")
      expect(response).to redirect_to(user_path(user))
    end

    it "keeps the current theme when the theme is unknown" do
      patch theme_user_path(user), params: { user: { theme: "rainbow" } }

      expect(user.reload.theme).to eq("classic")
      expect(flash[:alert]).to be_present
    end

    it "does not change the theme of another user" do
      other_user = create(:user)

      patch theme_user_path(other_user), params: { user: { theme: "backstage" } }

      expect(other_user.reload.theme).to eq("classic")
      expect(response).to redirect_to(root_path)
    end
  end

  describe "layout" do
    it "puts the user's theme on the body" do
      user.update!(theme: "violet_night")

      get root_path

      expect(response.body).to include('data-lm-theme="violet_night"')
    end
  end

  describe "GET /users/:id" do
    it "shows the theme picker on my own profile, with my theme pressed" do
      user.update!(theme: "backstage")

      get user_path(user)

      expect(response.body).to include("theme-picker", "Nuit violette")
      pressed_preview = /aria-pressed="true"[^>]*>\s*<span class="theme-picker__preview" data-lm-theme="backstage"/
      expect(response.body).to match(pressed_preview)
    end

    it "does not show the theme picker on another member's profile" do
      get user_path(create(:user, nickname: "Nathan"))

      expect(response.body).not_to include("theme-picker")
    end
  end
end
