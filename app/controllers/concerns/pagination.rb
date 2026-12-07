module Pagination
  private

  def paginate(records:)
    page = params.fetch(:page, 1)
    per_page = params.fetch(:per_page, 5)

    page = Integer(page, exception: false)
    per_page = Integer(per_page, exception: false)

    unless page && page.positive? && per_page && per_page.between?(1, 20)
      raise InvalidParameterError, I18n.t("errors.invalid_pagination")
    end

    records = records.order(created_at: :asc)

    total_count = records.count(:all)
    total_pages = (total_count.to_f / per_page).ceil
    offset = (page - 1) * per_page

    records = records.limit(per_page).offset(offset)

    meta = {
      pagination: {
        page: page,
        per_page: per_page,
        total_count: total_count,
        total_pages: total_pages
      }
    }
    [records, meta]
  end
end