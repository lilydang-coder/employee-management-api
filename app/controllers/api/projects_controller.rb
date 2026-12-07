class Api::ProjectsController < ApplicationController
  before_action :authenticate_user!
  
  STATUS_TRANSITIONS = {
    "planned" => %w[in_progress cancelled],
    "in_progress" => %w[completed cancelled],
    "completed" => [],
    "cancelled" => []
  }

  def index
    authorize Project
    projects = Project.all

    if params[:name].present?
      name = Project.sanitize_sql_like(params[:name])
      projects = projects.where("name LIKE ?", "%#{name}%")
    end

    if params[:status] == "planned"
      projects = projects.planned
    elsif params[:status] == "in_progress"
       projects = projects.in_progress
    elsif params[:status] == "completed"
       projects = projects.completed
    elsif params[:status] == "cancelled"
       projects = projects.cancelled
    elsif params[:status].present?
      raise InvalidParameterError, I18n.t("errors.invalid_status")
    end

    start_date = parse_date!(params[:start_date]) if params.key?(:start_date)
    end_date = parse_date!(params[:end_date]) if params.key?(:end_date)

    if start_date && end_date && end_date < start_date
      raise InvalidParameterError, I18n.t("projects.end_date_before_start_date")
    end

    if start_date
      projects = projects.where("start_date >= ?", start_date)
    end

    if end_date
      projects = projects.where("end_date <= ?", end_date)
    end

    projects, meta = paginate(records: projects)
    render_success(data: projects, meta: meta)
  end

  def show
    authorize Project

    project = find_record!(model: Project, id: params[:id])
    render_success(data: project)
  end

  def update
    authorize Project

    project = find_record!(model: Project, id: params[:id])
    attributes = update_project_params

    if attributes.key?(:status)
      new_status = attributes[:status]

      unless Project.statuses.key?(new_status)
        raise InvalidParameterError, I18n.t("errors.invalid_status")
      end

      if project.status != new_status
        unless STATUS_TRANSITIONS[project.status].include?(new_status)
          raise BusinessConflictError, I18n.t("projects.invalid_status_transition")
        end
      end
    end
    project.update!(attributes)
    render_success(data: project,message: I18n.t("projects.updated"))
  end

  def create
    authorize Project

    project =  Project.create!(create_project_params)
    render_success(data: project, message: I18n.t("projects.created"), status: 201)
  end

  def destroy
    authorize Project

    project = find_record!(model: Project, id: params[:id])

    if project.project_users.exists?
      raise BusinessConflictError, I18n.t("projects.existing_assignments")
    end

    project.destroy!
    head :no_content
  end

  private 

  def projects_params
    [:name, :description, :start_date, :end_date]
  end

  def update_project_params
    params.require(:project).permit(*projects_params, :status)
  end

  def create_project_params
    params.require(:project).permit(*projects_params)
  end

  def parse_date!(value)
    unless value.is_a?(String) && value.match?(/\A\d{4}-\d{2}-\d{2}\z/)
      raise InvalidParameterError, I18n.t("projects.invalid_date_format")
    end

    Date.iso8601(value)
  rescue Date::Error
    raise InvalidParameterError, I18n.t("projects.invalid_date")
  end
end

