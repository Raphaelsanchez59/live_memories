FactoryBot.define do
  factory :direct_message do
    conversation { nil }
    user { nil }
    content { "MyText" }
  end
end
