class ApiKey < ApplicationRecord
  TOKEN_PREFIX = "rdvi_".freeze
  VALIDITY_PERIOD = 1.year

  belongs_to :agent
  has_many :api_calls, dependent: :nullify

  # The raw token is only readable on the instance that created the key: we store nothing but its digest
  attr_reader :raw_token

  validates :name, presence: true

  before_create :generate_token, :set_expiration

  scope :active, -> { where(revoked_at: nil, expires_at: Time.current..) }

  def self.authenticate(raw_token)
    active.find_by(token_digest: digest(raw_token)) if raw_token.present?
  end

  def self.digest(raw_token)
    Digest::SHA256.hexdigest(raw_token)
  end

  def revoke!
    update!(revoked_at: Time.current)
  end

  def last_used_at
    api_calls.maximum(:created_at)
  end

  private

  def generate_token
    @raw_token = TOKEN_PREFIX + SecureRandom.base58(44)
    self.token_digest = self.class.digest(@raw_token)
  end

  def set_expiration
    self.expires_at ||= VALIDITY_PERIOD.from_now
  end
end
