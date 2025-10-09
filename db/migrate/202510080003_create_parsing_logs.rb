class CreateParsingLogs < ActiveRecord::Migration[8.0]
  def change
    create_table :parsing_logs do |t|
      t.references :email_upload, null: false, foreign_key: true
      t.integer :status, null: false, default: 0 # enum: { success: 0, failure: 1 }
      t.jsonb :extracted_data, null: false, default: {}
      t.text :error_details
      t.string :processed_by
      t.string :filename
      t.datetime :processed_at, null: false, default: -> { "CURRENT_TIMESTAMP" }

      t.timestamps
    end

    add_index :parsing_logs, :processed_at
    add_index :parsing_logs, :status
  end
end
