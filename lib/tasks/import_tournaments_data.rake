# frozen_string_literal: true

require 'csv'

namespace :import do
  task tournaments_data: :environment do
    puts 'データを取り込む日付を指定してください(例:20220101)'
    target_date = $stdin.gets.to_s.strip
    played_on = Date.strptime(target_date, '%Y%m%d')
    path = Rails.root.join "db/csv/tournaments/#{target_date}.csv"
    list = []
    CSV.foreach(path, headers: true) do |row|
      list << {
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
    # 大会名・シーズン番号・順位が同じで別の大会の行があり、行の中身で取り込み済みかを判断できないので、日付ごと入れ替える。
    # 途中の行で失敗すると、消した行も元に戻る
    replaced = Tournament.transaction do
      deleted = Tournament.where(played_on:).delete_all
      # Tournamentにはバリデーションが無いので、insert_allで検証を飛ばしても影響は無い
      # rubocop:disable-next Rails/SkipsModelValidations
      Tournament.insert_all(list)
      deleted
    end
    puts "#{list.size}件を取り込みました（入れ替えた取り込み済みの行: #{replaced}件）"
  end
end
