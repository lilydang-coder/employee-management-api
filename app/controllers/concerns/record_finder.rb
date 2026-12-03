module RecordFinder
  private

  def find_record!(model:, id:)
    id = Integer(id, exception: false)

    if id.nil? || id <= 0
      raise InvalidParameterError, "Invalid id"
    end

    model.find(id)
  end
end