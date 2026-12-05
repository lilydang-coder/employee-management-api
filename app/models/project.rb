class Project < ApplicationRecord
  has_many :project_users, dependent: :restrict_with_exception
  has_many :users, through: :project_users
  
  enum :status, { planned: 0, in_progress: 1, completed: 2, cancelled: 3}

  validates :name, presence: true, length: {maximum: 255}
  validates :start_date, presence: true
  validates :status, presence: true
  validates :end_date, comparison: { greater_than_or_equal_to: :start_date },allow_nil: true, 
      if: ->{start_date.present?} 

  before_validation :normalize_name

  private
  def normalize_name
    self.name = name&.strip
  end

end
