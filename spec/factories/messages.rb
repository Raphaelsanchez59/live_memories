FactoryBot.define do
  factory :message do
    content { "MyText" }
    user { nil }
    event { nil }
  end
end
