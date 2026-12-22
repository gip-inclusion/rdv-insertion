describe "Api::V1 api key authentication", type: :request do
  subject { get "/api/v1/departments/#{department.number}", headers: headers }

  let!(:department) { create(:department) }
  let!(:organisation) { create(:organisation, department:) }
  let!(:agent) { create(:agent, :with_rdv_solidarites_oauth_token, organisations: [organisation]) }
  let!(:api_key) { create(:api_key, agent:) }
  let(:headers) { { "Authorization" => "Bearer #{api_key.raw_token}" } }

  it "authenticates the agent owning the key and logs the call with the key used" do
    expect { subject }.to change(ApiCall, :count).by(1)

    expect(response).to have_http_status(:ok)
    expect(ApiCall.last).to have_attributes(agent_id: agent.id, api_key_id: api_key.id)
  end

  shared_examples "a rejected api key" do
    it "returns unauthorized and points to the documentation" do
      subject

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body["errors"].join).to include("Clé d'API invalide", "/api-docs")
    end
  end

  context "when the key is unknown" do
    let(:headers) { { "Authorization" => "Bearer rdvi_unknown" } }

    it_behaves_like "a rejected api key"
  end

  context "when the key is expired" do
    let!(:api_key) { create(:api_key, :expired, agent:) }

    it_behaves_like "a rejected api key"
  end

  context "when the key is revoked" do
    let!(:api_key) { create(:api_key, :revoked, agent:) }

    it_behaves_like "a rejected api key"
  end

  context "when an invalid key is sent along valid rdv-solidarités session headers" do
    let(:headers) do
      { "Authorization" => "Bearer rdvi_unknown", "uid" => agent.email, "client" => "someclient",
        "access-token" => "sometoken" }
    end

    it_behaves_like "a rejected api key"
  end

  context "with the deprecated rdv-solidarités session headers" do
    let(:headers) { { "uid" => agent.email, "client" => "someclient", "access-token" => "sometoken" } }

    before do
      stub_request(:get, "#{ENV['RDV_SOLIDARITES_URL']}/api/v1/auth/validate_token")
        .to_return(body: { "data" => { "uid" => agent.email } }.to_json)
    end

    it "still authenticates the agent and logs the call without key" do
      expect { subject }.to change(ApiCall, :count).by(1)

      expect(response).to have_http_status(:ok)
      expect(ApiCall.last).to have_attributes(agent_id: agent.id, api_key_id: nil)
    end
  end
end
