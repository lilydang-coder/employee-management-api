require 'rails_helper'

RSpec.describe Project, type: :model do

  let(:project) do
    Project.new(
      name: "Employee Management System",
      start_date: "2026-12-01",
      end_date: "2026-12-31"
    )
  end

  let(:create_user) do
    department = Department.create!(name: "IT")
    user = User.new(
      full_name: "James Wilson",
      email: "james.wilson@example.com",
      department: department,
      hire_date: "2026-12-08",
      employee_code: "EMP202690001",
      password: "DemoPass123!"
    )
    user.skip_confirmation!
    user.save!
    user
  end

  let(:project_user) do
    project.save!
    ProjectUser.create!(project: project, user: create_user)
  end

  # 1. Associations
  describe "associations" do
    it "returns project_users belonging to the project" do
      membership = project_user
      expect(project.project_users).to contain_exactly(membership)
    end

    it "returns users through project_users" do
      project_user
      expect(project.users).to contain_exactly(create_user)
    end
  end

  # 2. Enums
  describe "enums" do
    it "defines the correct status mappings" do
      expect(Project.statuses).to eq(
        "planned" => 0,
        "in_progress" => 1,
        "completed" => 2,
        "cancelled" => 3
      )
    end

    it "defaults to planned when status is not provided" do 
      expect(project.status).to eq("planned")
    end
  end

  # 3. Validations
  describe "validations" do
    it "is valid with valid attributes" do 
      expect(project).to be_valid
    end

    describe "name" do
      it "is invalid when name is nil" do 
        project.name = nil
        expect(project).not_to be_valid
        expect(project.errors[:name]).to be_present
      end

      it "is invalid when name is empty" do 
        project.name = ""
        expect(project).not_to be_valid
        expect(project.errors[:name]).to be_present
      end

      it "is invalid when name contains only whitespace" do
        project.name = " "
        expect(project).not_to be_valid
        expect(project.errors[:name]).to be_present
      end

      it "is valid when name has 255 characters" do 
        project.name = "T" * 255
        expect(project).to be_valid
      end

      it "is invalid when name exceeds 255 characters" do 
        project.name = "T" * 256
        expect(project).not_to be_valid
        expect(project.errors[:name]).to be_present
      end
    end

    describe "description" do
      it "is valid when description is nil" do 
        project.description = nil
        expect(project).to be_valid
      end
    end

    describe "start_date" do
      it "is invalid when start_date is nil" do
        project.start_date = nil
        expect(project).not_to be_valid
        expect(project.errors[:start_date]).to be_present
      end
    end

    describe "status" do
      it "is invalid when status is nil" do 
        project.status = nil
        expect(project).not_to be_valid
        expect(project.errors[:status]).to be_present
      end
    end

    describe "end_date" do
      it "is valid when end_date is nil" do
        project.end_date = nil
        expect(project).to be_valid
      end

      it "is valid when end_date equals start_date" do 
        project.end_date = project.start_date
        expect(project).to be_valid
      end

      it "is valid when end_date is after start_date" do 
        project.end_date = project.start_date + 10.days
        expect(project).to be_valid
      end

      it "is invalid when end_date is before start_date" do 
        project.end_date = project.start_date - 10.days
        expect(project).not_to be_valid
        expect(project.errors[:end_date]).to be_present
      end

      it "skips end_date comparison when start_date is nil" do
        project.start_date = nil

        expect(project).not_to be_valid
        expect(project.errors[:start_date]).to be_present
        expect(project.errors[:end_date]).to be_empty
      end
    end
  end

  # 4. Callbacks
  describe "callbacks" do
    describe "normalize_name" do
      it "removes leading and trailing whitespace from name" do
        project.name = "       NEW PROJECT       "
        project.valid?
        expect(project.name).to eq("NEW PROJECT")
      end

      it "keeps name unchanged when it has no surrounding whitespace" do
        project.name = "NEW PROJECT"
        project.valid?
        expect(project.name).to eq("NEW PROJECT")
      end

      it "handles a nil name without raising an exception" do 
        project.name = nil
        expect {project.valid?}.not_to raise_error
        expect(project.name).to be_nil
      end
    end
  end

  # 5. Delete restriction
  describe "dependent: :restrict_with_exception" do
    it "raises an error when deleting a project with project_users" do
      project_user

      expect { project.destroy! }.to raise_error(ActiveRecord::DeleteRestrictionError)
      expect(Project.exists?(project.id)).to be(true)
    end

    it "allows deleting a project without project_users" do
      project.save!
      expect { project.destroy! }.to change(Project, :count).by(-1)
    end
  end
end
