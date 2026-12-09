# frozen_string_literal: true

FactoryBot.define do
  factory :result do
    sequence(:match_date) { |n| Time.zone.local(2022, 1, 1, 12) + n.minutes }
    sequence(:player1_name) { |n| "Home#{n}" }
    sequence(:player2_name) { |n| "Away#{n}" }
    sequence(:player1_team) { |n| "HomeTeam#{n}" }
    sequence(:player2_team) { |n| "AwayTeam#{n}" }
    player1_fulltime_score { 0 }
    player2_fulltime_score { 0 }
    player1_halftime_score { 0 }
    player2_halftime_score { 0 }
    player1_season_number { 1 }
    player1_season_match_number { 1 }
    player2_season_number { 1 }
    player2_season_match_number { 1 }
  end
end
