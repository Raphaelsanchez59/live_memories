class Article < ApplicationRecord
  belongs_to :user
  has_one_attached :cover

  validates :title, :content, presence: true
  validates :slug, presence: true, uniqueness: true

  before_validation :set_slug

  scope :published, -> { where("published_at <= ?", Time.current).order(published_at: :desc) }

  def to_param
    slug
  end

  private

  def set_slug
    self.slug = title.parameterize if slug.blank? && title.present?
  end
end
