# Impostazioni del sito pubblico (ArchiVista), modificabili dal superadmin in "Sito pubblico":
# logo e testi dell'intestazione. Una sola riga.
class CreateSiteSettings < ActiveRecord::Migration[8.1]
  def change
    create_table :site_settings, id: :integer, charset: "utf8", collation: "utf8_unicode_ci" do |t|
      t.string :owner_name, limit: 150
      t.string :owner_url
      t.string :tagline, limit: 150
      t.string :access_token
      t.string :logo_file_name
      t.string :logo_content_type
      t.integer :logo_file_size
      t.datetime :logo_updated_at, precision: nil
      t.integer :updated_by
      t.timestamps precision: nil
    end
  end
end
