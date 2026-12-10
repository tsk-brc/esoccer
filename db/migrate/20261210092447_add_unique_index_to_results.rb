# frozen_string_literal: true

class AddUniqueIndexToResults < ActiveRecord::Migration[8.1]
  # 同じ試合の行がすでに2つ以上あると失敗する。そのときは重複した行を消してから実行し直す
  def change
    add_index :results, %i[match_date player1_name player2_name], unique: true
  end
end
