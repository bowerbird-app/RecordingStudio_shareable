class CreatePressKitsAndPressCoverages < ActiveRecord::Migration[8.1]
  def change
    create_table :press_kits, id: :uuid do |t|
      t.string :name
      t.string :handle

      t.timestamps
    end

    create_table :press_coverages, id: :uuid do |t|
      t.string :title
      t.string :outlet
      t.string :quote
      t.boolean :printable, default: true, null: false

      t.timestamps
    end
  end
end
