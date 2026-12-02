class UserPolicy < ApplicationPolicy

    def create?
      user.admin? || user.hr?
    end

    def update_profile?
      user.id == record.id
    end

    def index?
      user.admin? || user.hr?
    end

    def show?
      user.admin? || user.hr?
    end
    
    def update?
      user.admin? || user.hr?
    end

  class Scope < ApplicationPolicy::Scope
      def resolve 
        if user.admin?
          scope.all 
        elsif user.hr?
          scope.without_role
        end
      end
  end
end