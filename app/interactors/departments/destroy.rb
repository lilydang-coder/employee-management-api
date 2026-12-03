module Departments
  class Destroy
    include Interactor

    def call
      department = context.department

      if department.users.active.exists?
        context.fail!(
          message: "Cannot delete a department with active users"
        )
      elsif department.users.exists?
        department.update!(active: false)
      else
        department.destroy!
      end
    end
  end
end