class User < ApplicationRecord
  devise  :database_authenticatable, 
          :recoverable, 
          :validatable,
          :confirmable,
          :lockable

  # Associations
  belongs_to :department
  has_many :project_users, dependent: :restrict_with_exception
  has_many :projects, through: :project_users
  
  # Attributes and enums
  enum :role, {admin: 1, user: 2, manager: 3, hr: 4 }

  attribute :gender, :integer
  enum :gender, { male: 0, female: 1}
  
  # Scopes
  scope :active, -> { where(active: true) }
  scope :inactive, -> {where(active: false)}
  scope :without_role, -> {
     select(
            :id,
            :email,
            :employee_code,
            :full_name,
            :department_id,
            :phone,
            :date_of_birth,
            :gender,
            :hire_date,
            :end_date,
            :active
          )
  }

  scope :user_profile, ->{
    select(
      :id,
      :email,
      :employee_code,
      :full_name,
      :department_id,
      :phone,
      :date_of_birth,
      :gender
    )
  }

  # Validations
  validates :employee_code, presence: true, uniqueness: true, length: {maximum:20},format: { with: /\A[A-Za-z0-9]+\z/ }
  validates :full_name, presence: true, length: {maximum: 100}
  validates :email, length: {maximum:255} #, format: {with: /@demo\.com\.vn\z/i}
  validates :password, format: {with: /\A[!-~]+\z/, message: "is invalid" }, allow_nil: true
  validates :hire_date, presence: true
  validate :validation_end_date

  # Callbacks
  before_validation :normalize_full_name

  def active_for_authentication?
    super && active?
  end

  def display_name
    "#{employee_code} - #{department.name}"
  end

  protected

  def send_devise_notification(notification, *args)
    message = devise_mailer.send(notification, self, *args)
    message.deliver_later
  end

  def after_confirmation
    super
    send_reset_password_instructions if saved_change_to_confirmed_at?(from: nil)
  end

  private

  def normalize_full_name
    self.full_name = full_name&.strip
  end
  
  def validation_end_date
    return if end_date.nil? || hire_date.nil?
    return if end_date >= hire_date
    errors.add(:end_date, "must be on or after the hire date")
  end
  
end
