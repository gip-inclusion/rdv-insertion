FactoryBot.define do
  factory :api_key do
    agent
    sequence(:name) { |n| "Clé #{n}" }

    trait :expired do
      expires_at { 1.day.ago }
    end

    trait :revoked do
      revoked_at { 1.day.ago }
    end
  end
end
