# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_29_120000) do
  create_table "activities", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "identifier"
    t.string "identifier_source"
    t.string "activity_en"
    t.string "activity_it"
    t.integer "parent_id"
    t.string "native", limit: 1
    t.string "grouping", limit: 1
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_activities_on_source_and_legacy_id"
  end

  create_table "anag_identifiers", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "anagraphic_id"
    t.string "identifier"
    t.string "qualifier"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["anagraphic_id"], name: "index_anag_identifiers_on_anagraphic_id"
    t.index ["db_source", "legacy_id"], name: "index_anag_identifiers_on_source_and_legacy_id"
  end

  create_table "anagraphics", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "anagraphic_type"
    t.string "name"
    t.string "surname"
    t.string "start_date_place"
    t.date "start_date"
    t.string "end_date_place"
    t.date "end_date"
    t.integer "group_id"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_anagraphics_on_source_and_legacy_id"
  end

  create_table "creator_activities", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "creator_id"
    t.text "activity", size: :medium
    t.text "note", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["creator_id"], name: "index_creator_activities_on_creator_id"
    t.index ["db_source", "legacy_id"], name: "index_creator_activities_on_source_and_legacy_id"
  end

  create_table "creator_association_types", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "inverse_type_id"
    t.string "association_type"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "creator_corporate_types", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "corporate_type"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "creator_editors", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "creator_id"
    t.text "name", size: :medium
    t.text "qualifier", size: :medium
    t.string "editing_type"
    t.date "edited_at"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["creator_id"], name: "index_creator_editors_on_creator_id"
    t.index ["db_source", "legacy_id"], name: "index_creator_editors_on_source_and_legacy_id"
  end

  create_table "creator_events", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "creator_id", null: false
    t.boolean "preferred", default: false
    t.boolean "is_valid", default: true, null: false
    t.text "start_date_place", size: :medium
    t.string "start_date_spec"
    t.date "start_date_from"
    t.date "start_date_to"
    t.string "start_date_valid"
    t.string "start_date_format"
    t.string "start_date_display"
    t.text "end_date_place", size: :medium
    t.string "end_date_spec"
    t.date "end_date_from"
    t.date "end_date_to"
    t.string "end_date_valid"
    t.string "end_date_format"
    t.string "end_date_display"
    t.string "legacy_display_date"
    t.string "order_date"
    t.text "note", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["creator_id"], name: "index_creator_events_on_creator_id"
    t.index ["db_source", "legacy_id"], name: "index_creator_events_on_source_and_legacy_id"
  end

  create_table "creator_identifiers", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "creator_id"
    t.text "identifier", size: :medium
    t.text "identifier_source", size: :medium
    t.text "note", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["creator_id"], name: "index_creator_identifiers_on_creator_id"
    t.index ["db_source", "legacy_id"], name: "index_creator_identifiers_on_source_and_legacy_id"
  end

  create_table "creator_legal_statuses", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "creator_id"
    t.string "legal_status"
    t.text "note", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["creator_id"], name: "index_creator_legal_statuses_on_creator_id"
    t.index ["db_source", "legacy_id"], name: "index_creator_legal_statuses_on_source_and_legacy_id"
  end

  create_table "creator_names", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "creator_id"
    t.boolean "preferred", default: false
    t.text "name", size: :medium
    t.text "first_name", size: :medium
    t.text "last_name", size: :medium
    t.text "note", size: :medium
    t.string "qualifier"
    t.string "patronymic"
    t.string "nickname"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["creator_id"], name: "index_creator_names_on_creator_id"
    t.index ["db_source", "legacy_id"], name: "index_creator_names_on_source_and_legacy_id"
  end

  create_table "creator_urls", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "creator_id"
    t.text "url"
    t.text "note", size: :medium
    t.integer "position"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["creator_id"], name: "index_creator_urls_on_creator_id"
    t.index ["db_source", "legacy_id"], name: "index_creator_urls_on_source_and_legacy_id"
  end

  create_table "creators", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "creator_type", limit: 1
    t.integer "creator_corporate_type_id"
    t.text "residence", size: :medium
    t.text "abstract", size: :medium
    t.text "history", size: :medium
    t.string "legal_status"
    t.text "note", size: :medium
    t.integer "created_by", default: 1
    t.integer "updated_by", default: 1
    t.integer "group_id", default: 1
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.boolean "published", default: true
    t.string "completeness", limit: 20
    t.index ["creator_corporate_type_id"], name: "index_creators_on_creator_corporate_type_id"
    t.index ["creator_type"], name: "index_creators_on_creator_type"
    t.index ["db_source", "legacy_id"], name: "index_creators_on_source_and_legacy_id"
    t.index ["group_id"], name: "index_creators_on_group_id"
  end

  create_table "custodian_buildings", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "custodian_id"
    t.string "custodian_building_type"
    t.text "name", size: :medium
    t.text "description", size: :medium
    t.string "address"
    t.string "postcode"
    t.string "city"
    t.string "state"
    t.string "country"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["custodian_id"], name: "index_custodian_buildings_on_custodian_id"
    t.index ["db_source", "legacy_id"], name: "index_custodian_buildings_on_source_and_legacy_id"
  end

  create_table "custodian_contacts", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "custodian_id"
    t.string "contact"
    t.string "contact_type"
    t.text "contact_note", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["custodian_id"], name: "index_custodian_contacts_on_custodian_id"
    t.index ["db_source", "legacy_id"], name: "index_custodian_contacts_on_source_and_legacy_id"
  end

  create_table "custodian_editors", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "custodian_id"
    t.string "name"
    t.string "qualifier"
    t.string "editing_type"
    t.date "edited_at"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["custodian_id"], name: "index_custodian_editors_on_custodian_id"
    t.index ["db_source", "legacy_id"], name: "index_custodian_editors_on_source_and_legacy_id"
  end

  create_table "custodian_identifiers", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "custodian_id"
    t.string "identifier"
    t.string "identifier_source"
    t.text "note", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["custodian_id"], name: "index_custodian_identifiers_on_custodian_id"
    t.index ["db_source", "legacy_id"], name: "index_custodian_identifiers_on_source_and_legacy_id"
  end

  create_table "custodian_names", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "custodian_id"
    t.boolean "preferred", default: false
    t.text "name", size: :medium
    t.string "qualifier"
    t.text "note", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["custodian_id"], name: "index_custodian_names_on_custodian_id"
    t.index ["db_source", "legacy_id"], name: "index_custodian_names_on_source_and_legacy_id"
  end

  create_table "custodian_owners", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "custodian_id"
    t.string "owner"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["custodian_id"], name: "index_custodian_owners_on_custodian_id"
    t.index ["db_source", "legacy_id"], name: "index_custodian_owners_on_source_and_legacy_id"
  end

  create_table "custodian_types", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "custodian_type"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "custodian_urls", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "custodian_id"
    t.string "url"
    t.text "note", size: :medium
    t.integer "position"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["custodian_id"], name: "index_custodian_urls_on_custodian_id"
    t.index ["db_source", "legacy_id"], name: "index_custodian_urls_on_source_and_legacy_id"
  end

  create_table "custodians", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "custodian_type_id"
    t.string "legal_status", limit: 2
    t.string "owner"
    t.string "contact_person"
    t.text "history", size: :medium
    t.text "administrative_structure", size: :medium
    t.text "collecting_policies", size: :medium
    t.text "holdings", size: :medium
    t.text "accessibility", size: :medium
    t.text "services", size: :medium
    t.integer "created_by", default: 1
    t.integer "updated_by", default: 1
    t.integer "group_id", default: 1
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.boolean "published", default: true
    t.string "completeness", limit: 20
    t.index ["custodian_type_id"], name: "index_custodians_on_custodian_type_id"
    t.index ["db_source", "legacy_id"], name: "index_custodians_on_source_and_legacy_id"
    t.index ["group_id"], name: "index_custodians_on_group_id"
  end

  create_table "digital_objects", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "attachable_type"
    t.integer "attachable_id"
    t.integer "position"
    t.string "title"
    t.text "description", size: :medium
    t.string "access_token"
    t.string "asset_file_name"
    t.string "asset_content_type"
    t.integer "asset_file_size"
    t.datetime "asset_updated_at", precision: nil
    t.integer "created_by"
    t.integer "updated_by"
    t.integer "group_id"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.boolean "published", default: true
    t.index ["attachable_type", "attachable_id"], name: "index_digital_objects_on_attachable_type_and_attachable_id"
    t.index ["db_source", "legacy_id"], name: "index_digital_objects_on_source_and_legacy_id"
  end

  create_table "document_form_editors", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "document_form_id"
    t.string "name"
    t.string "qualifier"
    t.string "editing_type"
    t.date "edited_at"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_document_form_editors_on_source_and_legacy_id"
    t.index ["document_form_id"], name: "index_document_form_editors_on_document_form_id"
  end

  create_table "document_forms", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "identifier_source"
    t.string "identifier"
    t.text "name", size: :medium
    t.text "description", size: :medium
    t.integer "status"
    t.text "note", size: :medium
    t.integer "created_by"
    t.integer "updated_by"
    t.integer "group_id"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.string "completeness", limit: 20
    t.index ["db_source", "legacy_id"], name: "index_document_forms_on_source_and_legacy_id"
  end

  create_table "editors", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "first_name"
    t.string "last_name"
    t.integer "created_by"
    t.integer "updated_by"
    t.integer "group_id"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_editors_on_source_and_legacy_id"
    t.index ["group_id"], name: "index_editors_on_group_id"
  end

  create_table "fe_cadastrals", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.integer "way_code"
    t.text "cadastral_municipality", size: :medium
    t.integer "municipality_code"
    t.integer "paper_code"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fe_cadastrals_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_fe_cadastrals_on_unit_id"
  end

  create_table "fe_contexts", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.integer "number"
    t.integer "sub_number"
    t.text "classification", size: :medium
    t.text "applicant", size: :medium
    t.text "request", size: :medium
    t.integer "license_number"
    t.integer "license_year"
    t.integer "protocol_number"
    t.date "license_date"
    t.integer "habitability_number"
    t.integer "habitability_year"
    t.date "habitability_date"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fe_contexts_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_fe_contexts_on_unit_id"
  end

  create_table "fe_designers", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.text "designer_name", size: :medium
    t.text "designer_role", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fe_designers_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_fe_designers_on_unit_id"
  end

  create_table "fe_fract_edil_parcels", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.integer "fract_edil_parcel_number"
    t.integer "material_portion"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fe_fract_edil_parcels_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_fe_fract_edil_parcels_on_unit_id"
  end

  create_table "fe_fract_land_parcels", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.integer "fract_land_parcel_number"
    t.integer "edil_parcel_number"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fe_fract_land_parcels_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_fe_fract_land_parcels_on_unit_id"
  end

  create_table "fe_identifications", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.text "code", size: :medium
    t.integer "file_year"
    t.text "category", size: :medium
    t.text "identification_class", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fe_identifications_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_fe_identifications_on_unit_id"
  end

  create_table "fe_land_parcels", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.text "land_parcel_number", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fe_land_parcels_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_fe_land_parcels_on_unit_id"
  end

  create_table "fe_operas", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.boolean "is_present", default: false, null: false
    t.string "status", limit: 10
    t.text "building_name", size: :medium
    t.text "building_type", size: :medium
    t.text "place_name", size: :medium
    t.text "place_type", size: :medium
    t.string "house_number"
    t.text "district", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fe_operas_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_fe_operas_on_unit_id"
  end

  create_table "fond_editors", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "fond_id"
    t.text "name", size: :medium
    t.text "qualifier", size: :medium
    t.string "editing_type"
    t.date "edited_at"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fond_editors_on_source_and_legacy_id"
    t.index ["fond_id"], name: "index_fond_editors_on_fond_id"
  end

  create_table "fond_events", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "fond_id", null: false
    t.boolean "preferred", default: false
    t.boolean "is_valid", default: true, null: false
    t.string "start_date_place"
    t.string "start_date_spec"
    t.date "start_date_from"
    t.date "start_date_to"
    t.string "start_date_valid"
    t.string "start_date_format"
    t.string "start_date_display"
    t.string "end_date_place"
    t.string "end_date_spec"
    t.date "end_date_from"
    t.date "end_date_to"
    t.string "end_date_valid"
    t.string "end_date_format"
    t.string "end_date_display"
    t.string "legacy_display_date"
    t.string "order_date"
    t.text "note", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fond_events_on_source_and_legacy_id"
    t.index ["fond_id"], name: "index_fond_events_on_fond_id"
  end

  create_table "fond_identifiers", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "fond_id"
    t.string "identifier"
    t.string "identifier_source"
    t.text "note", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fond_identifiers_on_source_and_legacy_id"
    t.index ["fond_id"], name: "index_fond_identifiers_on_fond_id"
  end

  create_table "fond_langs", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "fond_id"
    t.string "code", limit: 3
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fond_langs_on_source_and_legacy_id"
    t.index ["fond_id"], name: "index_fond_langs_on_fond_id"
  end

  create_table "fond_names", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "fond_id"
    t.text "name", size: :medium
    t.string "qualifier"
    t.text "note", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fond_names_on_source_and_legacy_id"
    t.index ["fond_id"], name: "index_fond_names_on_fond_id"
  end

  create_table "fond_owners", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "fond_id"
    t.text "owner", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fond_owners_on_source_and_legacy_id"
    t.index ["fond_id"], name: "index_fond_owners_on_fond_id"
  end

  create_table "fond_urls", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "fond_id"
    t.string "url"
    t.text "note", size: :medium
    t.integer "position"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fond_urls_on_source_and_legacy_id"
    t.index ["fond_id"], name: "index_fond_urls_on_fond_id"
  end

  create_table "fonds", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "ancestry"
    t.integer "ancestry_depth"
    t.integer "position", default: 0
    t.integer "sequence_number"
    t.boolean "trashed", default: false, null: false
    t.integer "trashed_ancestor_id"
    t.integer "units_count", default: 0, null: false
    t.text "name", size: :medium
    t.string "fond_type"
    t.float "length"
    t.text "extent", size: :medium
    t.text "abstract", size: :medium
    t.text "description", size: :medium
    t.text "history", size: :medium
    t.text "arrangement_note", size: :medium
    t.text "related_materials", size: :medium
    t.text "access_condition", size: :medium
    t.text "access_condition_note", size: :medium
    t.string "use_condition"
    t.text "use_condition_note", size: :medium
    t.string "type_materials"
    t.string "preservation"
    t.text "preservation_note", size: :medium
    t.string "description_type"
    t.text "note", size: :medium
    t.integer "created_by", default: 1
    t.integer "updated_by", default: 1
    t.integer "group_id", default: 1
    t.string "db_source"
    t.string "legacy_id"
    t.string "legacy_parent_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.boolean "published", default: true
    t.string "completeness", limit: 20
    t.index ["ancestry"], name: "index_fonds_on_ancestry"
    t.index ["db_source", "legacy_id"], name: "index_fonds_on_source_and_legacy_id"
    t.index ["db_source", "legacy_parent_id"], name: "index_fonds_on_source_and_legacy_parent_id"
    t.index ["group_id"], name: "index_fonds_on_group_id"
  end

  create_table "fsc_closes", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.date "close"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fsc_closes_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_fsc_closes_on_unit_id"
  end

  create_table "fsc_codes", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.string "code"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fsc_codes_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_fsc_codes_on_unit_id"
  end

  create_table "fsc_nationalities", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.text "nationality", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fsc_nationalities_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_fsc_nationalities_on_unit_id"
  end

  create_table "fsc_opens", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.date "open"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fsc_opens_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_fsc_opens_on_unit_id"
  end

  create_table "fsc_organizations", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.text "organization", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_fsc_organizations_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_fsc_organizations_on_unit_id"
  end

  create_table "group_images", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "related_group_id"
    t.string "type"
    t.integer "position"
    t.string "title"
    t.text "description"
    t.string "access_token"
    t.string "asset_file_name"
    t.string "asset_content_type"
    t.integer "asset_file_size"
    t.datetime "asset_updated_at", precision: nil
    t.integer "created_by"
    t.integer "updated_by"
    t.integer "group_id"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_group_images_on_source_and_legacy_id"
    t.index ["related_group_id"], name: "index_group_images_on_related_group_id_id"
  end

  create_table "groups", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.string "short_name", limit: 30
    t.text "description"
    t.string "site_caption"
    t.string "credits_link_caption"
    t.text "credits"
  end

  create_table "headings", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "heading_type"
    t.string "name"
    t.string "dates"
    t.text "qualifier", size: :medium
    t.integer "group_id", default: 1
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_headings_on_source_and_legacy_id"
  end

  create_table "iccd_authors", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.string "autn"
    t.string "autm"
    t.string "autk"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["unit_id"], name: "index_iccd_authors_on_unit_id"
  end

  create_table "iccd_damages", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.string "stcs"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "iccd_descriptions", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.string "ogtd"
    t.string "ogts"
    t.text "sgtd", size: :medium
    t.string "utf"
    t.string "uto"
    t.string "esc"
    t.string "pvc"
    t.string "ldcn"
    t.string "ldcu"
    t.string "ldcm"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_iccd_descriptions_on_db_source_and_legacy_id"
    t.index ["unit_id"], name: "index_iccd_descriptions_on_unit_id"
  end

  create_table "iccd_subjects", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.string "sgti"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_iccd_subjects_on_db_source_and_legacy_id"
    t.index ["unit_id"], name: "index_iccd_subjects_on_unit_id"
  end

  create_table "iccd_tech_specs", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.string "mtx"
    t.string "mtc"
    t.string "misu"
    t.float "misa"
    t.float "misl"
    t.string "miss"
    t.string "mtct"
    t.string "mtcm"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_iccd_tech_specs_on_db_source_and_legacy_id"
    t.index ["unit_id"], name: "index_iccd_tech_specs_on_unit_id"
  end

  create_table "iccd_terms", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "iccd_vocabulary_id"
    t.integer "position"
    t.string "term_key"
    t.string "term_value"
    t.string "term_scope"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "iccd_terms_bdm_mtcms", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "mtcm"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "iccd_terms_bdm_mtcts", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "mtct"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "iccd_terms_bdm_ogtds", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "ogtd"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "iccd_terms_oa_mtcs", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "mtc"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "iccd_terms_oa_ogtds", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "ogtd"
    t.string "ogtt"
    t.string "descr_ogtd"
    t.string "descr_ogtt"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "iccd_vocabularies", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["name"], name: "index_iccd_vocabularies_on_name"
  end

  create_table "imports", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "user_id"
    t.string "identifier"
    t.string "data_file_name"
    t.integer "group_id"
    t.boolean "deletable", default: true
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.string "importable_type"
    t.integer "importable_id"
  end

  create_table "institution_editors", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "institution_id"
    t.string "name"
    t.string "qualifier"
    t.string "editing_type"
    t.date "edited_at"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_institution_editors_on_source_and_legacy_id"
    t.index ["institution_id"], name: "index_institution_editors_on_institution_id"
  end

  create_table "institutions", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "identifier"
    t.string "identifier_source"
    t.text "name", size: :medium
    t.text "description", size: :medium
    t.integer "status"
    t.text "note", size: :medium
    t.integer "created_by"
    t.integer "updated_by"
    t.integer "group_id"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.string "completeness", limit: 20
    t.index ["db_source", "legacy_id"], name: "index_institutions_on_source_and_legacy_id"
  end

  create_table "langs", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "code", limit: 3
    t.string "code3t", limit: 3
    t.string "code2", limit: 2
    t.string "en_name"
    t.string "fr_name"
    t.string "it_name"
    t.boolean "active"
    t.integer "position"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "personal_fscs", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.string "code"
    t.date "fsc_opened_at"
    t.date "fsc_closed_at"
    t.string "nationality"
    t.string "organization"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_personal_fscs_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_personal_fscs_on_unit_id"
  end

  create_table "places", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "record_type", limit: 2
    t.string "name", limit: 200
    t.string "qualifier", limit: 100
    t.text "ancestry_string", size: :medium
    t.string "ancestry"
    t.integer "ancestry_depth"
    t.string "display_name"
  end

  create_table "project_managers", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "project_id"
    t.string "qualifier"
    t.string "name"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_project_managers_on_source_and_legacy_id"
    t.index ["project_id"], name: "index_project_managers_on_project_id"
  end

  create_table "project_stakeholders", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "project_id"
    t.string "qualifier"
    t.string "name"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_project_stakeholders_on_source_and_legacy_id"
    t.index ["project_id"], name: "index_project_stakeholders_on_project_id"
  end

  create_table "project_urls", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "project_id"
    t.string "url"
    t.text "note", size: :medium
    t.integer "position"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_project_urls_on_source_and_legacy_id"
    t.index ["project_id"], name: "index_project_urls_on_project_id"
  end

  create_table "projects", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "project_type"
    t.text "name", size: :medium
    t.integer "start_year"
    t.integer "end_year"
    t.string "status"
    t.text "description", size: :medium
    t.text "note", size: :medium
    t.integer "created_by", default: 1
    t.integer "updated_by", default: 1
    t.integer "group_id", default: 1
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.boolean "published", default: true
    t.string "completeness", limit: 20
    t.index ["db_source", "legacy_id"], name: "index_projects_on_source_and_legacy_id"
    t.index ["group_id"], name: "index_projects_on_group_id"
  end

  create_table "record_changes", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "item_type", limit: 40, null: false
    t.integer "item_id", null: false
    t.string "item_label"
    t.string "part_type", limit: 40
    t.string "part_label"
    t.string "event", limit: 20, null: false
    t.string "note"
    t.text "details", size: :medium
    t.integer "user_id"
    t.string "user_name"
    t.integer "group_id"
    t.string "request_id", limit: 40
    t.datetime "created_at", null: false
    t.index ["created_at"], name: "index_record_changes_on_created_at"
    t.index ["group_id", "id"], name: "index_record_changes_on_group_id_and_id"
    t.index ["item_type", "item_id", "id"], name: "index_record_changes_on_item_type_and_item_id_and_id"
  end

  create_table "rel_creator_creators", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "creator_id"
    t.integer "related_creator_id"
    t.integer "creator_association_type_id", default: 1
    t.string "legacy_qualifier"
    t.string "db_source"
    t.string "legacy_creator_id"
    t.string "legacy_related_creator_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["creator_id"], name: "index_rel_creator_creators_on_creator_id"
    t.index ["db_source", "legacy_creator_id"], name: "index_rel_creator_creators_on_source_and_legacy_creator_id"
    t.index ["related_creator_id"], name: "index_rel_creator_creators_on_related_creator_id"
  end

  create_table "rel_creator_fonds", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "creator_id"
    t.integer "fond_id"
    t.string "db_source"
    t.string "legacy_creator_id"
    t.string "legacy_fond_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["creator_id"], name: "index_rel_creator_fonds_on_creator_id"
    t.index ["db_source", "legacy_creator_id"], name: "index_rel_creator_fonds_on_source_and_legacy_creator_id"
    t.index ["db_source", "legacy_fond_id"], name: "index_rel_creator_fonds_on_source_and_legacy_fond_id"
    t.index ["fond_id"], name: "index_rel_creator_fonds_on_fond_id"
  end

  create_table "rel_creator_institutions", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "creator_id"
    t.integer "institution_id"
    t.string "db_source"
    t.string "legacy_creator_id"
    t.string "legacy_institution_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["creator_id"], name: "index_rel_creator_institutions_on_creator_id"
    t.index ["db_source", "legacy_creator_id"], name: "index_rel_creator_institutions_on_source_and_legacy_creator_id"
    t.index ["institution_id"], name: "index_rel_creator_institutions_on_institution_id"
  end

  create_table "rel_creator_sources", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "creator_id"
    t.integer "source_id"
    t.string "pages"
    t.string "db_source"
    t.string "legacy_creator_id"
    t.string "legacy_source_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["creator_id"], name: "index_rel_creator_sources_on_creator_id"
    t.index ["db_source", "legacy_creator_id"], name: "index_rel_creator_sources_on_source_and_legacy_creator_id"
    t.index ["db_source", "legacy_source_id"], name: "index_rel_creator_sources_on_source_and_legacy_source_id"
    t.index ["source_id"], name: "index_rel_creator_sources_on_source_id"
  end

  create_table "rel_custodian_fonds", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "custodian_id"
    t.integer "fond_id"
    t.string "db_source"
    t.string "legacy_custodian_id"
    t.string "legacy_fond_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["custodian_id"], name: "index_rel_custodian_fonds_on_custodian_id"
    t.index ["db_source", "legacy_custodian_id"], name: "index_rel_custodian_fonds_on_source_and_legacy_custodian_id"
    t.index ["db_source", "legacy_fond_id"], name: "index_rel_custodian_fonds_on_source_and_legacy_fond_id"
    t.index ["fond_id"], name: "index_rel_custodian_fonds_on_fond_id"
  end

  create_table "rel_custodian_sources", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "custodian_id"
    t.integer "source_id"
    t.string "pages"
    t.string "db_source"
    t.string "legacy_custodian_id"
    t.string "legacy_source_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["custodian_id"], name: "index_rel_custodian_sources_on_custodian_id"
    t.index ["db_source", "legacy_custodian_id"], name: "index_rel_custodian_sources_on_source_and_legacy_custodian_id"
    t.index ["db_source", "legacy_source_id"], name: "index_rel_custodian_sources_on_source_and_legacy_source_id"
    t.index ["source_id"], name: "index_rel_custodian_sources_on_source_id"
  end

  create_table "rel_fond_document_forms", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "fond_id"
    t.integer "document_form_id"
    t.string "db_source"
    t.string "legacy_fond_id"
    t.string "legacy_document_form_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_fond_id"], name: "index_rel_fond_document_forms_on_source_and_legacy_fond_id"
    t.index ["document_form_id"], name: "index_rel_fond_document_forms_on_document_form_id"
    t.index ["fond_id"], name: "index_rel_fond_document_forms_on_fond_id"
  end

  create_table "rel_fond_headings", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "fond_id"
    t.integer "heading_id"
    t.string "db_source"
    t.string "legacy_fond_id"
    t.string "legacy_heading_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_fond_id"], name: "index_rel_fond_headings_on_source_and_legacy_fond_id"
    t.index ["db_source", "legacy_heading_id"], name: "index_rel_fond_headings_on_source_and_legacy_heading_id"
    t.index ["fond_id"], name: "index_rel_fond_headings_on_fond_id"
    t.index ["heading_id"], name: "index_rel_fond_headings_on_heading_id"
  end

  create_table "rel_fond_sources", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "fond_id"
    t.integer "source_id"
    t.string "pages"
    t.string "db_source"
    t.string "legacy_fond_id"
    t.string "legacy_source_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_fond_id"], name: "index_rel_fond_sources_on_source_and_legacy_fond_id"
    t.index ["db_source", "legacy_source_id"], name: "index_rel_fond_sources_on_source_and_legacy_source_id"
    t.index ["fond_id"], name: "index_rel_fond_sources_on_fond_id"
    t.index ["source_id"], name: "index_rel_fond_sources_on_source_id"
  end

  create_table "rel_project_fonds", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "project_id"
    t.integer "fond_id"
    t.string "db_source"
    t.string "legacy_project_id"
    t.string "legacy_fond_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_fond_id"], name: "index_rel_project_fonds_on_source_and_legacy_fond_id"
    t.index ["db_source", "legacy_project_id"], name: "index_rel_project_fonds_on_source_and_legacy_project_id"
    t.index ["fond_id"], name: "index_rel_project_fonds_on_fond_id"
    t.index ["project_id"], name: "index_rel_project_fonds_on_project_id"
  end

  create_table "rel_unit_anagraphics", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.integer "anagraphic_id"
    t.string "db_source"
    t.string "legacy_unit_id"
    t.string "legacy_anagraphic_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["anagraphic_id"], name: "index_rel_unit_anagraphics_on_anagraphic_id"
    t.index ["db_source", "legacy_anagraphic_id"], name: "index_rel_unit_anagraphics_on_source_and_legacy_anagraphic_id"
    t.index ["db_source", "legacy_unit_id"], name: "index_rel_unit_anagraphics_on_source_and_legacy_unit_id"
    t.index ["unit_id"], name: "index_rel_unit_anagraphics_on_unit_id"
  end

  create_table "rel_unit_headings", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.integer "heading_id"
    t.string "db_source"
    t.string "legacy_unit_id"
    t.string "legacy_heading_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_heading_id"], name: "index_rel_unit_headings_on_source_and_legacy_heading_id"
    t.index ["db_source", "legacy_unit_id"], name: "index_rel_unit_headings_on_source_and_legacy_unit_id"
    t.index ["heading_id"], name: "index_rel_unit_headings_on_heading_id"
    t.index ["unit_id"], name: "index_rel_unit_headings_on_unit_id"
  end

  create_table "rel_unit_sources", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.integer "source_id"
    t.string "pages"
    t.string "db_source"
    t.string "legacy_unit_id"
    t.string "legacy_source_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_source_id"], name: "index_rel_unit_sources_on_source_and_legacy_source_id"
    t.index ["db_source", "legacy_unit_id"], name: "index_rel_unit_sources_on_source_and_legacy_unit_id"
    t.index ["source_id"], name: "index_rel_unit_sources_on_source_id"
    t.index ["unit_id"], name: "index_rel_unit_sources_on_unit_id"
  end

  create_table "rel_user_groups", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "user_id"
    t.integer "group_id"
    t.string "role"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.integer "created_by", default: 1
    t.integer "updated_by", default: 1
    t.index ["group_id"], name: "index_rel_user_groups_on_group_id"
    t.index ["user_id"], name: "index_rel_user_groups_on_user_id"
  end

  create_table "sc2_attribution_reasons", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "sc2_author_id"
    t.string "autm", limit: 250
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_sc2_attribution_reasons_on_db_source_and_legacy_id"
    t.index ["sc2_author_id"], name: "index_sc2_attribution_reasons_on_sc2_author_id"
  end

  create_table "sc2_authors", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.string "autr", limit: 50
    t.text "autn", size: :medium
    t.string "auta", limit: 100
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.integer "legacy_current_id"
    t.index ["db_source", "legacy_current_id"], name: "index_sc2_authors_on_db_source_and_legacy_current_id"
    t.index ["db_source", "legacy_id"], name: "index_sc2_authors_on_db_source_and_legacy_id"
    t.index ["unit_id"], name: "index_sc2_authors_on_unit_id"
  end

  create_table "sc2_commission_names", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "sc2_commission_id"
    t.text "cmmn", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_sc2_commission_names_on_db_source_and_legacy_id"
    t.index ["sc2_commission_id"], name: "index_sc2_commission_names_on_sc2_commission_id"
  end

  create_table "sc2_commissions", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.text "cmmc", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.integer "legacy_current_id"
    t.index ["db_source", "legacy_current_id"], name: "index_sc2_commissions_on_db_source_and_legacy_current_id"
    t.index ["db_source", "legacy_id"], name: "index_sc2_commissions_on_db_source_and_legacy_id"
    t.index ["unit_id"], name: "index_sc2_commissions_on_unit_id"
  end

  create_table "sc2_scales", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.string "sca", limit: 100
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_sc2_scales_on_db_source_and_legacy_id"
    t.index ["unit_id"], name: "index_sc2_scales_on_unit_id"
  end

  create_table "sc2_techniques", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.string "mtct", limit: 250
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_sc2_techniques_on_db_source_and_legacy_id"
    t.index ["unit_id"], name: "index_sc2_techniques_on_unit_id"
  end

  create_table "sc2_terms", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "sc2_vocabulary_id"
    t.integer "position"
    t.string "term_key"
    t.string "term_value"
    t.string "term_scope"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["sc2_vocabulary_id"], name: "index_sc2_terms_on_sc2_vocabulary_id"
  end

  create_table "sc2_textual_elements", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.text "isri", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_sc2_textual_elements_on_db_source_and_legacy_id"
    t.index ["unit_id"], name: "index_sc2_textual_elements_on_unit_id"
  end

  create_table "sc2_visual_elements", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.text "stmd", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_sc2_visual_elements_on_db_source_and_legacy_id"
    t.index ["unit_id"], name: "index_sc2_visual_elements_on_unit_id"
  end

  create_table "sc2_vocabularies", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["name"], name: "index_sc2_vocabularies_on_name"
  end

  create_table "sc2s", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.text "sgti", size: :medium
    t.text "cmmr", size: :medium
    t.text "lrc", size: :medium
    t.string "lrd", limit: 50
    t.string "mtce", limit: 250
    t.string "sdtt", limit: 50
    t.string "sdts", limit: 50
    t.string "dpgf", limit: 100
    t.float "misa"
    t.float "misl"
    t.string "ort", limit: 50
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_sc2s_on_db_source_and_legacy_id"
    t.index ["unit_id"], name: "index_sc2s_on_unit_id"
  end

  create_table "site_settings", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "owner_name", limit: 150
    t.string "owner_url"
    t.string "tagline", limit: 150
    t.string "access_token"
    t.string "logo_file_name"
    t.string "logo_content_type"
    t.integer "logo_file_size"
    t.datetime "logo_updated_at", precision: nil
    t.integer "updated_by"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "carousel_autoplay", default: false, null: false
    t.integer "carousel_interval", default: 7, null: false
  end

  create_table "source_types", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "code"
    t.string "source_type"
    t.integer "parent_code"
    t.integer "position"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
  end

  create_table "source_urls", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "source_id"
    t.text "url"
    t.text "note", size: :medium
    t.integer "position"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_source_urls_on_source_and_legacy_id"
    t.index ["source_id"], name: "index_source_urls_on_source_id"
  end

  create_table "sources", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.boolean "use_legacy", default: false
    t.integer "source_type_code"
    t.integer "source_subtype_code"
    t.text "short_title", size: :medium
    t.text "author", size: :medium
    t.text "title", size: :medium
    t.text "editor", size: :medium
    t.text "publisher", size: :medium
    t.text "place", size: :medium
    t.integer "year", default: 0
    t.text "date_string", size: :tiny
    t.text "related_item", size: :medium
    t.text "related_item_specs", size: :medium
    t.text "abstract", size: :medium
    t.string "identifier"
    t.boolean "finding_aid_published"
    t.boolean "finding_aid_valid"
    t.integer "created_by"
    t.integer "updated_by"
    t.integer "group_id"
    t.string "db_source"
    t.string "legacy_id"
    t.string "legacy_table"
    t.text "legacy_description", size: :medium
    t.text "legacy_authors", size: :medium
    t.string "x_periodical"
    t.string "x_issue"
    t.string "x_volume"
    t.string "x_pages"
    t.string "x_book_title"
    t.string "x_institution"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.string "completeness", limit: 20
    t.index ["db_source", "legacy_id"], name: "index_sources_on_source_and_legacy_id"
    t.index ["source_subtype_code"], name: "index_sources_on_source_subtype_code"
    t.index ["source_type_code"], name: "index_sources_on_source_type_code"
  end

  create_table "terms", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "vocabulary_id"
    t.integer "position"
    t.string "term_key"
    t.string "term_value"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["vocabulary_id"], name: "index_terms_on_vocabulary_id"
  end

  create_table "tmp_ordered_nodes", id: false, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "node_id"
    t.integer "rank"
    t.index ["node_id"], name: "index_tmp_ordered_nodes_on_node_id"
  end

  create_table "unit_damages", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.string "code"
    t.string "note"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_unit_damages_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_unit_damages_on_unit_id"
  end

  create_table "unit_editors", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.text "name", size: :medium
    t.text "qualifier", size: :medium
    t.string "editing_type"
    t.date "edited_at"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_unit_editors_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_unit_editors_on_unit_id"
  end

  create_table "unit_events", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id", null: false
    t.boolean "preferred", default: false
    t.boolean "is_valid", default: true, null: false
    t.string "start_date_place"
    t.string "start_date_spec"
    t.date "start_date_from"
    t.date "start_date_to"
    t.string "start_date_valid"
    t.string "start_date_format"
    t.string "start_date_display"
    t.string "end_date_place"
    t.string "end_date_spec"
    t.date "end_date_from"
    t.date "end_date_to"
    t.string "end_date_valid"
    t.string "end_date_format"
    t.string "end_date_display"
    t.string "legacy_display_date"
    t.string "order_date"
    t.text "note", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_unit_events_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_unit_events_on_unit_id"
  end

  create_table "unit_identifiers", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.text "identifier", size: :medium
    t.text "identifier_source", size: :medium
    t.text "note", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_unit_identifiers_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_unit_identifiers_on_unit_id"
  end

  create_table "unit_langs", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.string "code"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_unit_langs_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_unit_langs_on_unit_id"
  end

  create_table "unit_other_reference_numbers", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.text "other_reference_number", size: :medium
    t.text "qualifier", size: :medium
    t.text "note", size: :medium
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_unit_other_reference_numbers_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_unit_other_reference_numbers_on_unit_id"
  end

  create_table "unit_reorders", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "root_fond_id", null: false
    t.integer "fond_id", null: false
    t.integer "user_id"
    t.string "description"
    t.integer "units_count", default: 0, null: false
    t.text "snapshot", size: :medium
    t.datetime "undone_at"
    t.datetime "created_at", null: false
    t.index ["root_fond_id", "id"], name: "index_unit_reorders_on_root_fond_id_and_id"
  end

  create_table "unit_urls", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "unit_id"
    t.text "url"
    t.text "note", size: :medium
    t.integer "position"
    t.string "db_source"
    t.string "legacy_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["db_source", "legacy_id"], name: "index_unit_urls_on_source_and_legacy_id"
    t.index ["unit_id"], name: "index_unit_urls_on_unit_id"
  end

  create_table "units", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.integer "fond_id"
    t.integer "root_fond_id"
    t.integer "position", default: 0
    t.integer "sequence_number"
    t.string "ancestry"
    t.integer "ancestry_depth"
    t.string "tsk", limit: 5
    t.text "reference_number", size: :medium
    t.integer "tmp_reference_number"
    t.text "tmp_reference_string", size: :medium
    t.text "title", size: :medium
    t.boolean "given_title"
    t.integer "folder_number"
    t.integer "file_number"
    t.string "sort_letter"
    t.integer "sort_number"
    t.string "unit_type"
    t.string "medium"
    t.text "content", size: :medium
    t.text "arrangement_note", size: :medium
    t.text "related_materials", size: :medium
    t.string "physical_type"
    t.text "physical_description", size: :medium
    t.text "physical_container_type", size: :medium
    t.text "physical_container_title", size: :medium
    t.text "physical_container_number", size: :medium
    t.string "preservation"
    t.text "preservation_note", size: :medium
    t.text "restoration", size: :medium
    t.string "access_condition"
    t.text "access_condition_note", size: :medium
    t.string "use_condition"
    t.text "use_condition_note", size: :medium
    t.text "note", size: :medium
    t.integer "created_by"
    t.integer "updated_by"
    t.string "db_source"
    t.string "legacy_id"
    t.integer "legacy_position"
    t.string "legacy_sequence_number"
    t.string "legacy_parent_unit_id"
    t.string "legacy_parent_fond_id"
    t.string "legacy_root_fond_id"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.string "sc2_tsk", limit: 10
    t.text "extent", size: :medium
    t.boolean "published", default: true
    t.string "file_type"
    t.text "fsc_name", size: :medium
    t.text "fsc_surname", size: :medium
    t.string "completeness", limit: 20
    t.index ["ancestry"], name: "index_units_on_ancestry"
    t.index ["db_source", "legacy_id"], name: "index_units_on_source_and_legacy_id"
    t.index ["db_source", "legacy_parent_fond_id"], name: "index_units_on_source_and_legacy_parent_fond_id"
    t.index ["db_source", "legacy_parent_unit_id"], name: "index_units_on_source_and_legacy_parent_unit_id"
    t.index ["db_source", "legacy_root_fond_id"], name: "index_units_on_source_and_legacy_root_fond_id"
    t.index ["fond_id"], name: "index_units_on_fond_id"
    t.index ["root_fond_id"], name: "index_units_on_root_fond_id"
  end

  create_table "users", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.string "email", default: "", null: false
    t.string "username"
    t.string "first_name"
    t.string "last_name"
    t.string "qualifier"
    t.string "encrypted_password", limit: 128, default: "", null: false
    t.string "password_salt", default: "", null: false
    t.string "remember_token"
    t.datetime "remember_created_at", precision: nil
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.integer "failed_attempts", default: 0, null: false
    t.datetime "locked_at", precision: nil
  end

  create_table "vocabularies", id: :integer, charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", precision: nil
    t.datetime "updated_at", precision: nil
    t.index ["name"], name: "index_vocabularies_on_name"
  end
end
