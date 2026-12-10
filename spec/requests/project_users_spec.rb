require 'rails_helper'

RSpec.describe "ProjectUsers", type: :request do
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
  describe "GET /api/projects/:project_id/project_users" do
    it "returns 401 when unauthenticated" do
      get "/api/projects/#{create_project.id}/project_users"
      expect(response).to have_http_status(401)
    end

    it "returns 403 for a regular user" do
      sign_in create_user

      get "/api/projects/#{create_project.id}/project_users"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 403 for HR" do
      sign_in create_hr

      get "/api/projects/#{create_project.id}/project_users"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 200 with the project's members for an admin" do
      sign_in create_admin
      create_project_user
      user = create_user

      get "/api/projects/#{create_project.id}/project_users"
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"]).to include(
        a_hash_including(
          "id" => user.id,
          "full_name" => user.full_name,
          "display_name" => user.display_name
        )
      )
    end

    it "returns 200 with the project's members for a manager" do
      sign_in create_manager
      create_project_user
      user = create_user

      get "/api/projects/#{create_project.id}/project_users"
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"]).to include(
        a_hash_including(
          "id" => user.id,
          "full_name" => user.full_name,
          "display_name" => user.display_name
        )
      )
    end

    it "returns 200 with an empty list when the project has no members" do
      sign_in create_admin
      project = create_project

      get "/api/projects/#{project.id}/project_users"
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"]).to eq([])
    end

    it "returns paginated members with pagination metadata" do
      sign_in create_admin
      project = create_project
      first_member = create_user
      second_member = create_manager
      first_member.update!(created_at: Time.zone.parse("2026-12-01 09:00:00"))
      second_member.update!(created_at: Time.zone.parse("2026-12-01 10:00:00"))

      ProjectUser.create!(project: project, user: first_member)
      ProjectUser.create!(project: project, user: second_member)

      get "/api/projects/#{project.id}/project_users", params: { page: 2, per_page: 1 }
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"].map { |member| member["id"] }).to eq([second_member.id])
      expect(body["meta"]["pagination"]).to eq(
        "page" => 2,
        "per_page" => 1,
        "total_count" => 2,
        "total_pages" => 2
      )
    end

    it "returns 404 when the project does not exist" do
      sign_in create_admin

      get "/api/projects/999/project_users"
      expect(response).to have_http_status(404)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("NOT_FOUND")
    end

    it "returns 422 when the project ID is invalid" do
      sign_in create_admin

      get "/api/projects/0/project_users"
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid id")
    end

    it "returns 422 when pagination parameters are invalid" do
      sign_in create_admin
      project = create_project

      get "/api/projects/#{project.id}/project_users", params: { page: 0 }
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid pagination parameters")
    end
  end

  # 2. Create
  describe "POST /api/projects/:project_id/project_users" do
    it "returns 401 when unauthenticated" do
      post "/api/projects/#{create_project.id}/project_users"
      expect(response).to have_http_status(401)
    end

    it "returns 201 and assigns a user to a planned project" do
      sign_in create_admin
      project = create_project
      user = create_user

      expect {
        post "/api/projects/#{project.id}/project_users", params: {
          user_id: user.id
        }, as: :json
      }.to change(ProjectUser, :count).by(1)
      expect(response).to have_http_status(201)

      expect(ProjectUser.exists?(project_id: project.id, user_id: user.id)).to be(true)
    end

    it "returns 201 and assigns a user to an in-progress project" do
      sign_in create_admin
      project = create_project
      project.update!(status: :in_progress)
      user = create_user

      expect {
        post "/api/projects/#{project.id}/project_users", params: {
          user_id: user.id
        }, as: :json
      }.to change(ProjectUser, :count).by(1)
      expect(response).to have_http_status(201)

      expect(ProjectUser.exists?(project_id: project.id, user_id: user.id)).to be(true)
    end

    it "returns 404 when the project does not exist" do
      sign_in create_admin

      post "/api/projects/999/project_users", params: { user_id: create_user.id }, as: :json
      expect(response).to have_http_status(404)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("NOT_FOUND")
    end

    it "returns 404 when the user does not exist" do
      sign_in create_admin

      post "/api/projects/#{create_project.id}/project_users", params: { user_id: 999 }, as: :json
      expect(response).to have_http_status(404)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("NOT_FOUND")
    end

    it "returns 422 when the project ID is invalid" do
      sign_in create_admin

      post "/api/projects/0/project_users"
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid id")
    end

    it "returns 422 when the user ID is missing" do
      sign_in create_admin
      project = create_project

      post "/api/projects/#{project.id}/project_users"
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid id")
    end

    it "returns 422 when the user ID is invalid" do
      sign_in create_admin
      project = create_project

      post "/api/projects/#{project.id}/project_users", params: {
        user_id: 0
      }, as: :json
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid id")
    end

    it "returns 422 and does not assign an inactive user" do
      sign_in create_admin
      project = create_project
      user = create_user
      user.update!(active: false)

      expect {
        post "/api/projects/#{project.id}/project_users", params: {
          user_id: user.id
        }, as: :json
      }.not_to change(ProjectUser, :count)
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("User must be active")
    end

    ["completed", "cancelled"].each do |status|
      it "returns 422 and does not assign a user to a #{status} project" do
        sign_in create_admin
        project = create_project
        project.update!(status: status)
        user = create_user

        expect {
          post "/api/projects/#{project.id}/project_users", params: {
            user_id: user.id
          }, as: :json
        }.not_to change(ProjectUser, :count)
        expect(response).to have_http_status(422)

        body = JSON.parse(response.body)
        expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
        expect(body["error"]["message"]).to eq("Project status does not allow assignment")
      end
    end

    it "returns 422 and does not create a duplicate assignment" do
      sign_in create_admin
      assignment = create_project_user

      expect {
        post "/api/projects/#{assignment.project_id}/project_users", params: {
          user_id: assignment.user_id
        }, as: :json
      }.not_to change(ProjectUser, :count)
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("User is already assigned to this project")
    end
  end

  # 3. My projects
  describe "GET /api/me/projects" do
    it "returns 401 when unauthenticated" do
      get "/api/me/projects"
      expect(response).to have_http_status(401)
    end

    it "returns 200 with only the current user's projects" do
      sign_in create_user
      assignment = create_project_user
      other_project = Project.create!(
        name: "Finance Project",
        start_date: "2026-12-01"
      )
      ProjectUser.create!(project: other_project, user: create_manager)

      get "/api/me/projects"
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"].map { |project| project["id"] }).to contain_exactly(
        assignment.project_id
      )
    end

    it "returns 200 with an empty list when the current user has no projects" do
      sign_in create_user

      get "/api/me/projects"
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"]).to eq([])
    end
  end

  # 4. Delete
  describe "DELETE /api/projects/:project_id/project_users/:id" do
    it "returns 401 when unauthenticated" do
      delete "/api/projects/#{create_project.id}/project_users/#{create_user.id}"
      expect(response).to have_http_status(401)
    end

    it "returns 403 for a regular user" do
      sign_in create_user

      delete "/api/projects/#{create_project.id}/project_users/#{create_user.id}"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 403 for HR" do
      sign_in create_hr

      delete "/api/projects/#{create_project.id}/project_users/#{create_user.id}"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 204 and removes the assignment for an admin" do
      sign_in create_admin
      assignment = create_project_user

      delete "/api/projects/#{assignment.project_id}/project_users/#{assignment.user_id}"
      expect(response).to have_http_status(204)
      expect(ProjectUser.exists?(assignment.id)).to be(false)
    end

    it "returns 204 and removes the assignment for a manager" do
      sign_in create_manager
      assignment = create_project_user

      delete "/api/projects/#{assignment.project_id}/project_users/#{assignment.user_id}"
      expect(response).to have_http_status(204)
      expect(ProjectUser.exists?(assignment.id)).to be(false)
    end

    it "returns 404 when the project does not exist" do
      sign_in create_admin

      delete "/api/projects/999/project_users/#{create_user.id}"
      expect(response).to have_http_status(404)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("NOT_FOUND")
    end

    it "returns 404 when the user does not exist" do
      sign_in create_admin

      delete "/api/projects/#{create_project.id}/project_users/999"
      expect(response).to have_http_status(404)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("NOT_FOUND")
    end

    it "returns 404 when the user is not assigned to the project" do
      sign_in create_admin

      delete "/api/projects/#{create_project.id}/project_users/#{create_user.id}"
      expect(response).to have_http_status(404)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("NOT_FOUND")
    end

    it "returns 422 when the project ID is invalid" do
      sign_in create_admin

      delete "/api/projects/0/project_users/1"
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid id")
    end

    it "returns 422 when the user ID is invalid" do
      sign_in create_admin
      project = create_project

      delete "/api/projects/#{project.id}/project_users/0"
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid id")
    end

    ["completed", "cancelled"].each do |status|
      it "returns 409 and keeps the assignment when the project is #{status}" do
        sign_in create_admin
        assignment = create_project_user
        assignment.project.update!(status: status)

        delete "/api/projects/#{assignment.project_id}/project_users/#{assignment.user_id}"
        expect(response).to have_http_status(409)

        body = JSON.parse(response.body)
        expect(body["error"]["code"]).to eq("CONFLICT")
        expect(ProjectUser.exists?(assignment.id)).to be(true)
      end
    end
  end
end
