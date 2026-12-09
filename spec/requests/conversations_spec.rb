require "rails_helper"

RSpec.describe "Conversations", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:creator) { create(:user) }
  let(:member) { create(:user) }
  let(:other_member) { create(:user) }
  let(:group) { Conversation.start_group!(creator, [member, other_member], title: "Les potes") }

  describe "going back to a group that is gone (browser back button)" do
    it "sends a member who left the group back to Messages" do
      sign_in member
      delete leave_conversation_path(group)

      get details_conversation_path(group)

      expect(response).to redirect_to(conversations_path)
      expect(flash[:alert]).to be_present
    end

    it "sends the admin back to Messages after deleting the group" do
      sign_in creator
      delete conversation_path(group)

      get conversation_path(group)

      expect(response).to redirect_to(conversations_path)
      expect(flash[:alert]).to be_present
    end

    it "sends someone who declined the invitation back to Messages" do
      outsider = create(:user) # not a friend of the creator: invited, so the request is pending
      invited_group = Conversation.start_group!(creator, [member, outsider])
      sign_in outsider
      delete decline_conversation_path(invited_group)

      get media_conversation_path(invited_group)

      expect(response).to redirect_to(conversations_path)
    end
  end

  it "still opens a group for its members" do
    sign_in creator

    get conversation_path(group)

    expect(response).to have_http_status(:ok)
  end
end
