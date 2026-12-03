module ApiResponse
  private

  def render_success(data: nil, meta: {}, message: "", status: 200)
    render json: {
      success: true,
      data: data,
      meta: meta,
      message: message
    }, status: status
  end

  def render_error(code:, message:, status:)
    render json: {
      success: false,
      error: {
        code: code,
        message: message
      }
    }, status: status
  end

end