class Api::ProjectUsersController < ApplicationController
  before_action :authenticate_user!

  def index
    authorize ProjectUser
    project = find_record!(model: Project, id: params[:project_id])
    users = project.users.includes(:department)
    users, meta = paginate(records: users)
    
    data = users.map do |u|
      {
        id: u.id,
        full_name: u.full_name,
        display_name: u.display_name
      }
    end
    render_success(data: data, meta: meta)
  end

  def create
 #   authorize ProjectUser
    project = find_record!(model: Project, id: params[:project_id])
    user = find_record!(model: User, id: params[:user_id])
    result = ProjectUsers::Create.call(user: user, project: project)

    if result.success?
      render_success(data: result.project_user, message: "User assigned successfully", status: 201)    
    else 
      render_error(code: "UNPROCESSABLE_ENTITY", message: result.message, status: 422)
    end
  end
  
  def my_projects
    projects = current_user.projects
    render_success(data: projects)
  end

  def destroy
    authorize ProjectUser

    project = find_record!(model: Project, id: params[:project_id])
    user = find_record!(model: User, id: params[:id])

    result = ProjectUsers::Destroy.call(user: user, project: project)

    if result.success?
      head :no_content
    else
      render_error(
        code: "CONFLICT",
        message: result.message,
        status: 409
      )
    end
  end
  
end

