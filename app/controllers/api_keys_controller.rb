class ApiKeysController < ApplicationController
  def index
    @api_keys = current_agent.api_keys.active.order(created_at: :desc)
    @admin = policy(ApiKey).create?
  end

  def create
    authorize ApiKey
    return agent_not_authorized if agent_impersonated?

    @api_key = current_agent.api_keys.create!(api_key_params)
    ApiKeyMailer.creation_notice(@api_key).deliver_later
  rescue ActiveRecord::RecordInvalid => e
    turbo_stream_display_error_modal(e.record.errors.full_messages)
  end

  private

  def api_key_params
    params.expect(api_key: [:name])
  end
end
