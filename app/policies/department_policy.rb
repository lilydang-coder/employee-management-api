class DepartmentPolicy < ApplicationPolicy
  
  def index?
    user.admin? || user.hr?
  end

  def create?
    user.admin? || user.hr?
  end

  def update?
    user.admin? || user.hr?
  end

  def show?
    user.admin? || user.hr?
  end

  def destroy?
    user.admin?
  end

  class Scope < ApplicationPolicy::Scope

  end
end
