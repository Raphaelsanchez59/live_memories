require 'rails_helper'

RSpec.describe "Pages", type: :request do
  include Devise::Test::IntegrationHelpers

  describe "GET / (home)" do
    context "when the visitor is not signed in" do
      it "shows the welcome text and the search bar, without the navbar" do
        get root_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Vibrons ensemble.", 'role="search"')
        expect(response.body).not_to include("navbar-lm")
      end
    end

    context "when the user is signed in" do
      before { sign_in create(:user) }

      it "shows the navbar, without the welcome text" do
        get root_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("navbar-lm")
        expect(response.body).not_to include("Vibrons ensemble.")
      end
    end
  end
end
