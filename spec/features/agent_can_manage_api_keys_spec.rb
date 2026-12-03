describe "Agents can manage their api keys", :js do
  let!(:organisation) { create(:organisation) }
  let!(:agent) { create(:agent, admin_role_in_organisations: [organisation]) }

  before { setup_agent_session(agent) }

  it "creates a key shown once and notifies the agent by email" do
    visit api_keys_path
    fill_in "Nom de la clé", with: "Cron invitations"

    expect do
      click_button "Créer une clé"
      expect(page).to have_field("Votre nouvelle clé d'API", with: /\Ardvi_/)
    end.to have_enqueued_mail(ApiKeyMailer, :creation_notice)

    api_key = agent.api_keys.sole
    expect(ApiKey.digest(find_field("Votre nouvelle clé d'API").value)).to eq(api_key.token_digest)
    within("#api_keys") { expect(page).to have_content("Cron invitations") }

    visit api_keys_path
    expect(page).to have_content("Cron invitations")
    expect(page).to have_no_field("Votre nouvelle clé d'API")
  end

  it "revokes a key" do
    api_key = create(:api_key, agent:, name: "Ancienne clé")
    visit api_keys_path

    click_link "Révoquer"
    within(".modal.show") { click_button "Révoquer la clé" }

    expect(page).to have_no_content("Ancienne clé")
    expect(ApiKey.active).not_to include(api_key)
  end

  context "when the agent is not admin of any organisation" do
    let!(:agent) { create(:agent, basic_role_in_organisations: [organisation]) }

    it "cannot create a key" do
      visit api_keys_path

      expect(page).to have_content("réservée aux agents administrateurs")
      expect(page).to have_no_button("Créer une clé")
    end
  end

  context "when a super admin impersonates the agent" do
    let!(:super_admin) { create(:agent, :super_admin_verified, organisations: [organisation]) }

    before { setup_agent_session(super_admin) }

    it "cannot create a key" do
      visit super_admins_agent_path(agent)
      click_button "Se logger en tant que"
      expect(page).to have_content("Vous êtes connecté.e en tant que")

      visit api_keys_path

      expect(page).to have_content("ne peut pas être créée par un super admin")
      expect(page).to have_no_button("Créer une clé")
    end
  end
end
