class Agent < ApplicationRecord
  SHARED_ATTRIBUTES_WITH_RDV_SOLIDARITES = [:email, :first_name, :last_name].freeze

  has_paper_trail

  include Agent::RdvSolidaritesClient
  include Agent::SessionSigning
  include Agent::SessionKey
  include Agent::CookiesConsentable
  include Agent::SuperAdminAuthentication

  has_one :rdv_solidarites_oauth_token, dependent: :destroy

  has_many :agent_roles, dependent: :destroy
  has_many :referent_assignations, dependent: :destroy
  has_many :agents_rdvs, dependent: :destroy
  has_many :orientations, dependent: :nullify
  has_many :csv_exports, dependent: :destroy
  has_many :parcours_documents, dependent: :nullify
  has_many :dpa_agreements, dependent: :nullify
  has_many :invitations, foreign_key: :created_by_agent_id, inverse_of: :created_by_agent,
                         dependent: :nullify
  has_many :file_configurations, foreign_key: :created_by_agent_id, inverse_of: :created_by_agent,
                                 dependent: :nullify
  has_many :api_calls, dependent: :nullify
  has_many :api_keys, dependent: :destroy
  has_many :creneau_opening_requests, foreign_key: :recipient_agent_id, inverse_of: :recipient_agent,
                                      dependent: :destroy
  has_many :user_list_uploads, dependent: :destroy
  has_many :organisations, through: :agent_roles
  has_many :departments, -> { distinct }, through: :organisations
  has_many :category_configurations, through: :organisations
  has_many :motif_categories, -> { distinct }, through: :organisations
  has_many :rdvs, through: :agents_rdvs
  has_many :users, through: :referent_assignations

  validates :email, presence: true, uniqueness: true
  validates :rdv_solidarites_agent_id, uniqueness: true, allow_nil: true

  validate :cannot_save_as_super_admin

  scope :not_betagouv, lambda {
    where.not("agents.email LIKE ? OR agents.email LIKE ?", "%beta.gouv.fr", "%inclusion.gouv.fr")
  }
  scope :super_admins, -> { where(super_admin: true) }
  scope :with_last_name, -> { where.not(last_name: nil) }
  scope :with_rdv_solidarites_oauth_token, -> { joins(:rdv_solidarites_oauth_token) }

  before_create :generate_crisp_token

  def delete_organisation(organisation)
    organisations.delete(organisation)
    save!
  end

  def admin_organisations_ids
    agent_roles.select(&:admin?).map(&:organisation_id)
  end

  def admin_organisations
    Organisation.where(id: admin_organisations_ids)
  end

  def export_organisations_ids
    agent_roles.select(&:authorized_to_export_csv?).map(&:organisation_id)
  end

  def to_s
    "#{first_name} #{last_name&.upcase}".strip
  end

  def short_name
    return if last_name.blank?

    if first_name.present?
      "#{first_name.first.upcase}. #{last_name.upcase}"
    else
      last_name.upcase
    end
  end

  def store_rdv_solidarites_oauth_token!(api_token:, refresh_token:)
    (rdv_solidarites_oauth_token || build_rdv_solidarites_oauth_token)
      .update!(api_token:, refresh_token:)
  end

  def with_rdv_solidarites_session(&)
    # This ensure Current.rdv_solidarites_client would call the agent rdv_solidarites_client
    Current.agent = self
    yield
  ensure
    Current.agent = nil
  end

  def name_for_paper_trail
    "#{first_name} #{last_name&.upcase} (#{email}) - ID RDV-S: #{rdv_solidarites_agent_id}"
  end

  private

  def generate_crisp_token
    self.crisp_token ||= SecureRandom.uuid
  end

  # This is to make sure an agent can't be set as super_admin through an agent creation or update in the app.
  # To set an agent as superadmin a developer should use agent#update_column.
  def cannot_save_as_super_admin
    return unless super_admin_changed? && super_admin == true

    errors.add(:super_admin, "ne peut pas être mis à jour")
  end
end
