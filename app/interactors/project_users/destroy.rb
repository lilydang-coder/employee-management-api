class ProjectUsers::Destroy
  include Interactor

  def call
    user = context.user
    project = context.project

    project_user = ProjectUser.find_by!(user_id: user.id,project_id: project.id)

    unless project.planned? || project.in_progress?
      context.fail!(message: I18n.t("project_users.removal_not_allowed"))
    end

    project_user.destroy!
  end
end
