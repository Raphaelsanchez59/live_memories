require "rails_helper"

# Events, artists and concert halls only have a detail page (created through EventImporter, not by hand):
# the other scaffold addresses (/events, /artists/new...) do not exist
RSpec.describe "Detail pages routing", type: :routing do
  it "routes the detail pages" do
    expect(get: "/events/1").to route_to("events#show", id: "1")
    expect(get: "/artists/1").to route_to("artists#show", id: "1")
    expect(get: "/concert_halls/1").to route_to("concert_halls#show", id: "1")
  end

  it "has no index, new or edit page for events, artists and concert halls" do
    %w[events artists concert_halls].each do |resources|
      expect(get: "/#{resources}").not_to be_routable
      expect(get: "/#{resources}/1/edit").not_to be_routable
      expect(delete: "/#{resources}/1").not_to be_routable
    end
  end

  it "has no detail or new page for comments" do
    expect(get: "/events/1/medias/2/reviews/3").not_to be_routable
    expect(get: "/events/1/medias/2/reviews/new").not_to be_routable
  end
end
