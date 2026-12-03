class ApplicationController < ActionController::API
    include Pundit::Authorization
    include ActionController::MimeResponds
    include ApiResponse
    include Pagination
    include RecordFinder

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
      message: "You are not authorized to perform this action.",
      status: 403
    )
  end

  def handle_bad_request(exception)
    render_error(
      code: "BAD_REQUEST",
      message: exception.message,
      status: 400
    )
  end

  def handle_record_invalid(exception)
    render_error(
      code: "UNPROCESSABLE_ENTITY",
      message: exception.record.errors.to_hash,
      status: 422
    )
  end

  def handle_record_not_found
    render_error(
      code: "NOT_FOUND",
      message: "Record not found",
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
        message: "Operation violates an existing relationship",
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
  
end
