class ApiKeyMailer < ApplicationMailer
  def creation_notice(api_key)
    @api_key = api_key
    mail(to: api_key.agent.email, subject: "[rdv-insertion] Une clé d'API a été créée sur votre compte")
  end
end
