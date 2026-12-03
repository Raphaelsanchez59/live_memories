require 'rails_helper'

RSpec.describe NameKeyable do
  describe ".key_for" do
    it "ignores case, accents, punctuation and a leading article" do
      expect(described_class.key_for("L'Écho")).to eq("echo")
      expect(described_class.key_for("le  Zénith")).to eq("zenith")
      expect(described_class.key_for("The Cure")).to eq("cure")
      expect(described_class.key_for("CÉLESTE RAY")).to eq("celeste ray")
    end

    it "keeps an article that is the whole name" do
      expect(described_class.key_for("Les")).to eq("les")
    end

    it "keeps names without latin letters" do
      expect(described_class.key_for("東京事変")).to eq("東京事変")
    end
  end
end
