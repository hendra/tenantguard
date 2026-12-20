# frozen_string_literal: true
class CreateDemoTables < ActiveRecord::Migration[8.0]
  def change
    create_table :organizations do |t|
      t.string :name, null: false
      t.timestamps
    end

    create_table :users do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :email, null: false
      t.timestamps
    end

    create_table :projects do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :name, null: false
      t.timestamps
    end

    create_table :documents do |t|
      t.references :organization, null: false, foreign_key: true
      t.references :project, null: true, foreign_key: true
      t.string :title, null: false
      t.timestamps
    end
  end
end
