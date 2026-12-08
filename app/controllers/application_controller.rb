class ApplicationController < ActionController::API
    include Pundit::Authorization
    include ActionController::MimeResponds
    include ApiResponse
    include Pagination
    include RecordFinder

    around_action :switch_locale

    rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized
    
    rescue_from ActionController::BadRequest, 
                ActionController::ParameterMissing, 
                ActionDispatch::Http::Parameters::ParseError,
                with: :handle_bad_request

    rescue_from ActiveRecord::RecordInvalid, with: :handle_record_invalid
    rescue_from ActiveRecord::RecordNotFound, with: :handle_record_not_found
    rescue_from ActiveRecord::InvalidForeignKey, with: :handle_restrict_with_exception

    rescue_from InvalidParameterError, with: :handle_invalid_parameter
    rescue_from BusinessConflictError, with: :handle_business_conflict
  
  private 

  def user_not_authorized
    render_error(
      code: "FORBIDDEN",
      message: I18n.t("errors.forbidden", locale: preferred_locale),
      status: 403
    )
  end

  def handle_bad_request(exception)
    locale = preferred_locale
    message = if locale.to_s == "en"
      exception.message
    elsif exception.is_a?(ActionController::ParameterMissing)
      I18n.t("errors.parameter_missing", locale: locale, parameter: exception.param)
    elsif exception.is_a?(ActionDispatch::Http::Parameters::ParseError)
      I18n.t("errors.request_parse_error", locale: locale)
    else
      I18n.t("errors.bad_request", locale: locale)
    end

    render_error(
      code: "BAD_REQUEST",
      message: message,
      status: 400
    )
  end

  def handle_record_invalid(exception)
    messages = I18n.with_locale(preferred_locale) { exception.record.errors.to_hash }

    render_error(
      code: "UNPROCESSABLE_ENTITY",
      message: messages,
      status: 422
    )
  end

  def handle_record_not_found
    render_error(
      code: "NOT_FOUND",
      message: I18n.t("errors.not_found", locale: preferred_locale),
      status: 404
    )
  end

  def handle_invalid_parameter(exception)
    render_error(
      code: "UNPROCESSABLE_ENTITY",
      message: exception.message,
      status: 422
    )
  end

  def handle_restrict_with_exception
      render_error(
        code: "CONFLICT",
        message: I18n.t("errors.invalid_foreign_key", locale: preferred_locale),
        status: 409
    )
  end

  def handle_business_conflict(exception)
    render_error(
      code:"CONFLICT", 
      message: exception.message,
      status: 409
      )
  end

  def switch_locale(&action)
    I18n.with_locale(preferred_locale, &action)
  end

  def preferred_locale
    locale = request.headers["Accept-Language"]

    if I18n.available_locales.map(&:to_s).include?(locale)
      locale
    else
      I18n.default_locale
    end
  end
  
end
