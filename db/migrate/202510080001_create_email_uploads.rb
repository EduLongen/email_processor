class CreateEmailUploads < ActiveRecord::Migration[7.1]
  def change
    create_table :email_uploads do |t|
      t.string  :sender
      t.string  :subject
      t.integer :status, null: false, default: 0 # enum: { queued: 0, processing: 1, success: 2, failed: 3 }
      t.text    :error_message
      t.jsonb   :parsed_payload, null: false, default: {}
      t.string  :original_filename

      t.timestamps
    end

    add_index :email_uploads, :status
    add_index :email_uploads, :created_at
  end
end
