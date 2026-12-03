module ApiKeys
  class RevocationsController < ApplicationController
    def create
      api_key = current_agent.api_keys.find(params[:api_key_id])
      api_key.revoke!
      turbo_stream_remove(dom_id(api_key))
    end
  end
end
