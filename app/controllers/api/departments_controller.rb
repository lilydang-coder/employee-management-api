class Api::DepartmentsController < ApplicationController
  before_action :authenticate_user!

  def index
    authorize Department
    
    departments = Department.all

    if params[:name].present?
      name = Department.sanitize_sql_like(params[:name])
      departments = departments.where("name LIKE ?", "%#{name}%")
    end

    if params[:status] == "active"
      departments = departments.active
    elsif params[:status] == "inactive"
      departments = departments.inactive
    elsif params[:status].present?
      raise InvalidParameterError, I18n.t("errors.invalid_status")
    end
    
    departments, meta = paginate(records: departments)
    render_success(data: departments, meta: meta, status: 200)
  end

  def show
    authorize Department

    department = find_record!(model: Department, id: params[:id])
    render_success(data: department, status: 200)
  end

  def create
    authorize Department

    department =  Department.create!(departments_params)
    render_success(data: department, message: I18n.t("departments.created"), status: 201)
  end

  def update 
    authorize Department

    department = find_record!(model: Department,id: params[:id])
    result = Departments::Update.call(attributes: departments_params, department: department)

    if result.success?
      render_success(data: department, message: I18n.t("departments.updated"))
    else 
      render_error(code: "CONFLICT", message: result.message, status: 409)
    end
  end
    
def destroy
  authorize Department

  department = find_record!(model: Department, id: params[:id])
  result = Departments::Destroy.call(department: department)

  if result.failure?
    return render_error(
      code: "CONFLICT",
      message: result.message,
      status: 409
    )
  end

  if department.destroyed?
    head :no_content
  else
    render_success(
      data: department,
      message: I18n.t("departments.deactivated"),
      status: 200
    )
  end
end
  
  private

  def departments_params
  department_params = params.require(:department)

  if department_params.key?(:active) &&
     ![true, false].include?(department_params[:active])
    raise InvalidParameterError, I18n.t("departments.active_must_be_boolean")
  end

  department_params.permit(:name, :description, :active)
  end
end
