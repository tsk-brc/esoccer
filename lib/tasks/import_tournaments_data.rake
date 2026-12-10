# frozen_string_literal: true

require 'csv'

namespace :import do
  task tournaments_data: :environment do
    puts 'データを取り込む日付を指定してください(例:20220101)'
    target_date = $stdin.gets.to_s.strip
    played_on = Date.strptime(target_date, '%Y%m%d')
    path = Rails.root.join "db/csv/tournaments/#{target_date}.csv"
    rows = CSV.read(path, headers: true)
    # 同じファイルに、大会名とシーズン番号が同じ別の大会が載っていることがある。行ごとに飛ばすと2つの大会の順位が
    # 混ざるので、大会ごとのまとまりで見て、先に出てくる大会だけを取り込む
    cup_key = ->(row) { row.values_at('cup_name', 'season_number') }
    cups = rows.slice_when { |a, b| cup_key.call(a) != cup_key.call(b) }
    # CSV::Rowはflattenで項目の配列まで平らにされるので、1段だけ平らにする
    list = cups.uniq { |cup| cup_key.call(cup.first) }.flatten(1).map do |row|
      {
        played_on:,
        cup_name: row['cup_name'],
        season_number: row['season_number'],
        rank: row['rank'],
        player_name: row['player_name'],
        team_name: row['team_name'],
        wins: row['wins'],
        draws: row['draws'],
        losses: row['losses'],
        got_goals: row['got_goals'],
        gave_goals: row['gave_goals'],
        points: row['points']
      }
    end
    before = Tournament.count
    # 取り込み済みの行は主キーに当たって飛ばされるので、同じ日付を取り込み直してもエラーにならない。
    # 1つのINSERT文で入れるので、途中の行で失敗すると、そのファイルの行は1行も入らない
    # Tournamentにはバリデーションが無いので、insert_allで検証を飛ばしても影響は無い
    # rubocop:disable-next Rails/SkipsModelValidations
    Tournament.insert_all(list)
    imported = Tournament.count - before
    puts "#{imported}件を取り込みました（重複して飛ばした行: #{rows.size - imported}件）"
  end
end
