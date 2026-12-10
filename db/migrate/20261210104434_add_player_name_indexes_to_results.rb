# frozen_string_literal: true

class AddPlayerNameIndexesToResults < ActiveRecord::Migration[8.1]
  # 選手の試合は、player1側とplayer2側を別々のクエリで引くので、それぞれの列に張る
  def change
    change_table :results, bulk: true do |t|
      t.index :player1_name
      t.index :player2_name
    end
  end
end
