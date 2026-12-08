module Departments
  class Destroy
    include Interactor

    def call
      department = context.department

      if department.users.active.exists?
        context.fail!(
          message: I18n.t("departments.cannot_delete_with_active_users")
        )
      elsif department.users.exists?
        department.update!(active: false)
      else
        department.destroy!
      end
    end
  end
end