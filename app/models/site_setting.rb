# Impostazioni del sito pubblico (ArchiVista): logo, ente di appartenenza e sottotitolo
# dell'intestazione. Una sola riga, modificata dal superadmin in "Sito pubblico".
#
# Il logo sta nel volume delle immagini dei gruppi (public/group_images/site/...), da cui
# ArchiVista lo legge con GROUP_IMAGES_HOST_URL come le immagini dei gruppi.
class SiteSetting < ActiveRecord::Base
  LOGO_TYPES = ["image/jpeg", "image/pjpeg", "image/png"].freeze

  belongs_to :updater, :class_name => "User", :foreign_key => "updated_by", :optional => true

  attr_accessor :remove_logo

  has_attached_file :logo,
    :styles => { :header => "128x128>" },
    :url => "/group_images/site/:access_token/:style.:extension"

  validates_attachment_content_type :logo, :content_type => LOGO_TYPES, :message => "deve essere un'immagine JPEG o PNG"
  validates_attachment_size :logo, :less_than => 2.megabytes, :message => "deve essere più piccolo di 2 MB"
  validates :owner_name, :tagline, :length => { :maximum => 150 }
  # Solo indirizzi web: niente javascript: o altri schemi nel collegamento dell'intestazione
  validates :owner_url, :length => { :maximum => 255 },
    :format => { :with => %r{\Ahttps?://[^\s<>"']+\z}i, :allow_blank => true, :message => "deve iniziare con http:// o https://" }

  # Meno di 5 secondi non bastano per leggere una didascalia
  validates :carousel_interval, :numericality => { :only_integer => true,
    :greater_than_or_equal_to => 5, :less_than_or_equal_to => 60, :message => "deve essere un numero intero da 5 a 60" }

  before_validation :prv_remove_logo
  before_save :prv_new_access_token, :if => -> { logo.dirty? }

  def self.instance
    first || new
  end

  private

  def prv_remove_logo
    self.logo = nil if ActiveModel::Type::Boolean.new.cast(remove_logo)
  end

  # Indirizzo nuovo a ogni logo nuovo: i browser non mostrano quello vecchio rimasto in cache
  def prv_new_access_token
    self.access_token = SecureRandom.hex(20)
  end

  Paperclip.interpolates :access_token do |attachment, style|
    attachment.instance.access_token
  end
end
