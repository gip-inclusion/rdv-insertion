RSpec.describe ApiKeyMailer do
  let!(:api_key) { create(:api_key, name: "Cron invitations") }

  describe "#creation_notice" do
    subject { described_class.creation_notice(api_key) }

    it "tells the agent which key was created, without the key itself" do
      expect(subject.to).to eq([api_key.agent.email])
      expect(subject.subject).to eq("[rdv-insertion] Une clé d'API a été créée sur votre compte")
      body_string = unescape_html(subject.body.encoded)
      expect(body_string).to include("Cron invitations", api_keys_url)
      expect(body_string).not_to include(api_key.raw_token)
    end
  end
end
