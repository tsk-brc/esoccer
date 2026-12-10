# frozen_string_literal: true

require 'csv'

namespace :import do
  task result_data: :environment do
    puts 'データを取り込む日付を指定してください(例:20220101)'
    target_date = $stdin.gets.to_s.strip
    path = Rails.root.join "db/csv/matches/#{target_date}.csv"
    list = []
    CSV.foreach(path, headers: true) do |row|
      list << {
        # statistcis centerのデータは日本時間と7時間差があるので合わせる
        match_date: Time.zone.parse(row['match_date']) + (7 * 60 * 60),
        player1_name: row['player1_name'],
        player2_name: row['player2_name'],
        player1_team: row['player1_team'],
        player2_team: row['player2_team'],
        player1_fulltime_score: row['player1_fulltime_score'],
        player2_fulltime_score: row['player2_fulltime_score'],
        player1_halftime_score: row['player1_halftime_score'],
        player2_halftime_score: row['player2_halftime_score'],
        player1_season_number: 0, # この時点では不明なので0埋めしとく
        player1_season_match_number: 0, # この時点では不明なので0埋めしとく
        player2_season_number: 0, # この時点では不明なので0埋めしとく
        player2_season_match_number: 0 # この時点では不明なので0埋めしとく
      }
    end
    before = Result.count
    # 取り込み済みの試合は一意インデックスに当たって飛ばされるので、同じ日付を取り込み直しても重複しない
    # Resultにはバリデーションが無いので、insert_allで検証を飛ばしても影響は無い
    # rubocop:disable-next Rails/SkipsModelValidations
    Result.insert_all(list)
    imported = Result.count - before
    puts "#{imported}件を取り込みました（重複して飛ばした行: #{list.size - imported}件）"
  end
end
