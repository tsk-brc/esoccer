# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Players' do
  describe 'GET /players' do
    it 'returns success' do
      get players_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('選手名鑑')
    end

    it 'shows the page name in the title' do
      get players_path
      expect(response.parsed_body.at_css('title').text).to eq('選手名鑑 - Cyber Live Arena')
    end
  end

  describe 'GET /players/:player1_name' do
    # 相手側のクールと試合番号には別の値を入れ、選手自身の側の番号で集計していることを確かめる
    def as_player1(bian:, opponent:, season:, match:)
      create(:result, player1_name: 'Bian', player1_fulltime_score: bian, player2_fulltime_score: opponent,
                      player1_season_number: season, player1_season_match_number: match,
                      player2_season_number: 3, player2_season_match_number: 5)
    end

    def as_player2(bian:, opponent:, season:, match:)
      create(:result, player2_name: 'Bian', player2_fulltime_score: bian, player1_fulltime_score: opponent,
                      player2_season_number: season, player2_season_match_number: match,
                      player1_season_number: 3, player1_season_match_number: 5)
    end

    def cool_table(number)
      tables = response.parsed_body.css('table')
      rows = tables[number - 1].css('tr').map { |tr| tr.css('th, td').map { |cell| cell.text.strip } }
      {
        records: rows[2].each_slice(3).to_a,
        won_rate: rows[4],
        double_chance_rate: rows[6],
        got_goals_per_match: rows[8],
        gave_goals_per_match: rows[10],
        got_goals_percentage: rows[12],
        gave_goals_percentage: rows[14]
      }
    end

    before do
      as_player1(bian: 2, opponent: 0, season: 1, match: 1)
      as_player2(bian: 0, opponent: 0, season: 1, match: 1)
      as_player2(bian: 1, opponent: 3, season: 1, match: 2)
      as_player1(bian: 1, opponent: 1, season: 1, match: 2)
      as_player1(bian: 0, opponent: 2, season: 2, match: 8)
      as_player2(bian: 3, opponent: 2, season: 2, match: 8)
      as_player1(bian: 1, opponent: 0, season: 3, match: 4)
      # クールが未設定(0)の試合は、全体の成績にだけ入る。player1側とplayer2側で勝敗の数を変え、取り違えると合計が変わるようにする
      as_player1(bian: 4, opponent: 1, season: 0, match: 0)
      as_player1(bian: 0, opponent: 1, season: 0, match: 0)
      as_player2(bian: 1, opponent: 1, season: 0, match: 0)
      create(:result, player1_fulltime_score: 5, player2_fulltime_score: 0)

      get player_path(player1_name: 'Bian')
    end

    it 'shows the overall record' do
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('4 勝 3 負 3 分(WIN率: 40.0% Double Chance率:70.0%)')
      expect(response.body).to include('1試合あたりの得点数: 1.3')
      expect(response.body).to include('1試合あたりの失点数: 1.1')
    end

    it 'shows a table for each of the three cools' do
      expect(response.parsed_body.css('table').size).to eq(3)
    end

    it 'reads the results with one query for each side' do
      queries = []
      callback = ->(*, payload) { queries << payload[:sql] unless payload[:name] == 'SCHEMA' }
      ActiveSupport::Notifications.subscribed(callback, 'sql.active_record') do
        get player_path(player1_name: 'Bian')
      end
      expect(queries.size).to eq(2)
    end

    it 'shows the player name in the title' do
      expect(response.parsed_body.at_css('title').text).to eq('Bianの成績 - Cyber Live Arena')
    end

    # 試合が無い試合番号は計算せず整数の0を入れているので、0.0ではなく0と表示される
    it 'shows the record of each match in the 1st cool' do
      expect(cool_table(1)).to eq(
        records: [%w[1 0 1], %w[0 1 1], *Array.new(6) { %w[0 0 0] }],
        won_rate: ['50.0%', '0.0%', *Array.new(6, '0%')],
        double_chance_rate: ['100.0%', '50.0%', *Array.new(6, '0%')],
        got_goals_per_match: ['1.0', '1.0', *Array.new(6, '0')],
        gave_goals_per_match: ['0.0', '2.0', *Array.new(6, '0')],
        got_goals_percentage: ['50.0%', '100.0%', *Array.new(6, '0%')],
        gave_goals_percentage: ['0.0%', '100.0%', *Array.new(6, '0%')]
      )
    end

    it 'shows the record of each match in the 2nd cool' do
      expect(cool_table(2)).to eq(
        records: [*Array.new(7) { %w[0 0 0] }, %w[1 1 0]],
        won_rate: [*Array.new(7, '0%'), '50.0%'],
        double_chance_rate: [*Array.new(7, '0%'), '50.0%'],
        got_goals_per_match: [*Array.new(7, '0'), '1.5'],
        gave_goals_per_match: [*Array.new(7, '0'), '2.0'],
        got_goals_percentage: [*Array.new(7, '0%'), '50.0%'],
        gave_goals_percentage: [*Array.new(7, '0%'), '100.0%']
      )
    end

    it 'shows the record of each match in the 3rd cool' do
      expect(cool_table(3)).to eq(
        records: [*Array.new(3) { %w[0 0 0] }, %w[1 0 0], *Array.new(4) { %w[0 0 0] }],
        won_rate: [*Array.new(3, '0%'), '100.0%', *Array.new(4, '0%')],
        double_chance_rate: [*Array.new(3, '0%'), '100.0%', *Array.new(4, '0%')],
        got_goals_per_match: [*Array.new(3, '0'), '1.0', *Array.new(4, '0')],
        gave_goals_per_match: [*Array.new(3, '0'), '0.0', *Array.new(4, '0')],
        got_goals_percentage: [*Array.new(3, '0%'), '100.0%', *Array.new(4, '0%')],
        gave_goals_percentage: [*Array.new(3, '0%'), '0.0%', *Array.new(4, '0%')]
      )
    end
  end

  describe 'GET /players/:player1_name for a player without results' do
    it 'shows 0 instead of NaN for the overall record' do
      get player_path(player1_name: 'Nobody')
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('0 勝 0 負 0 分(WIN率: 0% Double Chance率:0%)')
      expect(response.body).to include('1試合あたりの得点数: 0')
      expect(response.body).to include('1試合あたりの失点数: 0')
      expect(response.body).not_to include('NaN')
    end
  end
end
