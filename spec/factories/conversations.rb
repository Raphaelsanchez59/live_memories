FactoryBot.define do
  factory :conversation do
    sender { nil }
    recipient { nil }
    status { "MyString" }
    sender_read_at { "2026-12-07 10:42:00" }
    recipient_read_at { "2026-12-07 10:42:00" }
  end
end
