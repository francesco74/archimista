# Scorrimento automatico delle immagini nella home page di ArchiVista ("Sito pubblico"): spento
# se non lo si accende. carousel_interval: secondi di permanenza di ogni immagine.
class AddCarouselAutoplayToSiteSettings < ActiveRecord::Migration[8.1]
  def change
    add_column :site_settings, :carousel_autoplay, :boolean, null: false, default: false
    add_column :site_settings, :carousel_interval, :integer, null: false, default: 7
  end
end
