# frozen_string_literal: true

require 'rails_helper'
require 'rake'

RSpec.describe 'import:tournaments_data', type: :task do
  let(:date) { '19990101' }
  let(:path) { Rails.root.join("db/csv/tournaments/#{date}.csv") }
  let(:csv) do
    <<~CSV
      cup_name,season_number,rank,player_name,team_name,wins,draws,losses,got_goals,gave_goals,points
      England Cup,22,1,PlayerA,Chelsea,4,1,3,22,14,13
      England Cup,22,2,PlayerB,Arsenal,3,2,3,15,15,11
    CSV
  end

  # 取り込むファイルの場所はタスクの中で決まっているので、手元のCSVと重ならない日付のファイルを一時的に置く
  around do |example|
    raise "#{path} already exists" if path.exist?

    path.write(csv)
    begin
      example.run
    ensure
      path.delete
    end
  end

  before { Rails.application.load_tasks if Rake::Task.tasks.empty? }

  def run_task
    allow($stdin).to receive(:gets).and_return("#{date}\n")
    Rake::Task['import:tournaments_data'].reenable
    expect { Rake::Task['import:tournaments_data'].invoke }.to output(/件を取り込みました/).to_stdout
  end

  it 'imports the standings with the date of the file' do
    run_task
    expect(Tournament.order(:rank).pluck(:played_on, :rank, :player_name))
      .to eq([[Date.new(1999, 1, 1), 1, 'PlayerA'], [Date.new(1999, 1, 1), 2, 'PlayerB']])
  end

  it 'imports a cup whose name, season and rank are the same as a cup on another date' do
    Tournament.create!(played_on: Date.new(1998, 12, 31), cup_name: 'England Cup', season_number: 22, rank: 1,
                       player_name: 'PlayerC', team_name: 'Chelsea', wins: 0, draws: 0, losses: 0,
                       got_goals: 0, gave_goals: 0, points: 0)
    expect { run_task }.to change(Tournament, :count).from(1).to(3)
  end

  it 'skips rows that are already imported' do
    run_task
    expect { run_task }.not_to change(Tournament, :count)
  end

  context 'when the file has two cups with the same name and season' do
    let(:csv) do
      <<~CSV
        cup_name,season_number,rank,player_name,team_name,wins,draws,losses,got_goals,gave_goals,points
        Europa League,267,1,PlayerA,Bayer 04,4,0,0,12,4,12
        Europa League,267,2,PlayerB,Eintracht,1,1,2,5,8,4
        England Cup,22,1,PlayerC,Chelsea,4,1,3,22,14,13
        Europa League,267,1,PlayerD,Sevilla,6,2,0,25,10,20
        Europa League,267,2,PlayerE,RB Leipzig,4,1,3,14,16,13
        Europa League,267,3,PlayerF,Real Sociedad,4,1,3,12,14,13
      CSV
    end

    it 'imports only the cup that comes first without mixing in the other' do
      run_task
      expect(Tournament.where(cup_name: 'Europa League').order(:rank).pluck(:player_name)).to eq(%w[PlayerA PlayerB])
      expect(Tournament.where(cup_name: 'England Cup').pluck(:player_name)).to eq(%w[PlayerC])
    end
  end

  context 'when a row of the file cannot be saved' do
    let(:csv) do
      <<~CSV
        cup_name,season_number,rank,player_name,team_name,wins,draws,losses,got_goals,gave_goals,points
        England Cup,22,1,PlayerA,Chelsea,4,1,3,22,14,13
        England Cup,22,2,,Arsenal,3,2,3,15,15,11
      CSV
    end

    it 'imports no row of the file' do
      allow($stdin).to receive(:gets).and_return("#{date}\n")
      Rake::Task['import:tournaments_data'].reenable
      expect { Rake::Task['import:tournaments_data'].invoke }.to raise_error(ActiveRecord::NotNullViolation)
        .and output.to_stdout
      expect(Tournament.count).to eq(0)
    end
  end
end
