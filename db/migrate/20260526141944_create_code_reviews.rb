class CreateCodeReviews < ActiveRecord::Migration[8.1]
  def change
    create_table :code_reviews do |t|
      t.string :repo_full_name, null: false
      t.integer :pr_number, null: false
      t.string :commit_sha, null: false
      t.string :status, null: false, default: "pending"
      t.jsonb :analysis_result, default: {}

      t.timestamps
    end

    add_index :code_reviews, :repo_full_name
    add_index :code_reviews, :pr_number
  end
end
