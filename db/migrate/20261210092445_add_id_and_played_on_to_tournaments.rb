# frozen_string_literal: true

class AddIdAndPlayedOnToTournaments < ActiveRecord::Migration[8.1]
  # 大会名・シーズン番号・順位が同じで別の大会の行が、隣り合う日付のCSVにも同じCSVの中にもあるので、主キーをidにする。
  # 取り込み直すときにその日付の行を入れ替えられるよう、大会が行われた日も保存する。
  # 既存の行には日付が無いので消す。CSVから取り込み直す
  def up
    execute 'DELETE FROM tournaments'
    execute <<~SQL.squish
      ALTER TABLE tournaments
        DROP PRIMARY KEY,
        ADD COLUMN id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY FIRST,
        ADD COLUMN played_on DATE NOT NULL
    SQL
  end

  # 戻すと、大会名・シーズン番号・順位が重なる行が主キーに当たるので、行を消す
  def down
    execute 'DELETE FROM tournaments'
    execute <<~SQL.squish
      ALTER TABLE tournaments
        DROP COLUMN id,
        DROP COLUMN played_on,
        ADD PRIMARY KEY (cup_name, season_number, `rank`)
    SQL
  end
end
