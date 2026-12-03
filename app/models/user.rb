class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable
  has_many :media, dependent: :destroy
  has_many :reviews, dependent: :destroy
  has_many :likes, dependent: :destroy
  has_many :calendars, dependent: :destroy
  has_many :events, through: :calendars
  has_many :articles, dependent: :destroy
  has_many :messages, dependent: :destroy
  has_many :drafts, dependent: :destroy
  has_one_attached :avatar
end
