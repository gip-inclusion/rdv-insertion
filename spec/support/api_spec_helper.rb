module ApiSpecHelper
  # rubocop:disable Metrics/AbcSize
  def with_examples
    after do |example|
      next if example.metadata[:skip_examples]

      example.metadata[:response][:content] = {
        "application/json" => {
          examples: {
            example.metadata[:example_group][:description] => {
              value: JSON.parse(response.body, symbolize_names: true)
            }
          }
        }
      }

      if request.body&.string.present?
        example.metadata[:operation][:request_examples] ||= []
        request_example = {
          value: JSON.parse(request.body.string, symbolize_names: true),
          name: example.metadata[:response][:description].parameterize.underscore,
          summary: example.metadata[:response][:description]
        }
        example.metadata[:operation][:request_examples] << request_example
      end
    end
  end

  def with_authentication
    security [{ api_key: [] }]

    let!(:api_key) { create(:api_key, agent: agent) }
    let!(:auth_headers) { { "Authorization" => "Bearer #{api_key.raw_token}" } }
    let!(:Authorization) { auth_headers["Authorization"] }

    before { create(:rdv_solidarites_oauth_token, agent: agent) }
  end
  # rubocop:enable Metrics/AbcSize
end
