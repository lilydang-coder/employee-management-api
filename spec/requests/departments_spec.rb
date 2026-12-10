require 'rails_helper'

RSpec.describe "Departments", type: :request do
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

  describe "GET /api/departments" do
    it "returns unauthorized when user is not authenticated" do
      get "/api/departments"
      expect(response).to have_http_status(401)
    end

    it "returns forbidden when user does not have permission" do
      sign_in create_user

      get "/api/departments"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns departments when user is an admin" do
      sign_in create_admin
      department = create_department
      other_department = Department.create!(name: "Finance")

      get "/api/departments"
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"].map { |item| item["id"] }).to contain_exactly(
        department.id, other_department.id
      )
    end

    it "returns departments when user is an hr" do
      sign_in create_hr
      department = create_department
      other_department = Department.create!(name: "Finance")

      get "/api/departments"
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"].map { |item| item["id"] }).to contain_exactly(
        department.id, other_department.id
      )
    end

    it "returns forbidden when user is a manager" do
      sign_in create_manager

      get "/api/departments"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns an empty list when no departments match" do
      sign_in create_admin

      get "/api/departments", params: { name: "Finance" }
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"]).to eq([])
    end

    it "filters departments by partial name" do
      sign_in create_admin
      finance = Department.create!(name: "Corporate Finance")
      financial_planning = Department.create!(name: "Financial Planning")

      get "/api/departments", params: { name: "Financ" }
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"].map { |department| department["id"] }).to contain_exactly(
        finance.id, financial_planning.id
      )
    end

    it "returns only active departments when status is active" do
      sign_in create_admin
      create_department_inactive

      get "/api/departments", params: { status: "active" }
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"].map { |department| department["id"] }).to eq([create_department.id])
    end    

    it "returns only inactive departments when status is inactive" do 
      sign_in create_admin
      create_department_inactive

      get "/api/departments", params: { status: "inactive" }
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"].map { |department| department["id"] }).to eq([create_department_inactive.id])
    end

    it "combines name and status filters" do
      sign_in create_admin
      finance = Department.create!(name: "Corporate Finance", active: true)
      Department.create!(name: "Finance Operations", active: false)

      get "/api/departments", params: { name: "Finance", status: "active" }
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"].map { |department| department["id"] }).to eq([finance.id])
    end

    it "returns paginated departments with pagination metadata" do
      sign_in create_admin
      first_department = create_department
      first_department.update!(created_at: Time.zone.parse("2026-12-08 09:00:00"))
      second_department = Department.create!(
        name: "Finance",
        created_at: Time.zone.parse("2026-12-08 10:00:00")
      )

      get "/api/departments", params: { page: 2, per_page: 1 }
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"].map { |item| item["id"] }).to eq([second_department.id])
      expect(body["meta"]["pagination"]).to eq(
        "page" => 2,
        "per_page" => 1,
        "total_count" => 2,
        "total_pages" => 2
      )
    end

    it "returns 422 for an invalid page" do
      sign_in create_admin

      get "/api/departments", params: { page: 0 }
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid pagination parameters")
    end

    it "returns 422 for an invalid per_page" do 
      sign_in create_admin

      get "/api/departments", params: { per_page: -5 }
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Invalid pagination parameters")
    end
  end

  describe "GET /api/departments/:id" do
    it "returns 401 when unauthenticated" do
      get "/api/departments/#{create_department.id}"
      expect(response).to have_http_status(401)
    end
    it "returns 403 for a regular user" do
      sign_in create_user

      get "/api/departments/#{create_department.id}"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end
    it "returns 403 for a manager" do
      sign_in create_manager

      get "/api/departments/#{create_department.id}"
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end
    it "returns 200 with the requested department for an admin" do
      sign_in create_admin
      department = create_department

      get "/api/departments/#{department.id}"
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"]).to include(
        "id" => department.id,
        "name" => department.name
      )
    end
    it "returns 200 with the requested department for HR" do
      sign_in create_hr
      department = create_department

      get "/api/departments/#{department.id}"
      expect(response).to have_http_status(200)

      body = JSON.parse(response.body)
      expect(body["data"]).to include(
        "id" => department.id,
        "name" => department.name
      )
    end
    it "returns 404 when the department does not exist" do
      sign_in create_hr

      get "/api/departments/999"
      expect(response).to have_http_status(404)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("NOT_FOUND")
    end
  end

  describe "POST /api/departments" do
    it "returns 401 when unauthenticated" do
      post "/api/departments", as: :json
      expect(response).to have_http_status(401)
    end

    it "returns 403 for a regular user" do
      sign_in create_user

      post "/api/departments", as: :json
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 403 for a manager" do
      sign_in create_manager

      post "/api/departments", as: :json
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 201 and creates a department for an admin" do
      sign_in create_admin
      expect{
        post "/api/departments", params: {
          department: {
            name: "Test",
            description: "Test api create department"
          }
        }, as: :json
      }.to change(Department, :count).by(1)
      expect(response).to have_http_status(201)

      department = Department.find_by(name: "Test")
      expect(department.description).to eq("Test api create department")

      body = JSON.parse(response.body)
      expect(body["data"]["name"]).to eq("Test")
    end
    it "returns 201 and creates a department for HR" do
      sign_in create_hr
      expect{
        post "/api/departments", params: {
          department: {
            name: "Test",
            description: "Test api create department"
          }
        }, as: :json
      }.to change(Department, :count).by(1)
      expect(response).to have_http_status(201)

      department = Department.find_by(name: "Test")
      expect(department.description).to eq("Test api create department")

      body = JSON.parse(response.body)
      expect(body["data"]["name"]).to eq("Test")
    end
    it "creates an inactive department when active is false" do 
      sign_in create_hr
      expect{
        post "/api/departments", params: {
          department: {
            name: "Test",
            description: "Test api create department",
            active: false
          }
        }, as: :json
      }.to change(Department, :count).by(1)
      expect(response).to have_http_status(201)

      department = Department.find_by(name: "Test")
      expect(department.description).to eq("Test api create department")
      expect(department.active).to be(false)

      body = JSON.parse(response.body)
      expect(body["data"]["active"]).to eq(false)
    end

    it "returns 422 when the name is missing" do
      sign_in create_hr
      expect{
        post "/api/departments", params: {
          department: {
            description: "Test api create department",
            active: false
          }
        }, as: :json
      }.not_to change(Department, :count)
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]["name"]).to be_present
    end

    it "returns 422 when active is not a boolean" do
      sign_in create_hr
      expect{
        post "/api/departments", params: {
          department: {
            name: "Test",
            description: "Test api create department",
            active: 0
          }
        }, as: :json
      }.not_to change(Department, :count)
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Active must be a boolean")
    end

    it "returns 422 when the name is already taken" do
      sign_in create_hr
      expect{
        post "/api/departments", params: {
          department: {
            name: "IT",
            description: "Test api create department"
          }
        }, as: :json
      }.not_to change(Department, :count)
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]["name"]).to be_present
    end
    it "returns 422 when the name exceeds 100 characters" do
      sign_in create_hr
      expect{
        post "/api/departments", params: {
          department: {
            name: "I" * 102
          }
        }, as: :json
      }.not_to change(Department, :count)
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]["name"]).to be_present
    end
    it "returns 422 when the description exceeds 500 characters" do 
      sign_in create_hr
      expect{
        post "/api/departments", params: {
          department: {
            name: "Test",
            description: "T" * 501
          }
        }, as: :json
      }.not_to change(Department, :count)
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]["description"]).to be_present
    end
  end

  describe "PATCH /api/departments/:id" do
    it "returns 401 when unauthenticated" do
      patch "/api/departments/#{create_department.id}", as: :json
      expect(response).to have_http_status(401)
    end

    it "returns 403 for a regular user" do
      sign_in create_user

      patch "/api/departments/#{create_department.id}", as: :json
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 403 for a manager" do
      sign_in create_manager

      patch "/api/departments/#{create_department.id}", as: :json
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

     it "returns 200 and updates the department for an admin" do
        sign_in create_admin
        name = "Test update"

        patch "/api/departments/#{create_department.id}", params: {
          department: {
            name: name
          }
        }, as: :json

      expect(response).to have_http_status(200)
      expect(create_department.reload.name).to eq(name)

      body = JSON.parse(response.body)
      expect(body["message"]).to eq("Department updated successfully")
     end

     it "returns 200 and updates the department for HR" do 
        sign_in create_hr
        name = "Test update"

        patch "/api/departments/#{create_department.id}", params: {
          department: {
            name: name
          }
        }, as: :json

      expect(response).to have_http_status(200)
      expect(create_department.reload.name).to eq(name)

      body = JSON.parse(response.body)
      expect(body["message"]).to eq("Department updated successfully")
     end
     
    it "returns 404 when the department does not exist" do
      sign_in create_hr

      patch "/api/departments/999", params: {
        department: { name: "Test" }
      }, as: :json
      expect(response).to have_http_status(404)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("NOT_FOUND")
    end

    it "returns 422 when active is not a boolean" do
      sign_in create_hr
      original_attributes = create_department.attributes.slice("name", "description", "active")
      expect{
        patch "/api/departments/#{create_department.id}", params: {
          department: {
            name: "Test",
            description: "Test api update department",
            active: 0
          }
        }, as: :json
      }.not_to change(Department, :count)
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]).to eq("Active must be a boolean")
      expect(create_department.reload.attributes.slice("name", "description", "active")).to eq(original_attributes)
    end

    it "returns 422 when the name is blank" do
      sign_in create_hr
      department = create_department
      original_name = department.name

      patch "/api/departments/#{department.id}", params: {
        department: { name: "" }
      }, as: :json
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]["name"]).to be_present
      expect(department.reload.name).to eq(original_name)
    end

    it "returns 422 when the name is taken by another department" do
      sign_in create_hr
      department = create_department
      original_name = department.name
      Department.create!(name: "Finance")

      patch "/api/departments/#{department.id}", params: {
        department: { name: "Finance" }
      }, as: :json
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]["name"]).to be_present
      expect(department.reload.name).to eq(original_name)
    end

    it "returns 422 when the name exceeds 100 characters" do
      sign_in create_hr
      department = create_department
      original_name = department.name

      patch "/api/departments/#{department.id}", params: {
        department: { name: "I" * 101 }
      }, as: :json
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]["name"]).to be_present
      expect(department.reload.name).to eq(original_name)
    end

    it "returns 422 when the description exceeds 500 characters" do
      sign_in create_hr
      original_attributes = create_department.attributes.slice("name", "description")
      expect{
        patch "/api/departments/#{create_department.id}", params: {
          department: {
            name: "Test",
            description: "T" * 501
          }
        }, as: :json
      }.not_to change(Department, :count)
      expect(response).to have_http_status(422)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("UNPROCESSABLE_ENTITY")
      expect(body["error"]["message"]["description"]).to be_present
      expect(create_department.reload.attributes.slice("name", "description")).to eq(original_attributes)
    end

     it "returns 409 and keeps the department active when it has active users" do
      sign_in create_admin 
      expect{
        patch "/api/departments/#{create_department.id}", params: {
          department: {
            active: false          
          }
        }, as: :json
      }.not_to change(Department, :count)
      expect(response).to have_http_status(409)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("CONFLICT")
      expect(create_department.reload.active).to be(true)
     end
    it "returns 200 and deactivates a department without users" do
      sign_in create_hr
      department = Department.create!(name: "Finance", active: true)
      expect{
        patch "/api/departments/#{department.id}", params: {
          department: {
            active: false
          }
        }, as: :json
      }.not_to change(Department, :count)
      expect(response).to have_http_status(200)

      expect(department.reload.active).to eq(false)

      body = JSON.parse(response.body)
      expect(body["data"]["active"]).to eq(false)
    end

     it "returns 200 and deactivates a department with only inactive users" do
      sign_in create_admin
      create_user_inactive
      department = active_department_with_inactive_user

      expect{
        patch "/api/departments/#{department.id}", params: {
          department: {
            active: false
          }
        }, as: :json
      }.not_to change(Department, :count)
      expect(response).to have_http_status(200)

      expect(active_department_with_inactive_user.reload.active).to eq(false)

      body = JSON.parse(response.body)
      expect(body["data"]["active"]).to eq(false)
     end
     it "returns 200 and reactivates an inactive department" do 
      sign_in create_admin
      department =  create_department_inactive
      expect{
        patch "/api/departments/#{department.id}", params: {
          department: {
            active: true
          }
        }, as: :json
      }.not_to change(Department, :count)
      expect(response).to have_http_status(200)

      expect(create_department_inactive.reload.active).to eq(true)

      body = JSON.parse(response.body)
      expect(body["data"]["active"]).to eq(true)
     end
  end

  describe "DELETE /api/departments/:id" do
    it "returns 401 when unauthenticated" do
      delete "/api/departments/#{create_department.id}", as: :json
      expect(response).to have_http_status(401)
    end

    it "returns 403 for a regular user" do
      sign_in create_user

      delete "/api/departments/#{create_department.id}", as: :json
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 403 for a manager" do
      sign_in create_manager

      delete "/api/departments/#{create_department.id}", as: :json
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 403 for HR" do
      sign_in create_hr

      delete "/api/departments/#{create_department.id}", as: :json
      expect(response).to have_http_status(403)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("FORBIDDEN")
    end

    it "returns 404 when the department does not exist" do
      sign_in create_admin

      delete "/api/departments/999"
      expect(response).to have_http_status(404)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("NOT_FOUND")
    end

    it "returns 204 and deletes a department without users" do
      sign_in create_admin
      department = Department.create!(name: "Finance", active: true)

      expect {
        delete "/api/departments/#{department.id}"
      }.to change(Department, :count).by(-1)

      expect(response).to have_http_status(204)
    end

    it "returns 200 and deactivates a department with only inactive users" do
      sign_in create_admin
      create_user_inactive
      department = active_department_with_inactive_user

      expect{
        delete "/api/departments/#{department.id}", as: :json
      }.not_to change(Department, :count)
      expect(response).to have_http_status(200)
      expect(department.reload.active).to eq(false)

      body = JSON.parse(response.body)
      expect(body["data"]["active"]).to eq(false)
    end 
        
    it "returns 409 and keeps the department when it has active users" do 
      sign_in create_admin
      department = create_department
      expect{
        delete "/api/departments/#{department.id}", as: :json
      }.not_to change(Department, :count)
      expect(response).to have_http_status(409)
      expect(Department.exists?(department.id)).to be(true)
      expect(department.reload.active).to be(true)

      body = JSON.parse(response.body)
      expect(body["error"]["code"]).to eq("CONFLICT")     
    end
  end
end
