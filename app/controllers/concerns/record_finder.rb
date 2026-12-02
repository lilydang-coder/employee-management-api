module RecordFinder
  private

  def find_record!(model:, id:)
    id = Integer(id, exception: false)

    unless id && id.positive?
      raise InvalidParameterError, "Invalid id"
    end

    model.find(id)
  end
end