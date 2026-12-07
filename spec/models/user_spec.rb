require "rails_helper"

RSpec.describe User, type: :model do
  it "has a valid factory" do
    expect(build(:user)).to be_valid
  end

  describe "#theme" do
    it "uses the classic theme by default" do
      expect(build(:user).theme).to eq("classic")
    end

    it "rejects an unknown theme" do
      user = build(:user, theme: "rainbow")

      expect(user).not_to be_valid
      expect(user.errors[:theme]).to be_present
    end
  end
end
