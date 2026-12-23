class SendApiKeyExpirationRemindersJob < ApplicationJob
  queue_as :whenever

  REMINDER_DELAYS = [30.days, 7.days].freeze

  def perform
    REMINDER_DELAYS.each do |delay|
      ApiKey.active.where(expires_at: delay.from_now.all_day).find_each do |api_key|
        ApiKeyMailer.expiration_reminder(api_key).deliver_later
      end
    end
  end
end
