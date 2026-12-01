FactoryBot.define do
  factory :article do
    title { "MyString" }
    content { "MyText" }
    published_at { "2026-12-01 11:33:41" }
    slug { "MyString" }
    meta_description { "MyString" }
    user { nil }
  end
end
