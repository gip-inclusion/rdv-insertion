require "administrate/base_dashboard"

class MessagesConfigurationDashboard < Administrate::BaseDashboard
  ATTRIBUTE_TYPES = {
    id: Field::Number,
    organisation: Field::BelongsTo,
    sms_sender_name: Field::String,
    default_sms_sender_name: Field::String
  }.freeze

  SHOW_PAGE_ATTRIBUTES = %i[
    organisation
    sms_sender_name
    default_sms_sender_name
  ].freeze

  FORM_ATTRIBUTES = %i[
    sms_sender_name
  ].freeze

  def display_resource(messages_configuration)
    "Paramètres de messages de #{messages_configuration.organisation.name}"
  end
end
