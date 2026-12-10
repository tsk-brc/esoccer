# frozen_string_literal: true

require 'rails_helper'
require 'rake'

RSpec.describe 'import:result_data', type: :task do
  let(:date) { '19990101' }
  let(:path) { Rails.root.join("db/csv/matches/#{date}.csv") }

  # 取り込むファイルの場所はタスクの中で決まっているので、手元のCSVと重ならない日付のファイルを一時的に置く
  around do |example|
    raise "#{path} already exists" if path.exist?

    path.write(<<~CSV)
      match_date,player1_name,player2_name,player1_team,player2_team,player1_fulltime_score,player2_fulltime_score,player1_halftime_score,player2_halftime_score
      1999/01/01 8:01:00,PlayerA,PlayerB,Belgium,Italy,2,1,1,0
      1999/01/01 8:15:00,PlayerC,PlayerA,Spain,Belgium,0,0,0,0
    CSV
    begin
      example.run
    ensure
      path.delete
    end
  end

  before { Rails.application.load_tasks if Rake::Task.tasks.empty? }

  def run_task
    allow($stdin).to receive(:gets).and_return("#{date}\n")
    Rake::Task['import:result_data'].reenable
    expect { Rake::Task['import:result_data'].invoke }.to output(/件を取り込みました/).to_stdout
  end

  it 'imports the matches in Japan time without season numbers' do
    run_task
    result = Result.find_by!(player1_name: 'PlayerA')
    expect(Result.count).to eq(2)
    expect(result.match_date).to eq(Time.zone.local(1999, 1, 1, 15, 1))
    expect(result.attributes.values_at('player1_season_number', 'player1_season_match_number',
                                       'player2_season_number', 'player2_season_match_number')).to eq([0, 0, 0, 0])
  end

  it 'skips matches that are already imported' do
    run_task
    expect { run_task }.not_to change(Result, :count)
  end
end
