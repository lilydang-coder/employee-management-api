class Department < ApplicationRecord
  # Associations
  has_many :users, dependent: :restrict_with_exception

  # Scopes
  scope :active, -> { where(active: true) }
  scope :inactive, -> {where(active: false)}

   # Validations
  validates :name, presence: true, uniqueness: true, length: {maximum: 100}
  validates :description, length: {maximum: 500}

  # Callbacks
  before_validation :normalize_name

  private
  def normalize_name
    self.name = name&.strip
  end
end
