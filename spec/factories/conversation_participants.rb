FactoryBot.define do
  factory :conversation_participant do
    conversation { nil }
    user { nil }
    status { "MyString" }
    last_read_at { "2026-12-07 10:52:40" }
  end
end
