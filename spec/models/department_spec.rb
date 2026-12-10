require 'rails_helper'

RSpec.describe Department, type: :model do
  describe "validations" do
    it "is valid with a valid name" do
      department = Department.new(name: "IT")
      expect(department).to be_valid
    end

    it "is invalid when name is nil" do
      department = Department.new(name: nil)
      expect(department).not_to be_valid
    end

    it "is invalid when name is empty" do
      department = Department.new(name: "")
      expect(department).not_to be_valid
    end

    it "is invalid when name contains only whitespace" do
      department = Department.new(name: " ")
      expect(department).not_to be_valid
    end

    it "is invalid with a duplicate name" do
      Department.create!(name: "IT")
      department = Department.new(name: "IT")
      expect(department).not_to be_valid
    end
    
    it "is valid when name has 100 characters" do
      department = Department.new(name: "a" * 100)
      expect(department).to be_valid
    end

    it "is invalid when exceeds has 100 characters" do
      department = Department.new(name: "a" * 101)
      expect(department).not_to be_valid
    end

    it "is valid when description has 500 characters" do
      department = Department.new(name: "HR", description: "t" * 500)
      expect(department).to be_valid
    end

    it "is invalid when description exceeds 500 characters" do
      department = Department.new(name: "HR", description: "t" * 501)
      expect(department).not_to be_valid
    end
  end

  describe "callback" do
    it "removes leading and trailing whitespace from name" do
      department = Department.new(name: "         IT          ")
      department.valid?
      expect(department.name).to eq("IT")
    end
    it "keeps name unchanged when it has no surrounding whitespace" do
      name = "IT"
      department = Department.new(name: name)
      department.valid?
      expect(department.name).to eq(name)
    end

    it "handles a nil name without raising an exception" do
      department = Department.new(name: nil)
      expect{department.valid?}.not_to raise_error
      expect(department.name).to be nil

    end
  end

  describe ".active" do
    it "return only active deparments" do
      department1 = Department.create!(name: "IT", active: true)
      department2 = Department.create!(name: "HR", active: false)
      department3 = Department.create!(name: "Finance", active: true)

      expect(Department.active).to contain_exactly(department1,department3)
    end
  end

  describe ".inactive" do
    it "return only inactive deparments" do
      department1 = Department.create!(name: "IT", active: true)
      department2 = Department.create!(name: "HR", active: false)
      department3 = Department.create!(name: "Finance", active: true)

      expect(Department.inactive).to contain_exactly(department2)
    end
  end

  describe "associations" do
    it "returns users belonging to the department" do
      department1 = Department.create!(name: "IT")
      department2 = Department.create!(name: "HR")

      user1 = User.new(
        full_name: "James Wilson",
        email: "james.wilson@example.com",
        department_id: department1.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!"
      )

      user2 = User.new(
        full_name: "Emily Carter",
        email: "emily.carter@example.com",
        department_id: department1.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690002",
        password: "DemoPass456!"
      )

      user3 = User.new(
        full_name: "Sophie Brown",
        email: "sophie.brown@example.com",
        department_id: department2.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690003",
        password: "DemoPass789!"
      )

      user1.skip_confirmation!
      user1.save! 

      user2.skip_confirmation!
      user2.save! 
      
      user3.skip_confirmation!
      user3.save! 

      expect(department1.users).to contain_exactly(user1, user2)
    end
  end
  describe "dependent: :restrict_with_exception" do
    it "raises an error when deleting a department with users" do
      department1 = Department.create!(name: "IT")
      user1 = User.new(
        full_name: "James Wilson",
        email: "james.wilson@example.com",
        department_id: department1.id,
        hire_date: "2026-12-08",
        employee_code: "EMP202690001",
        password: "DemoPass123!"
      )
      user1.skip_confirmation!
      user1.save! 

      expect{department1.destroy!}.to raise_error(ActiveRecord::DeleteRestrictionError)
      expect(Department.exists?(department1.id)).to be(true)
    end

    it "allows deleting a department without users" do
      department1 = Department.create!(name: "IT")
      expect{department1.destroy!}.to change(Department, :count).by(-1)
    end
  end

end
