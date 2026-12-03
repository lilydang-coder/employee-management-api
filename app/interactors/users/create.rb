require "securerandom"

module Users
  class Create
    include Interactor

    def call
      attributes = context.attributes

      department = Department.find_by(id: attributes[:department_id], active: true)
      context.fail!(message: "Department must exist and be active") unless department

      gender = attributes[:gender]
      if !gender.nil? && !User.genders.key?(gender)
        context.fail!(message: "Gender must be male or female")
      end
      
      user = User.new(attributes)
      if user.hire_date.blank?
        context.fail!(message: "Hire date must be valid")
      end

      user.department = department
      user.role = :user
      user.password = SecureRandom.hex(24)
      user.employee_code = generate_employee_code(user.hire_date)
      unless user.save
        context.fail!(message: user.errors.to_hash)
      end

      context.user = user
    end

    private 

    def generate_employee_code(hire_date)
      year = hire_date.year
      prefix = "EMP#{year}"

      last_code = User.where("employee_code LIKE ?", "#{prefix}%")
                  .maximum(:employee_code)

      next_number = last_code.to_s.delete_prefix(prefix).to_i + 1

      format("EMP%d%05d", year, next_number)
    end
  end
end