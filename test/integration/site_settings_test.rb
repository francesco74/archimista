require 'test_helper'

# "Sito pubblico": logo e testi dell'intestazione di ArchiVista, solo per il superadmin.
class SiteSettingsTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @super = create_user('super_sito', @group => 'superadmin')
    @admin = create_user('admin_sito', @group => 'admin')
    @logo  = Rack::Test::UploadedFile.new(Rails.root.join('public', 'images', 'image_magick.jpg'), 'image/jpeg')
  end

  teardown do
    SiteSetting.find_each { |s| s.logo.clear; s.save(validate: false) }
  end

  test "il superadmin salva testi e logo" do
    login @super
    get '/site_setting/edit'
    assert_response :success
    assert_select 'input[name="site_setting[owner_name]"]'

    patch '/site_setting', params: { site_setting: { owner_name: 'Ente di prova', owner_url: 'https://ente.example.invalid',
                                                     tagline: 'Banca dati archivistica', logo: @logo } }
    assert_redirected_to '/site_setting/edit'
    s = SiteSetting.instance
    assert_equal 'Ente di prova', s.owner_name
    assert_equal 'Banca dati archivistica', s.tagline
    assert s.logo.present?, 'logo salvato'
    assert_match %r{\A/group_images/site/\h{40}/header\.jpg}, s.logo.url(:header)
    assert File.exist?(s.logo.path(:header)), 'formato ridotto generato'
    token = s.access_token

    patch '/site_setting', params: { site_setting: { logo: Rack::Test::UploadedFile.new(Rails.root.join('public', 'images', 'image_magick.jpg'), 'image/jpeg') } }
    refute_equal token, SiteSetting.instance.access_token, 'logo nuovo, indirizzo nuovo'

    patch '/site_setting', params: { site_setting: { remove_logo: '1' } }
    refute SiteSetting.instance.logo.present?, 'logo tolto'
  end

  test "logo PNG ridotto a 128 pixel, con la trasparenza" do
    login @super
    path = Rails.root.join('tmp', "logo-#{Process.pid}.png")
    Paperclip.run('convert', "-size 400x200 xc:none -fill red -draw 'circle 100,100 100,10' \"#{path}\"")
    patch '/site_setting', params: { site_setting: { logo: Rack::Test::UploadedFile.new(path, 'image/png') } }
    assert_redirected_to '/site_setting/edit'
    header = SiteSetting.instance.logo.path(:header)
    assert header.end_with?('header.png'), header
    assert_equal '128x64', Paperclip.run('identify', "-format %wx%h \"#{header}\"").strip
    assert_match(/srgba|rgba|graya/i, Paperclip.run('identify', "-format %[channels] \"#{header}\"")) 
  ensure
    File.delete(path) if path && File.exist?(path)
  end

  test "indirizzo dell'ente solo http o https" do
    login @super
    patch '/site_setting', params: { site_setting: { owner_name: 'X', owner_url: 'javascript:alert(1)' } }
    assert_response :unprocessable_entity
    assert_nil SiteSetting.first
  end

  test "un file che non è un'immagine viene rifiutato" do
    login @super
    path = Rails.root.join('tmp', "finto-logo-#{Process.pid}.png")
    File.write(path, "<svg onload=alert(1)>")
    patch '/site_setting', params: { site_setting: { logo: Rack::Test::UploadedFile.new(path, 'image/png') } }
    assert_response :unprocessable_entity
    assert_nil SiteSetting.first
  ensure
    File.delete(path) if path && File.exist?(path)
  end

  test "modulo: campi raggruppati con suggerimenti collegati" do
    login @super
    get '/site_setting/edit'
    assert_response :success
    assert_select 'form.am-form fieldset.am-fieldset legend', 3
    assert_select 'input#site_setting_owner_name[aria-describedby="owner-name-help"]'
    assert_select 'p#owner-name-help'
    assert_select 'form [style]', 0
  end

  test "scorrimento automatico: spento in partenza, si accende con una durata da 5 a 60 secondi" do
    login @super
    get '/site_setting/edit'
    assert_select 'input[type=checkbox][name="site_setting[carousel_autoplay]"]:not([checked])'
    assert_select 'input[type=number][name="site_setting[carousel_interval]"][value="7"]'

    patch '/site_setting', params: { site_setting: { carousel_autoplay: '1', carousel_interval: '10' } }
    assert_redirected_to '/site_setting/edit'
    s = SiteSetting.instance
    assert s.carousel_autoplay
    assert_equal 10, s.carousel_interval

    ['4', '61', '7.5', ''].each do |value|
      patch '/site_setting', params: { site_setting: { carousel_interval: value } }
      assert_response :unprocessable_entity, "durata #{value.inspect}"
    end
    assert_equal 10, SiteSetting.instance.carousel_interval

    patch '/site_setting', params: { site_setting: { carousel_autoplay: '0' } }
    refute SiteSetting.instance.carousel_autoplay
  end

  test "l'admin di un gruppo non può modificare il sito pubblico" do
    login @admin
    get '/site_setting/edit'
    assert_redirected_to root_url
    patch '/site_setting', params: { site_setting: { owner_name: 'Intruso' } }
    assert_redirected_to root_url
    assert_nil SiteSetting.first
  end

  test "pagina iniziale: versione 4.0, logo di Sito pubblico al posto di quello della Regione Lombardia" do
    login @admin
    get '/'
    assert_response :success
    assert_select '.am-dash-about h3', text: /Archimista #{Regexp.escape(APP_VERSION)}/
    assert_match 'Versione 4.0', response.body
    assert_select 'img[src*="logo-lombardia"]', count: 0
    assert_select 'img[src*="/group_images/site/"]', count: 0

    reset!
    login @super
    patch '/site_setting', params: { site_setting: { owner_name: 'Ente di prova', owner_url: 'https://ente.example.invalid', logo: @logo } }
    reset!
    login @admin
    get '/'
    assert_select 'a[href="https://ente.example.invalid"] img[src*="/group_images/site/"][alt="Ente di prova"]'
  end
end
