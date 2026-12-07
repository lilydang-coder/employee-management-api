module RecordFinder
  private

  def find_record!(model:, id:)
    id = Integer(id, exception: false)

    if id.nil? || id <= 0
      raise InvalidParameterError, I18n.t("errors.invalid_id")
    end

    model.find(id)
  end
end