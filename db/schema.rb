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

ActiveRecord::Schema[8.1].define(version: 2026_05_26_141944) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "code_reviews", force: :cascade do |t|
    t.jsonb "analysis_result", default: {}
    t.string "commit_sha", null: false
    t.datetime "created_at", null: false
    t.integer "pr_number", null: false
    t.string "repo_full_name", null: false
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.index ["pr_number"], name: "index_code_reviews_on_pr_number"
    t.index ["repo_full_name"], name: "index_code_reviews_on_repo_full_name"
  end
end
