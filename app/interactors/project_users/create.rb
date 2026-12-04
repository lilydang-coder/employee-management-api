class ProjectUsers::Create
  include Interactor

  def call
    user = context.user
    project = context.project
    
    unless user.active?
      context.fail!(message: "Department must exist and be active")  
    end 

    unless project.planned? || project.in_progress?
      context.fail!(message: "Project status does not allow assignment")   
    end

    if project.project_users.exists?(user_id: user.id)
      context.fail!(message: "User is already assigned to this project")
    end

    project_user = ProjectUser.create!(user_id: user.id, project_id: project.id)
    
    context.project_user = project_user
  end

end
