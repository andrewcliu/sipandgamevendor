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

ActiveRecord::Schema[7.2].define(version: 2027_01_01_234737) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "attendee_rewards", force: :cascade do |t|
    t.bigint "attendee_id", null: false
    t.string "reward_type", default: "raffle", null: false
    t.string "title", null: false
    t.text "message"
    t.string "pickup_details"
    t.string "status", default: "pending", null: false
    t.datetime "claimed_at"
    t.datetime "expires_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "picked_up_at"
    t.index ["attendee_id", "status"], name: "index_attendee_rewards_on_attendee_id_and_status"
    t.index ["attendee_id"], name: "index_attendee_rewards_on_attendee_id"
    t.index ["expires_at"], name: "index_attendee_rewards_on_expires_at"
    t.index ["picked_up_at"], name: "index_attendee_rewards_on_picked_up_at"
  end

  create_table "attendees", force: :cascade do |t|
    t.string "username", null: false
    t.string "ig_handle"
    t.string "email"
    t.string "pin_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower(btrim((ig_handle)::text, '@'::text))", name: "index_attendees_on_normalized_ig_handle", unique: true, where: "((ig_handle IS NOT NULL) AND (btrim((ig_handle)::text) <> ''::text))"
    t.index ["email"], name: "index_attendees_on_email", unique: true, where: "((email IS NOT NULL) AND ((email)::text <> ''::text))"
    t.index ["ig_handle"], name: "index_attendees_on_ig_handle", unique: true, where: "((ig_handle IS NOT NULL) AND ((ig_handle)::text <> ''::text))"
    t.index ["username"], name: "index_attendees_on_username", unique: true
  end

  create_table "check_ins", force: :cascade do |t|
    t.bigint "attendee_id", null: false
    t.bigint "event_id", null: false
    t.datetime "checked_in_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["attendee_id", "event_id"], name: "index_check_ins_on_attendee_id_and_event_id", unique: true
    t.index ["attendee_id"], name: "index_check_ins_on_attendee_id"
    t.index ["event_id"], name: "index_check_ins_on_event_id"
  end

  create_table "event_infos", force: :cascade do |t|
    t.bigint "event_id", null: false
    t.time "setup_time"
    t.time "clean_up_time"
    t.text "description"
    t.text "load_in_instructions"
    t.string "contact_name"
    t.string "contact_phone"
    t.string "contact_email"
    t.string "contact_ig_handle"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id"], name: "index_event_infos_on_event_id", unique: true
  end

  create_table "events", force: :cascade do |t|
    t.date "date"
    t.string "title"
    t.string "location"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "notes"
    t.string "checkin_code"
    t.boolean "show_vendors", default: false, null: false
    t.integer "max_vendors"
    t.boolean "allow_vendor_signup", default: false, null: false
    t.boolean "show_to_non_admins", default: false, null: false
    t.time "start_time"
    t.time "end_time"
    t.string "address"
    t.decimal "base_price", precision: 8, scale: 2
    t.bigint "floor_map_id"
    t.boolean "enable_floor_map", default: false, null: false
    t.index ["checkin_code"], name: "index_events_on_checkin_code", unique: true
    t.index ["floor_map_id"], name: "index_events_on_floor_map_id"
  end

  create_table "floor_maps", force: :cascade do |t|
    t.string "name", null: false
    t.string "location"
    t.integer "width_px"
    t.integer "height_px"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "floor_tables", force: :cascade do |t|
    t.bigint "floor_map_id", null: false
    t.string "label", null: false
    t.decimal "x_pct", precision: 6, scale: 3, null: false
    t.decimal "y_pct", precision: 6, scale: 3, null: false
    t.decimal "width_pct", precision: 6, scale: 3
    t.decimal "height_pct", precision: 6, scale: 3
    t.decimal "price_override", precision: 8, scale: 2
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "orientation", default: "vertical", null: false
    t.index ["floor_map_id"], name: "index_floor_tables_on_floor_map_id"
  end

  create_table "marketplace_requests", force: :cascade do |t|
    t.bigint "attendee_id"
    t.string "request_type", null: false
    t.string "game", null: false
    t.string "title", null: false
    t.text "details"
    t.decimal "budget_or_ask", precision: 10, scale: 2
    t.string "area"
    t.string "status", default: "open", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "vendor_id"
    t.string "url_1"
    t.string "url_2"
    t.index ["attendee_id"], name: "index_marketplace_requests_on_attendee_id"
    t.index ["game"], name: "index_marketplace_requests_on_game"
    t.index ["request_type"], name: "index_marketplace_requests_on_request_type"
    t.index ["status", "expires_at"], name: "index_marketplace_requests_on_status_and_expires_at"
    t.index ["vendor_id"], name: "index_marketplace_requests_on_vendor_id"
  end

  create_table "qr_redirects", force: :cascade do |t|
    t.string "slug", null: false
    t.string "target_url", null: false
    t.integer "scan_count", default: 0, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_qr_redirects_on_slug", unique: true
  end

  create_table "sponsors", force: :cascade do |t|
    t.string "company_name"
    t.string "representative_name"
    t.string "email"
    t.text "message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "table_assignments", force: :cascade do |t|
    t.bigint "event_id", null: false
    t.bigint "floor_table_id", null: false
    t.bigint "vendor_id"
    t.string "status", default: "available", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id", "floor_table_id"], name: "index_table_assignments_on_event_id_and_floor_table_id", unique: true
    t.index ["event_id"], name: "index_table_assignments_on_event_id"
    t.index ["floor_table_id"], name: "index_table_assignments_on_floor_table_id"
    t.index ["vendor_id"], name: "index_table_assignments_on_vendor_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email"
    t.string "password_digest"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "admin", default: false, null: false
  end

  create_table "vendors", force: :cascade do |t|
    t.string "name"
    t.string "ig_handle"
    t.integer "total_tables"
    t.text "notes"
    t.bigint "event_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "price"
    t.boolean "received_payment"
    t.decimal "deposit_paid", precision: 8, scale: 2, default: "0.0"
    t.string "pin_digest"
    t.string "card_games"
    t.string "website_url"
    t.string "facebook_url"
    t.string "tiktok_handle"
    t.string "public_email"
    t.string "public_phone"
    t.boolean "show_on_directory", default: false, null: false
    t.decimal "override_rate", precision: 8, scale: 2
    t.index ["event_id", "ig_handle"], name: "index_vendors_on_event_id_and_ig_handle", unique: true
    t.index ["event_id"], name: "index_vendors_on_event_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "attendee_rewards", "attendees"
  add_foreign_key "check_ins", "attendees"
  add_foreign_key "check_ins", "events"
  add_foreign_key "event_infos", "events"
  add_foreign_key "events", "floor_maps"
  add_foreign_key "floor_tables", "floor_maps"
  add_foreign_key "marketplace_requests", "attendees"
  add_foreign_key "marketplace_requests", "vendors"
  add_foreign_key "table_assignments", "events"
  add_foreign_key "table_assignments", "floor_tables"
  add_foreign_key "table_assignments", "vendors"
  add_foreign_key "vendors", "events"
end
