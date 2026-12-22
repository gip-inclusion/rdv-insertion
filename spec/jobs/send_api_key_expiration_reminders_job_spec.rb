describe SendApiKeyExpirationRemindersJob do
  subject { described_class.new.perform }

  let!(:key_expiring_in_30_days) { create(:api_key, expires_at: 30.days.from_now) }
  let!(:key_expiring_in_7_days) { create(:api_key, expires_at: 7.days.from_now) }

  before do
    create(:api_key, expires_at: 29.days.from_now)
    create(:api_key, expires_at: 8.days.from_now)
    create(:api_key, :revoked, expires_at: 7.days.from_now)
  end

  it "reminds the agents whose active key expires in 30 or 7 days" do
    expect { subject }.to(
      have_enqueued_mail(ApiKeyMailer, :expiration_reminder).twice
        .and(have_enqueued_mail(ApiKeyMailer, :expiration_reminder).with(key_expiring_in_30_days))
        .and(have_enqueued_mail(ApiKeyMailer, :expiration_reminder).with(key_expiring_in_7_days))
    )
  end
end
