module Api
  module V1
    class ApplicationController < ActionController::Base
      skip_before_action :verify_authenticity_token
      respond_to :json

      include RateLimitingConcern
      include MaliciousAgentBlockingConcern

      before_action :authenticate_with_api_key!, if: :api_key_authentication?
      # Deprecated authentication through a rdv-solidarités session, to remove once no api call relies on it
      before_action :validate_api_credentials!, :retrieve_agent!, unless: :api_key_authentication?
      before_action :require_rdv_solidarites_oauth_token!, :mark_agent_as_logged_in!, :set_current_agent
      after_action :log_api_call

      include AuthorizationConcern
      include Api::V1::PaperTrailConcern
      include AgentLoggingConcern

      private

      rescue_from ActiveRecord::RecordNotFound, with: :record_not_found
      rescue_from ActiveRecord::RecordInvalid, with: :record_invalid

      def api_key_authentication?
        request.authorization.present?
      end

      def authenticate_with_api_key!
        return if api_key

        render(
          json: { success: false,
                  errors: ["Clé d'API invalide, révoquée ou expirée. La création d'une clé est décrite dans " \
                           "la documentation : #{request.base_url}/api-docs"] },
          status: :unauthorized
        )
      end

      def api_key
        @api_key ||= authenticate_with_http_token { |raw_token| ApiKey.authenticate(raw_token) }
      end

      def validate_api_credentials!
        return if api_credentials.valid?

        render(
          json: { errors: ["Les identifiants de session RDV-Solidarités sont invalides"] },
          status: :unauthorized
        )
      end

      def api_credentials
        @api_credentials ||= ApiCredentials.new(
          uid: request.headers["uid"],
          client: request.headers["client"],
          access_token: request.headers["access-token"]
        )
      end

      def retrieve_agent!
        return if authenticated_agent

        render json: { success: false, errors: ["L'agent ne fait pas partie d'une organisation sur RDV-Insertion"] },
               status: :forbidden
      end

      def require_rdv_solidarites_oauth_token!
        return if authenticated_agent.rdv_solidarites_oauth_token

        render(
          json: { success: false,
                  errors: ["Vous devez vous connecter à RDV-Insertion et autoriser l'application sur " \
                           "RDV-Solidarités avant d'utiliser l'API."] },
          status: :unauthorized
        )
      end

      def mark_agent_as_logged_in!
        return if authenticated_agent.update(last_sign_in_at: Time.zone.now)

        render json: { success: false, errors: authenticated_agent.errors.full_messages },
               status: :unprocessable_content
      end

      def authenticated_agent
        @authenticated_agent ||= api_key&.agent || Agent.find_by(email: api_credentials.email)
      end

      def record_invalid(exception)
        render json: { success: false, errors: exception.record.errors.full_messages }, status: :unprocessable_content
      end

      def record_not_found(exception)
        render json: { not_found: exception.model }, status: :not_found
      end

      def render_errors(error_messages)
        errors = error_messages.map { |error_msg| { error_details: error_msg } }
        render json: { success: false, errors: }, status: :unprocessable_content
      end

      def set_current_agent
        Current.agent ||= current_agent
      end

      def current_agent
        authenticated_agent
      end

      def log_api_call
        ApiCall.create!(
          http_method: request.method,
          path: request.fullpath,
          host: request.host,
          controller_name: controller_name,
          action_name: action_name,
          agent_id: current_agent&.id,
          api_key: api_key
        )
      rescue StandardError => e
        Sentry.capture_exception(
          e,
          extra: {
            http_method: request.method,
            path: request.fullpath,
            agent_id: current_agent&.id
          }
        )
      end
    end
  end
end
