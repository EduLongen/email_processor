class CreateCustomers < ActiveRecord::Migration[8.0]
  def change
    create_table :customers do |t|
      t.string :name
      t.string :email
      t.string :phone
      t.string :product_code
      t.string :source_sender
      t.string :source_subject

      t.timestamps
    end

    # Unique on non-null emails for idempotent upsert
    add_index :customers, :email, unique: true, where: "email IS NOT NULL"
  end
end
