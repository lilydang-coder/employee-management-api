module Departments
  class Update
    include Interactor

    def call
      department = context.department

      department.assign_attributes(context.attributes)

      if department.will_save_change_to_active?(from: true, to: false) && department.users.active.exists?
        context.fail!(
          message: "Cannot deactivate a department with active users"
        )
      end

      department.save!
      context.department = department
    end
  end
end