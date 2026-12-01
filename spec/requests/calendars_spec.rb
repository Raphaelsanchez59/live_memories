require 'rails_helper'

RSpec.describe "Calendars", type: :request do
  describe "GET /new" do
    it "returns http success" do
      get "/calendars/new"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /create" do
    it "returns http success" do
      get "/calendars/create"
      expect(response).to have_http_status(:success)
    end
  end

  describe "GET /destroy" do
    it "returns http success" do
      get "/calendars/destroy"
      expect(response).to have_http_status(:success)
    end
  end

end
