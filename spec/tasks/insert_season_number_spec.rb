# frozen_string_literal: true

require 'rails_helper'
require 'rake'

RSpec.describe 'insert:season_number', type: :task do
  before do
    Rails.application.load_tasks if Rake::Task.tasks.empty?
    Tournament.create!(played_on: Date.new(2022, 1, 1), cup_name: 'England Cup', season_number: 1, rank: 1,
                       player_name: 'Bian', team_name: 'Chelsea', wins: 0, draws: 0, losses: 0,
                       got_goals: 0, gave_goals: 0, points: 0)
  end

  # 新しい試合から保存し、保存した順と試合時間の順を逆にする。Bianはplayer1側とplayer2側に交互に出る
  def create_matches(count)
    count.downto(1).map do |n|
      side, other = n.odd? ? %i[player1 player2] : %i[player2 player1]
      create(:result, match_date: Time.zone.local(2022, 1, 1, 12) + n.minutes,
                      "#{side}_name": 'Bian', "#{other}_name": "Opponent#{n}",
                      player1_season_number: 0, player1_season_match_number: 0,
                      player2_season_number: 0, player2_season_match_number: 0)
    end
  end

  def bian_numbers
    Result.order(:match_date).map do |result|
      side = result.player1_name == 'Bian' ? 'player1' : 'player2'
      result.attributes.values_at("#{side}_season_number", "#{side}_season_match_number")
    end
  end

  def run_task
    Rake::Task['insert:season_number'].reenable
    Rake::Task['insert:season_number'].invoke
  end

  it 'numbers the cools and matches in the order of the match time' do
    create_matches(24)
    run_task
    expect(bian_numbers).to eq((0...24).map { |i| [(i % 3) + 1, (i % 8) + 1] })
  end

  it 'does not number a player whose unnumbered matches are not a multiple of 24' do
    create_matches(23)
    expect { run_task }.to output(/Bianのレコード数が24の倍数ではない/).to_stdout
    expect(bian_numbers.uniq).to eq([[0, 0]])
  end
end
