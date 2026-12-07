class Api::UsersController < ApplicationController
  #wrap_parameters false
  before_action :authenticate_user!

#Profile
  def me
    user = User.user_profile.find(current_user.id)
    render_success(data: user)
  end

  def update_profile
    user = current_user
    authorize user
 
    user.update!(update_profile_params)
    user = User.user_profile.find(user.id)
    render_success(data: user)
  end

#Users
  def index
    authorize User
    users = policy_scope(User)

    if params[:name].present?
      name = User.sanitize_sql_like(params[:name])
      users = users.where("full_name LIKE ?", "%#{name}%")
    end

    if params[:status] == "active"
      users = users.active
    elsif params[:status] == "inactive"
      users = users.inactive
    elsif params[:status].present?
      raise InvalidParameterError, I18n.t("errors.invalid_status")
    end

    if(params[:department_id]).present?
      users = users.where(department_id: params[:department_id])
    end

    users, meta = paginate(records: users)
    render_success(data: users, meta: meta)
  end

  def show
    authorize User
    users = policy_scope(User)
    user = find_record!(model: users, id: params[:id])

    render_success(data: user)
  end

  def create 
    authorize User
    
    result = Users::Create.call(attributes: create_user_params)

    if result.success?
      user = policy_scope(User).find(result.user.id)
      render_success(data: user, status: 201, message: I18n.t("users.created"))
    else
      raise InvalidParameterError, result.message
    end
  end 

  def update
    authorize User
    user = find_record!(model: User, id: params[:id])
    user.update!(update_user_params)

    user = policy_scope(User).find(user.id)
       render_success(data: user)
  end
  
  private

  def profile_fields
    [:full_name, :phone, :date_of_birth, :gender]
  end

  def employee_fields
    [
      *profile_fields,
      :email,
      :department_id,
      :hire_date,
      :end_date
    ]
  end

  def create_user_params
    params.require(:user).permit(*employee_fields)
  end

  def update_profile_params
    params.require(:user).permit(*profile_fields)
  end

  def update_user_params
    fields = [*employee_fields, :active]
    fields << :role if current_user.admin?

    params.require(:user).permit(*fields)
  end

end
