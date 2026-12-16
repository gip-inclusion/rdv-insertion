describe ApiKey do
  describe "creation" do
    subject { create(:api_key) }

    it "exposes a prefixed raw token and stores only its digest" do
      expect(subject.raw_token).to start_with("rdvi_")
      expect(subject.token_digest).to eq(Digest::SHA256.hexdigest(subject.raw_token))
    end

    it "expires one year later" do
      freeze_time do
        expect(subject.expires_at).to eq(1.year.from_now)
      end
    end
  end
end
