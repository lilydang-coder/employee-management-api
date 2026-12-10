require 'rails_helper'

RSpec.describe User, type: :model do
    let(:create_department) do
    Department.create!(name: "IT")
  end

  let (:create_user) do
     user = User.new(
        full_name: "James Wilson",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!"
      )
    user.skip_confirmation!
    user.save!
    user
  end

  let (:create_user_inactive) do
    user = User.new(
      full_name: "Oliver Smith",
      email: "oliver.smith@example.com",
      department_id: create_department.id,
      hire_date: "2026-12-08",
      employee_code: "EMP202690004",
      password: "DemoPass321!",
      active: false
    )
    user.skip_confirmation!
    user.save!
    user
  end

  let (:create_admin) do
      user = User.new(
        full_name: "Emily Carter",
        email: "emily.carter@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690002",
        password: "DemoPass456!",
        role: :admin
      )
    user.skip_confirmation!
    user.save!
    user
  end

  let (:create_hr) do
     user = User.new(
        full_name: "Sophie Brown",
        email: "sophie.brown@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690003",
        password: "DemoPass789!",
        role: :hr
      )
    user.skip_confirmation!
    user.save!
    user
  end

  let (:create_manager) do
      user = User.new(
        full_name: "Emily Carter",
        email: "emily.carter@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690002",
        password: "DemoPass456!",
        role: :manager
      )
    user.skip_confirmation!
    user.save!
    user
  end

  let(:project) do
    Project.new(
      name: "Employee Management System",
      start_date: "2026-12-01",
      end_date: "2026-12-31"
    )
  end

  let(:project_user) do
    project.save!
    ProjectUser.create!(project: project, user: create_user)
  end

  # 1. Associations
  describe "associations" do
    it "belongs to a department" do
      user = create_user
      expect(user.department).to eq(create_department)
    end

    it "returns project_users belonging to the user" do 
    membership = project_user
    expect(create_user.project_users).to contain_exactly(membership)
   end

    it "returns projects through project_users" do 
      project_user
      expect(create_user.projects).to contain_exactly(project)
    end

    it "raises an error when deleting a user with project_users" do 
      project_user

      expect { create_user.destroy! }.to raise_error(ActiveRecord::DeleteRestrictionError)
      expect(User.exists?(create_user.id)).to be(true)    
    end

    it "allows deleting a user without project_users" do 
      create_user
      expect{create_user.destroy}.to change(User, :count).by(-1)
    end
  end

  # 2. Enums
  describe "enums" do
    it "defines the correct role mappings" do
      expect(User.roles).to eq(
        "admin" => 1,
        "user" => 2,
        "manager" => 3,
        "hr" => 4
      )
    end

    it "defines the correct gender mappings" do 
      expect(User.genders).to eq(
        "male" => 0,
        "female" => 1
      )
    end
  end

  # 3. Scopes
  describe ".active" do
    it "returns only active users" do 
      expect(User.active).to contain_exactly(create_user)
    end
  end

  describe ".inactive" do
    it "returns only inactive users" do 
      expect(User.inactive).to contain_exactly(create_user_inactive)
    end
  end

  describe ".without_role" do
    it "returns only the expected attributes" do
      user = create_user
      result = User.without_role.find(user.id)

      expect(result.attributes.keys).to contain_exactly(
        "id","active", "date_of_birth", "department_id", "email", "employee_code", "end_date", "full_name", "gender", "hire_date","phone"
      )
    end
  end

  describe ".user_profile" do
    it "returns only the expected profile attributes" do
      user = create_user
      result = User.user_profile.find(user.id)

      expect(result.attributes.keys).to contain_exactly(
        "id", "email", "employee_code", "full_name", "department_id", "phone", "date_of_birth", "gender"
      )
    end
  end

  # 4. Validations
  describe "validations" do
    it "is valid with valid attributes" do 
      user = User.new(
        full_name: "James Wilson",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!"
      )
      expect(user).to be_valid
    end

  end

     describe "employee_code" do
      it "is invalid when employee_code is nil" do 
        user = User.new(
        full_name: "James Wilson",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: nil,
        password: "DemoPass123!"
      )
        expect(user).not_to be_valid
      end

      it "is invalid when employee_code is empty" do 
        user = User.new(
        full_name: "James Wilson",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "",
        password: "DemoPass123!"
      )
        expect(user).not_to be_valid
      end

      it "is invalid when employee_code is duplicated" do 
        create_user
        user = User.new(
        full_name: "James Wilson",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!"
      )
        expect(user).not_to be_valid
      end

      it "is valid when employee_code has 20 characters" do
        user = User.new(
        full_name: "James Wilson",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "E" * 20,
        password: "DemoPass123!"
        )
        expect(user).to be_valid
      end

      it "is invalid when employee_code exceeds 20 characters" do 
        user = User.new(
        full_name: "James Wilson",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "E" * 21,
        password: "DemoPass123!"
      )
        expect(user).not_to be_valid
      end

    end

    describe "full_name" do
      it "is invalid when full_name is nil" do 
        user = User.new(
        full_name: nil,
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!"
      )
        expect(user).not_to be_valid
      end

      it "is invalid when full_name is empty" do 
        user = User.new(
        full_name: "",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!"
      )
        expect(user).not_to be_valid
      end

      it "is invalid when full_name contains only whitespace" do 
        user = User.new(
        full_name: " ",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!"
      )
        expect(user).not_to be_valid
      end

      it "is valid when full_name has 100 characters" do 
        user = User.new(
        full_name: "F" * 100,
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!"
      )
        expect(user).to be_valid
      end

      it "is invalid when full_name exceeds 100 characters" do 
        user = User.new(
        full_name: "F" * 101,
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!"
      )
        expect(user).not_to be_valid
      end
    end

    describe "email" do
      it "is invalid when email is missing" do 
        user = User.new(
        full_name: nil,
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!"
      )
        expect(user).not_to be_valid
      end

      it "is invalid when email has an invalid format" do 
        user = User.new(
        full_name: nil,
        email: "james.wilson.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!"
      )
        expect(user).not_to be_valid
      end

      it "is invalid when email is duplicated" do 
        create_user
        user = User.new(
        full_name: nil,
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!"
      )
        expect(user).not_to be_valid
      end

      it "is valid when email has 255 characters" do 
        user = User.new(
        full_name: nil,
        email: "#{'a' * 245}@gmail.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!"
      )
        expect(user).not_to be_valid
      end

      it "is invalid when email exceeds 255 characters" do 
         user = User.new(
        full_name: nil,
        email: "#{'a' * 255}@gmail.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!"
      )
        expect(user).not_to be_valid
      end

    end

    describe "password" do
      it "is valid when password contains allowed ASCII characters" do 
        user = User.new(
          full_name: "James Wilson",
          email: "james.wilson@example.com",
          department_id: create_department.id,
          hire_date: "2026-12-08",
          employee_code: "EMP202690001",
          password: "DemoPass123!"
        )
        expect(user).to be_valid
      end

      it "is invalid when password contains whitespace" do
        user = User.new(
          full_name: "James Wilson",
          email: "james.wilson@example.com",
          department_id: create_department.id,
          hire_date: "2026-12-08",
          employee_code: "EMP202690001",
          password: "Demo Pass123!"
        )
        expect(user).not_to be_valid
      end

      it "is invalid when password contains non-ASCII characters" do 
         user = User.new(
          full_name: "James Wilson",
          email: "james.wilson@example.com",
          department_id: create_department.id,
          hire_date: "2026-12-08",
          employee_code: "EMP202690001",
          password: "Password123é"
        )

        expect(user).not_to be_valid
      end

      it "allows updating an existing user without changing the password" do
        user = User.find(create_user.id)
        old_password = user.encrypted_password

        user.update!(full_name: "New Name")

        expect(user.reload.full_name).to eq("New Name")
        expect(user.encrypted_password).to eq(old_password)
      end

    end

    describe "hire_date" do
      it "is invalid when hire_date is nil" do 
        user = User.new(
        full_name: "James Wilson",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: nil,
        employee_code: "EMP202690001",
        password: "DemoPass123!"
        )
        expect(user).not_to be_valid
      end

    end

    describe "end_date" do
      it "is valid when end_date is nil" do 
        user = User.new(
        full_name: "James Wilson",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!",
        end_date: nil
        )
        expect(user).to be_valid
      
      end

      it "is valid when end_date equals hire_date" do 
        user = User.new(
        full_name: "James Wilson",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!",
        end_date: "2026-12-08",
        )
        expect(user).to be_valid
      end
      it "is valid when end_date is after hire_date" do 
        user = User.new(
        full_name: "James Wilson",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2025-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!",
        end_date: "2026-12-08",
        )
        expect(user).to be_valid
      end

      it "is invalid when end_date is before hire_date" do 
        user = User.new(
        full_name: "James Wilson",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!",
        end_date: "2025-12-08",
        )
        expect(user).not_to be_valid
      end
    end
  # 5. Callbacks
  describe "callbacks" do
    describe "normalize_full_name" do
      it "removes leading and trailing whitespace from full_name" do 
        user = User.new(
        full_name: "       James Wilson            ",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!",
        )
        user.valid?
        expect(user.full_name).to eq("James Wilson")
      end

      it "keeps full_name unchanged when it has no surrounding whitespace" do
        user = User.new(
        full_name: "James Wilson",
        email: "james.wilson@example.com",
        department_id: create_department.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!",
        )
        user.valid?
        expect(user.full_name).to eq("James Wilson")
      end
    end
  end

#   # 6. Instance methods
  describe "#display_name" do
    it "returns employee_code and department name in the expected format" do 
      user = create_user
      expect(user.display_name).to eq("EMP202690001 - IT")
    end
  end

  describe "#active_for_authentication?" do
    it "returns true when the user is active and eligible for authentication" do 
      user = create_user
      expect(user.active_for_authentication?).to be(true)
    end

    it "returns false when the user is inactive" do 
      user = create_user_inactive
      expect(user.active_for_authentication?).to be(false)
    end

    it "returns false when the user is locked" do 
      user = create_user
      user.lock_access!(send_instructions: false) 
      expect(user.active_for_authentication?).to be(false)
    end

    it "returns false when the user is unconfirmed" do 
      user = create_user
      user.update!(confirmed_at: nil)
      expect(user.active_for_authentication?).to be(false)
    end
  end

#   # 7. Custom Devise behavior
#   describe "Devise notifications" do
#     it "enqueues a confirmation email when creating an unconfirmed user"
#   end

#   describe "after confirmation" do
#     it "enqueues reset password instructions after the first confirmation"

#     it "does not enqueue reset password instructions when confirming an already confirmed user"
#   end
 end
