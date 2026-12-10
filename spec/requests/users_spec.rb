require 'rails_helper'

RSpec.describe "Users", type: :request do
  let(:create_department) do
    Department.create!(name: "IT")
  end

  let(:create_department_inactive) do
    Department.create!(name: "HR", active: false)
  end

  let(:active_department_with_inactive_user) do
    Department.create!(name: "Operations")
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
      department_id: active_department_with_inactive_user.id,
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
  # 1. Profile
  describe "GET /api/me" do
    it "returns 401 when unauthenticated" do 
      get "/api/me"
      expect(response).to have_http_status(401)
    end

    it "returns 200 with the current user's profile" do
      user = create_user
      sign_in user

      get "/api/me"
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"]).to include(
        "id" => user.id,
        "email" => user.email,
        "employee_code" => user.employee_code,
        "full_name" => user.full_name,
        "department_id" => user.department_id
      )
    end
  end

  describe "PATCH /api/me" do
    it "returns 401 when unauthenticated" do
      patch "/api/me"
      expect(response).to have_http_status(401)
    end
   it "returns 200 and updates the current user's profile" do
    user = create_user
    sign_in user

    patch "/api/me", params: { user: { full_name: "James Carter" } }
    expect(response).to have_http_status(200)
    expect(user.reload.full_name).to eq("James Carter")
   end

    it "ignores fields that are not allowed in profile updates" do
      user = create_user
      original_email = user.email
      sign_in user

      patch "/api/me", params: {
        user: {
          full_name: "James Carter",
          email: "new.email@example.com"
        }
      }
      expect(response).to have_http_status(200)

      user.reload
      expect(user.full_name).to eq("James Carter")
      expect(user.email).to eq(original_email)
    end
  end

  # # 2. Index
  describe "GET /api/users" do
    it "returns 403 when the user does not have permission" do
      sign_in create_user

      get "/api/users"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 200 with users and the expected attributes" do
      sign_in create_hr
      user = create_user

      get "/api/users"
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"]).to include(
        a_hash_including(
          "id" => user.id,
          "full_name" => user.full_name,
          "email" => user.email
        )
      )
    end

    it "filters users by name, status and department_id" do
      sign_in create_hr
      user = create_user
      create_user_inactive

      get "/api/users", params: {
        name: "James",
        status: "active",
        department_id: user.department_id
      }
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"].map { |item| item["id"] }).to eq([user.id])
    end

    it "returns 422 when status is invalid" do
      sign_in create_admin

      get "/api/users", params: { status: "invalid" }
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid status")
    end

    it "returns paginated users with pagination metadata" do
      admin = create_admin
      user = create_user
      admin.update!(created_at: Time.zone.parse("2026-12-08 09:00:00"))
      user.update!(created_at: Time.zone.parse("2026-12-08 10:00:00"))
      sign_in admin

      get "/api/users", params: { page: 2, per_page: 1 }
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"].map { |item| item["id"] }).to eq([user.id])
      expect(body["meta"]["pagination"]).to eq(
        "page" => 2,
        "per_page" => 1,
        "total_count" => 2,
        "total_pages" => 2
      )
    end
  end

  # # 3. Show
  describe "GET /api/users/:id" do
    it "returns 403 when the user does not have permission" do
      sign_in create_user

      get "/api/users/#{create_user.id}"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 200 with the requested user" do
      sign_in create_hr
      user = create_user

      get "/api/users/#{user.id}"
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"]).to include(
        "id" => user.id,
        "full_name" => user.full_name,
        "email" => user.email,
        "employee_code" => user.employee_code,
        "department_id" => user.department_id
      )
    end

    it "returns 404 when the user does not exist" do
      sign_in create_hr

      get "/api/users/999"
      expect(response).to have_http_status(404)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("NOT_FOUND")
    end
  end

  # # 4. Create
  describe "POST /api/users" do
    it "returns 403 when the user does not have permission" do
      sign_in create_user

      post "/api/users"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 201 and creates a user with the expected default attributes" do
      sign_in create_admin

      expect {
        post "/api/users", params: {
          user: {
            full_name: "Alex Wilson",
            email: "alex.wilson@example.com",
            department_id: create_department.id,
            hire_date: "2026-12-09"
          }
        }, as: :json
      }.to change(User, :count).by(1)
      expect(response).to have_http_status(201)

      user = User.find_by!(email: "alex.wilson@example.com")
      expect(user.role).to eq("user")
      expect(user.active).to be(true)
    end

    it "returns 422 when the department is inactive" do
      sign_in create_admin
      department = create_department_inactive

      expect {
        post "/api/users", params: {
          user: {
            full_name: "Alex Wilson",
            email: "alex.wilson@example.com",
            department_id: department.id,
            hire_date: "2026-12-09"
          }
        }, as: :json
      }.not_to change(User, :count)
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Department must exist and be active")
    end

    it "returns 400 when the user payload is missing" do
      sign_in create_admin

      expect {
        post "/api/users", params: {}, as: :json
      }.not_to change(User, :count)
      expect(response).to have_http_status(400)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("BAD_REQUEST")
    end
  end

  # # 5. Update
  describe "PATCH /api/users/:id" do
    it "returns 403 when the user does not have permission" do
      sign_in create_user

      patch "/api/users/#{create_user.id}"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 200 and updates the requested user" do
      sign_in create_admin
      user = create_user

      patch "/api/users/#{user.id}", params: {
        user: { full_name: "James Carter" }
      }, as: :json
      expect(response).to have_http_status(200)
      expect(user.reload.full_name).to eq("James Carter")
    end

    it "allows an admin to update the user's role" do
      sign_in create_admin
      user = create_user

      patch "/api/users/#{user.id}", params: {
        user: { role: "manager" }
      }, as: :json
      expect(response).to have_http_status(200)
      expect(user.reload.role).to eq("manager")
    end

    it "does not allow HR to update the user's role" do
      sign_in create_hr
      user = create_user

      patch "/api/users/#{user.id}", params: {
        user: {
          full_name: "James Carter",
          role: "manager"
        }
      }, as: :json
      expect(response).to have_http_status(200)

      user.reload
      expect(user.full_name).to eq("James Carter")
      expect(user.role).to eq("user")
    end

    it "returns 404 when the user does not exist" do
      sign_in create_hr

      patch "/api/users/999", params: {
        user: { full_name: "James Carter" }
      }, as: :json
      expect(response).to have_http_status(404)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("NOT_FOUND")
    end

    it "returns 422 and keeps the user unchanged when attributes are invalid" do
      sign_in create_admin
      user = create_user
      original_name = user.full_name
      original_phone = user.phone

      patch "/api/users/#{user.id}", params: {
        user: {
          full_name: "",
          phone: "0901234567"
        }
      }, as: :json
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]["full_name"]).to be_present

      user.reload
      expect(user.full_name).to eq(original_name)
      expect(user.phone).to eq(original_phone)
    end
  end
end
