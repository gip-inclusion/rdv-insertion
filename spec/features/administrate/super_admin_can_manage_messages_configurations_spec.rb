describe "Super admin can manage messages configurations" do
  let!(:super_admin) { create(:agent, :super_admin_verified) }
  let!(:department) { create(:department, number: "26") }
  let!(:organisation) { create(:organisation, department: department) }
  let!(:messages_configuration) { organisation.messages_configuration }

  before do
    setup_agent_session(super_admin)
  end

  it "can edit the sms sender name from the organisation show page" do
    visit super_admins_organisation_path(organisation)

    expect(page).to have_content("Dept26")

    click_link "Modifier l'émetteur SMS"

    expect(page).to have_content(
      "En cas de changement de l'émetteur SMS, il faut également le modifier dans Brevo " \
      "dans la liste des expéditeurs approuvés ici : https://app.brevo.com/sms-compliance/listing"
    )

    fill_in "messages_configuration_sms_sender_name", with: "myOrg"
    click_button "Enregistrer"

    expect(page).to have_current_path(super_admins_messages_configuration_path(messages_configuration))
    expect(page).to have_content("myOrg")
    expect(messages_configuration.reload.sms_sender_name).to eq("myOrg")
  end

  it "rejects an invalid sms sender name" do
    visit edit_super_admins_messages_configuration_path(messages_configuration)

    fill_in "messages_configuration_sms_sender_name", with: "my org"
    click_button "Enregistrer"

    expect(page).to have_content("ne doit contenir que des lettres et des chiffres")
    expect(messages_configuration.reload.sms_sender_name).to be_nil
  end
end
