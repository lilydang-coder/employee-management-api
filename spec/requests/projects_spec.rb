require 'rails_helper'

RSpec.describe "Projects", type: :request do
  let(:create_department) do
    Department.create!(name: "IT")
  end

  let(:create_user) do
    user = User.new(
      full_name: "James Wilson",
      email: "james.wilson@example.com",
      department_id: create_department.id,
      hire_date: "2026-12-01",
      employee_code: "EMP202600001",
      password: "DemoPass123!",
      role: :user
    )
    user.skip_confirmation!
    user.save!
    user
  end

  let(:create_admin) do
    user = User.new(
      full_name: "Emily Carter",
      email: "emily.carter@example.com",
      department_id: create_department.id,
      hire_date: "2026-12-01",
      employee_code: "EMP202600002",
      password: "DemoPass123!",
      role: :admin
    )
    user.skip_confirmation!
    user.save!
    user
  end

  let(:create_manager) do
    user = User.new(
      full_name: "Oliver Smith",
      email: "oliver.smith@example.com",
      department_id: create_department.id,
      hire_date: "2026-12-01",
      employee_code: "EMP202600003",
      password: "DemoPass123!",
      role: :manager
    )
    user.skip_confirmation!
    user.save!
    user
  end

  let(:create_hr) do
    user = User.new(
      full_name: "Sophie Brown",
      email: "sophie.brown@example.com",
      department_id: create_department.id,
      hire_date: "2026-12-01",
      employee_code: "EMP202600004",
      password: "DemoPass123!",
      role: :hr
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

  let(:create_project_user) do
    ProjectUser.create!(project: create_project, user: create_user)
  end

  # 1. Index
  describe "GET /api/projects" do
    it "returns 401 when unauthenticated" do 
      get "/api/projects"
      expect(response).to have_http_status(401)
    end

    it "returns 403 for a regular user" do
      sign_in create_user

      get "/api/projects"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 403 for HR" do
      sign_in create_hr

      get "/api/projects"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 200 with projects for an admin" do 
      sign_in create_admin
      get "/api/projects"
      expect(response).to have_http_status(200)
    end

    it "returns 200 with projects for a manager" do 
      sign_in create_manager
      get "/api/projects"
      expect(response).to have_http_status(200)
    end

    it "filters projects by partial name" do 
      sign_in create_manager
      create_project
      finance = Project.create!(name: "Corporate Finance", start_date: "2026-12-01")
      planning = Project.create!(name: "Finance Planning", start_date: "2026-12-01")
       
      get "/api/projects", params: { name: "Finan" }
      expect(response).to have_http_status(200)
      body = JSON.parse(response.body)
      expect(body["data"].map { |project| project["id"] }).to contain_exactly(
        finance.id, planning.id
      )
    end
      
    it "filters projects by status" do 
      sign_in create_manager
      create_project
      finance = Project.create!(name: "Corporate Finance", start_date: "2026-12-01")
      finance.status = :completed
      finance.save!
      Project.create!(name: "Finance Planning", start_date: "2026-12-01")

      get "/api/projects", params: { status: "completed" }
      expect(response).to have_http_status(200)
      body = JSON.parse(response.body)
      expect(body["data"].map { |project| project["id"] }).to contain_exactly(
        finance.id
      )
    end

    it "filters projects by start_date and end_date" do
      sign_in create_manager
      matching_project = create_project

      Project.create!(
        name: "Early Project",
        start_date: "2026-11-30",
        end_date: "2026-12-31"
      )
      Project.create!(
        name: "Late Project",
        start_date: "2026-12-01",
        end_date: "2027-01-01"
      )

      get "/api/projects", params: {
        start_date: "2026-12-01",
        end_date: "2026-12-31"
      }
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"].map { |project| project["id"] }).to contain_exactly(
        matching_project.id
      )
    end

    it "returns 200 with an empty list when no projects match" do 
      sign_in create_manager
      create_project 
      get "/api/projects", params: { name: "Finan" }
      expect(response).to have_http_status(200)
      body = JSON.parse(response.body)
      expect(body["data"]).to eq([])
    end

    it "returns paginated projects with pagination metadata" do
      sign_in create_manager
      first_project = create_project
      first_project.update!(created_at: Time.zone.parse("2026-12-08 09:00:00"))

      Project.create!(
        name: "Second Project",
        start_date: "2026-12-01",
        created_at: Time.zone.parse("2026-12-08 10:00:00")
      )
      third_project = Project.create!(
        name: "Third Project",
        start_date: "2026-12-01",
        created_at: Time.zone.parse("2026-12-08 11:00:00")
      )

      get "/api/projects", params: { page: 2, per_page: 2 }
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"].map { |project| project["id"] }).to eq([third_project.id])
      expect(body["meta"]["pagination"]).to eq(
        "page" => 2,
        "per_page" => 2,
        "total_count" => 3,
        "total_pages" => 2
      )
    end

    it "returns 422 when pagination parameters are invalid" do
      sign_in create_manager

      get "/api/projects", params: { page: 0 }
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid pagination parameters")
    end

    it "returns 422 when status is invalid" do 
      sign_in create_admin
      get "/api/projects", params: { status: "test" }
 
      expect(response).to have_http_status(422)
      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid status")
    end

    it "returns 422 when a date parameter is not a valid calendar date" do
      sign_in create_manager

      get "/api/projects", params: { start_date: "2026-02-30" }
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid date")
    end

    it "returns 422 when end_date is earlier than start_date" do 
      sign_in create_admin
      get "/api/projects", params: {
        start_date: "2026-12-01",
        end_date: "2025-12-15"
      }
      expect(response).to have_http_status(422)
      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("End date must not be earlier than start date")
    end
  end

  # 2. Show
  describe "GET /api/projects/:id" do
    it "returns 401 when unauthenticated" do
      get "/api/projects/#{create_project.id}"
      expect(response).to have_http_status(401)
    end

    it "returns 403 for a regular user" do
      sign_in create_user

      get "/api/projects/#{create_project.id}"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 403 for HR" do
      sign_in create_hr

      get "/api/projects/#{create_project.id}"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 200 with the requested project" do
      sign_in create_manager
      project = create_project

      get "/api/projects/#{project.id}"
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"]).to include(
        "id" => project.id,
        "name" => project.name,
        "status" => project.status,
        "start_date" => project.start_date.iso8601,
        "end_date" => project.end_date.iso8601
      )
    end

    it "returns 404 when the project does not exist" do
      sign_in create_manager

      get "/api/projects/999"
      expect(response).to have_http_status(404)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("NOT_FOUND")
    end

    it "returns 422 when the project ID is invalid" do
      sign_in create_manager

      get "/api/projects/0"
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid id")
    end
  end

  # 3. Create
  describe "POST /api/projects" do
    it "returns 401 when unauthenticated" do
      post "/api/projects"
      expect(response).to have_http_status(401)
    end

    it "returns 403 for a regular user" do
      sign_in create_user

      post "/api/projects"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 403 for HR" do
      sign_in create_hr

      post "/api/projects"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 201 and creates a project with planned status for an admin" do
      sign_in create_admin

      expect {
        post "/api/projects", params: {
          project: {
            name: "Employee Management System",
            start_date: "2026-12-01",
            end_date: "2026-12-31"
          }
        }, as: :json
      }.to change(Project, :count).by(1)
      expect(response).to have_http_status(201)

      project = Project.find_by!(name: "Employee Management System")
      expect(project.status).to eq("planned")
    end

    it "returns 201 and creates a project for a manager" do
      sign_in create_manager

      expect {
        post "/api/projects", params: {
          project: {
            name: "Employee Management System",
            start_date: "2026-12-01",
            end_date: "2026-12-31"
          }
        }, as: :json
      }.to change(Project, :count).by(1)
      expect(response).to have_http_status(201)

      project = Project.find_by!(name: "Employee Management System")
      expect(project.start_date).to eq(Date.new(2026, 12, 1))
    end

    it "returns 400 when the project payload is missing" do 
      sign_in create_admin

      expect {
        post  "/api/projects", params: {}, as: :json
      }.not_to change(User, :count)
      expect(response).to have_http_status(400)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("BAD_REQUEST")
      
    end

    it "returns 422 and does not create a project when attributes are invalid" do 
      sign_in create_admin

      expect {
        post  "/api/projects", params: {
          project: {
            name: "",
            start_date: "2026-10-11"
          }
        }, as: :json
      }.not_to change(User, :count)
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]["name"]).to be_present
    end
  end

  # 4. Update
  describe "PATCH /api/projects/:id" do
    it "returns 401 when unauthenticated" do
      patch "/api/projects/#{create_project.id}"
      expect(response).to have_http_status(401)
    end

    it "returns 403 for a regular user" do
      sign_in create_user

      patch "/api/projects/#{create_project.id}"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 403 for HR" do
      sign_in create_hr

      patch "/api/projects/#{create_project.id}"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 200 and updates the requested project" do 
      sign_in create_admin
      project = create_project

      patch "/api/projects/#{project.id}", params: {
        project: { 
          name: "Test",
          start_date: "2026/11/10"
        }
      }, as: :json
      expect(response).to have_http_status(200)
      expect(project.reload.name).to eq("Test")
    end

    it "returns 200 when the project status stays the same" do
      sign_in create_admin
      project = create_project

      patch "/api/projects/#{project.id}", params: {
        project: {
          name: "Updated Project",
          status: "planned"
        }
      }, as: :json
      expect(response).to have_http_status(200)

      project.reload
      expect(project.name).to eq("Updated Project")
      expect(project.status).to eq("planned")
    end

    it "returns 200 when status changes from planned to in_progress or cancelled" do 
      sign_in create_admin
      project = create_project

      patch "/api/projects/#{project.id}", params: {
        project: { 
          status: :in_progress
        }
      }, as: :json
      expect(response).to have_http_status(200)
      expect(project.reload.status).to eq("in_progress")
    end

    it "returns 200 when status changes from in_progress to completed" do
      sign_in create_admin
      project = create_project
      project.update!(status: :in_progress)

      patch "/api/projects/#{project.id}", params: {
        project: { 
          status: :completed
        }
      }, as: :json
      expect(response).to have_http_status(200)
      expect(project.reload.status).to eq("completed")
    end

    it "returns 409 and keeps the project unchanged when the status transition is invalid" do
      sign_in create_admin
      project = create_project
      original_name = project.name

      patch "/api/projects/#{project.id}", params: {
        project: {
          name: "Updated Project",
          status: "completed"
        }
      }, as: :json
      expect(response).to have_http_status(409)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("CONFLICT")

      project.reload
      expect(project.name).to eq(original_name)
      expect(project.status).to eq("planned")
    end

    ["completed", "cancelled"].each do |status|
      it "returns 409 when attempting to change a #{status} project" do
        sign_in create_admin
        project = create_project
        project.update!(status: status)

        patch "/api/projects/#{project.id}", params: {
          project: { status: "in_progress" }
        }, as: :json
        expect(response).to have_http_status(409)

        body = JSON.parse(response.body)
        expect(body["error"]["code"]).to eq("CONFLICT")
        expect(project.reload.status).to eq(status)
      end
    end

    it "returns 422 and keeps the project unchanged when status is invalid" do 
      sign_in create_admin
      project = create_project
      original_status = project.status
      patch "/api/projects/#{project.id}", params: {
        project: { 
          status: "test"
        }
      }, as: :json
      expect(response).to have_http_status(422)
      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid status")

      project.reload
      expect(project.status).to eq(original_status)

    end

    it "returns 422 and keeps the project unchanged when attributes are invalid" do
      sign_in create_admin
      project = create_project
      original_name = project.name
      original_status = project.status

      patch "/api/projects/#{project.id}", params: {
        project: {
          name: "",
          status: :planned
        }
      }, as: :json
      expect(response).to have_http_status(422)
      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]["name"]).to be_present

      project.reload
      expect(project.status).to eq(original_status)
      expect(project.name).to eq(original_name)
    end

    it "returns 400 when the project payload is missing" do 
      sign_in create_admin
      project = create_project
      original_name = project.name
      original_status = project.status

      patch "/api/projects/#{project.id}", params: {}, as: :json
      expect(response).to have_http_status(400)
      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("BAD_REQUEST")

      project.reload
      expect(project.status).to eq(original_status)
      expect(project.name).to eq(original_name)
    end

    it "returns 404 when the project does not exist" do
      sign_in create_manager

      patch "/api/projects/999", params: {
        project: { name: "Updated Project" }
      }, as: :json
      expect(response).to have_http_status(404)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("NOT_FOUND")
    end

    it "returns 422 when the project ID is invalid" do
      sign_in create_admin
      project = create_project
      original_name = project.name

      patch "/api/projects/0", params: {
        project: { name: "Updated Project" }
      }, as: :json
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid id")
      expect(project.reload.name).to eq(original_name)
    end
  end

  # 5. Delete
  describe "DELETE /api/projects/:id" do
    it "returns 401 when unauthenticated" do
      delete "/api/projects/#{create_project.id}"
      expect(response).to have_http_status(401)
    end

    it "returns 403 for a regular user" do
      sign_in create_user

      delete "/api/projects/#{create_project.id}"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 403 for HR" do
      sign_in create_hr

      delete "/api/projects/#{create_project.id}"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 204 and deletes a project without assignments" do 
      sign_in create_admin
      project = create_project

      expect {
        delete "/api/projects/#{project.id}"
      }.to change(Project, :count).by(-1)
      expect(response).to have_http_status(204)
    end

    it "returns 409 and keeps the project and its assignments when the project has assignments" do
      sign_in create_admin
      project = create_project
      assignment = create_project_user

      delete "/api/projects/#{project.id}"
      expect(response).to have_http_status(409)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("CONFLICT")

      expect(Project.exists?(project.id)).to be(true)
      expect(ProjectUser.exists?(id: assignment.id, project_id: project.id)).to be(true)
    end

    it "returns 404 when the project does not exist" do
      sign_in create_manager

      delete "/api/projects/999"
      expect(response).to have_http_status(404)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("NOT_FOUND")
    end

    it "returns 422 when the project ID is invalid" do
      sign_in create_admin

      delete "/api/projects/0"
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid id")
    end
  end
end
