class ApiKeyPolicy < ApplicationPolicy
  def create?
    pundit_user.admin_organisations_ids.any?
  end
end
