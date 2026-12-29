require 'test_helper'

# Riordino ed eliminazione multipla di oggetti digitali e immagini dei gruppi: solo POST con il token
class DigitalObjectsActionsTest < ActionDispatch::IntegrationTest
  setup do
    @group = create_group('Gruppo A')
    @unit  = create_unit(create_fond(@group, 'Fondo A'), 'Unità')
    @ids   = [1, 2, 3].map { |position| digital_object(position) }
    login create_user('autore_a', @group => 'author')
  end

  def digital_object(position)
    DigitalObject.insert!({ attachable_type: 'Unit', attachable_id: @unit.id, position: position, asset_file_name: "img_#{position}.jpg",
                            asset_content_type: 'image/jpeg', asset_file_size: 1, access_token: SecureRandom.hex, group_id: @group.id,
                            created_at: Time.current, updated_at: Time.current })
    DigitalObject.order(:id).last.id
  end

  test "un link non riordina e non elimina" do
    %w[digital_objects group_images].product(%w[sort bulk_destroy]).each do |controller, action|
      assert_raises(ActionController::RoutingError, "GET /#{controller}/#{action}") do
        Rails.application.routes.recognize_path("/#{controller}/#{action}", method: :get)
      end
      assert_equal action, Rails.application.routes.recognize_path("/#{controller}/#{action}", method: :post)[:action]
    end
  end

  test "riordino ed eliminazione multipla" do
    post '/digital_objects/sort', params: { list: @ids.reverse }
    assert_response :success
    assert_equal @ids.reverse, DigitalObject.order(:position).pluck(:id)

    post '/digital_objects/bulk_destroy', params: { digital_object_ids: @ids.first(2) }
    assert_response :success
    assert_equal [@ids.last], DigitalObject.pluck(:id)
  end

  test "senza il token la richiesta è rifiutata" do
    original = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    begin
      post '/digital_objects/bulk_destroy', params: { digital_object_ids: @ids }
      refute_equal 200, response.status
    rescue ActionController::InvalidAuthenticityToken
      nil
    end
    assert_equal 3, DigitalObject.count
  ensure
    ActionController::Base.allow_forgery_protection = original
  end

  test "non si toccano gli oggetti di un altro gruppo" do
    reset!
    login create_user('autore_b', create_group('Gruppo B') => 'author')
    post '/digital_objects/bulk_destroy', params: { digital_object_ids: @ids }
    post '/digital_objects/sort', params: { list: @ids.reverse }
    assert_equal @ids, DigitalObject.order(:position).pluck(:id)
  end
end
