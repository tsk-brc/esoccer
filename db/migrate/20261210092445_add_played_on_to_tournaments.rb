# frozen_string_literal: true

class AddPlayedOnToTournaments < ActiveRecord::Migration[8.1]
  # 隣り合う日付のCSVに、大会名・シーズン番号・順位が同じで別の大会の行があるため、大会が行われた日を主キーに入れる。
  # 既存の行には日付が無いので消す。CSVから取り込み直す
  def up
    execute 'DELETE FROM tournaments'
    execute <<~SQL.squish
      ALTER TABLE tournaments
        ADD COLUMN played_on DATE NOT NULL,
        DROP PRIMARY KEY,
        ADD PRIMARY KEY (played_on, cup_name, season_number, `rank`)
    SQL
  end

  # 日付を主キーから外すと、日付だけが違う行が重複するので、戻すときも行を消す
  def down
    execute 'DELETE FROM tournaments'
    execute <<~SQL.squish
      ALTER TABLE tournaments
        DROP PRIMARY KEY,
        ADD PRIMARY KEY (cup_name, season_number, `rank`),
        DROP COLUMN played_on
    SQL
  end
end
