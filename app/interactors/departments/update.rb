module Departments
  class Update
    include Interactor

    def call
      department = context.department

      department.assign_attributes(context.attributes)

      if department.will_save_change_to_active?(from: true, to: false) && department.users.active.exists?
        context.fail!(
          message: I18n.t("departments.cannot_deactivate_with_active_users")
        )
      end

      department.save!
      context.department = department
    end
  end
end