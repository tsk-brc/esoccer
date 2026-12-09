# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Result do
  def as_player1(bian:, opponent:, season: 2, match: 3)
    create(:result, player1_name: 'Bian', player1_fulltime_score: bian, player2_fulltime_score: opponent,
                    player1_season_number: season, player1_season_match_number: match)
  end

  def as_player2(bian:, opponent:, season: 2, match: 3)
    create(:result, player2_name: 'Bian', player2_fulltime_score: bian, player1_fulltime_score: opponent,
                    player2_season_number: season, player2_season_match_number: match)
  end

  describe '.ransackable_attributes' do
    it 'allows searching only by player and team names' do
      expect(described_class.ransackable_attributes)
        .to contain_exactly('player1_name', 'player2_name', 'player1_team', 'player2_team')
    end
  end

  describe '.ransackable_associations' do
    it 'allows no associations' do
      expect(described_class.ransackable_associations).to be_empty
    end
  end

  describe 'won, lost and drew scopes' do
    it 'returns the matches the player won, lost or drew on each side' do
      expected = {
        player1_won_count: [as_player1(bian: 2, opponent: 1)],
        player1_lost_count: [as_player1(bian: 0, opponent: 1)],
        player1_drew_count: [as_player1(bian: 1, opponent: 1)],
        player2_won_count: [as_player2(bian: 3, opponent: 0)],
        player2_lost_count: [as_player2(bian: 0, opponent: 2)],
        player2_drew_count: [as_player2(bian: 0, opponent: 0)]
      }
      create(:result, player1_fulltime_score: 1, player2_fulltime_score: 0)

      actual = expected.keys.index_with { |scope| described_class.public_send(scope, 'Bian').to_a }
      expect(actual).to eq(expected)
    end
  end

  describe 'won, lost and drew scopes for a season match' do
    before do
      # 勝敗は同じで、クールか試合番号だけが違う試合
      [{ season: 1 }, { match: 4 }].each do |elsewhere|
        [[2, 1], [0, 1], [1, 1]].each do |bian, opponent|
          as_player1(bian:, opponent:, **elsewhere)
          as_player2(bian:, opponent:, **elsewhere)
        end
      end
    end

    it 'returns only the matches with the season and match number on the player side' do
      expected = {
        season_player1_won_count: [as_player1(bian: 2, opponent: 1)],
        season_player1_lost_count: [as_player1(bian: 0, opponent: 1)],
        season_player1_drew_count: [as_player1(bian: 1, opponent: 1)],
        season_player2_won_count: [as_player2(bian: 3, opponent: 0)],
        season_player2_lost_count: [as_player2(bian: 0, opponent: 2)],
        season_player2_drew_count: [as_player2(bian: 0, opponent: 0)]
      }

      actual = expected.keys.index_with { |scope| described_class.public_send(scope, 'Bian', 2, 3).to_a }
      expect(actual).to eq(expected)
    end
  end

  describe 'goal scopes for a season match' do
    it 'returns the matches where the player scored or conceded on each side' do
      expected = {
        player1_got_goals_matches_count: [as_player1(bian: 2, opponent: 0)],
        player1_gave_goals_matches_count: [as_player1(bian: 0, opponent: 1)],
        player2_got_goals_matches_count: [as_player2(bian: 1, opponent: 0)],
        player2_gave_goals_matches_count: [as_player2(bian: 0, opponent: 3)]
      }
      as_player1(bian: 2, opponent: 1, season: 1)
      as_player2(bian: 1, opponent: 1, match: 4)

      actual = expected.keys.index_with { |scope| described_class.public_send(scope, 'Bian', 2, 3).to_a }
      expect(actual).to eq(expected)
    end
  end
end
