require 'rails_helper'

RSpec.describe ProjectUser, type: :model do
  let(:create_department) do
    Department.create!(name: "IT")
  end

  let(:create_user) do
    user = User.new(
      full_name: "James Wilson",
      email: "james.wilson@example.com",
      department: create_department,
      hire_date: "2026-12-08",
      employee_code: "EMP202690001",
      password: "DemoPass123!"
    )
    user.skip_confirmation!
    user.save!
    user
  end

  let(:create_project) do
    Project.create!(
      name: "Employee Management System",
      start_date: "2026-12-01",
      end_date: "2026-12-31"
    )
  end

  let(:project_user) do
    ProjectUser.new(project: create_project, user: create_user)
  end

  # 1. Associations
  describe "associations" do
    it "belongs to a project" do
      expect(project_user.project).to eq(create_project)
    end

    it "belongs to a user" do
      expect(project_user.user).to eq(create_user)
    end
  end

  # 2. Validations
  describe "validations" do
    it "is valid with a project and a user" do
      expect(project_user).to be_valid
    end

    it "is invalid when project is missing" do
      project_user.project = nil

      expect(project_user).not_to be_valid
      expect(project_user.errors[:project]).to be_present
    end

    it "is invalid when user is missing" do
      project_user.user = nil

      expect(project_user).not_to be_valid
      expect(project_user.errors[:user]).to be_present
    end
  end
end
