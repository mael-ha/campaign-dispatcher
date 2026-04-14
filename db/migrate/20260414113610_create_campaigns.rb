class CreateCampaigns < ActiveRecord::Migration[7.2]
  def change
    create_table :campaigns do |t|
      t.string :title, null: false
      t.integer :status, null: false, default: 0
      t.integer :sent_count, null: false, default: 0
      t.integer :failed_count, null: false, default: 0
      t.integer :total_count, null: false, default: 0
      t.datetime :dispatched_at
      t.datetime :completed_at

      t.timestamps
    end
  end
end
