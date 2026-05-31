class Tier < ApplicationRecord
  has_many :users, dependent: :nullify

  scope :ordered_by_min_points, -> { order(:min_points) }
  scope :with_min_points_above, ->(points) { where("min_points > ?", points) }
  scope :with_min_points_up_to, ->(points) { where("min_points <= ?", points) }

  validates :name, presence: true, uniqueness: true
  validates :min_points, numericality: { greater_than_or_equal_to: 0 }
  validates :bonus_rate, numericality: { greater_than_or_equal_to: 0 }

  def self.default_tier
    ordered_by_min_points.first
  end

  def self.current_for_points(points)
    with_min_points_up_to(points).order(min_points: :desc).first
  end

  def self.next_after_points(points)
    with_min_points_above(points).ordered_by_min_points.first
  end
end
