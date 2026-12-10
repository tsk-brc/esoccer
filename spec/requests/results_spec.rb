# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Results' do
  def listed_rows
    response.parsed_body.css('table.list tbody tr').map do |tr|
      tr.css('td').map { |td| td.text.strip }
    end
  end

  def listed_player_names
    listed_rows.map { |row| [row[1], row[4]] }
  end

  describe 'GET /results' do
    it 'lists results with the latest match first' do
      create(:result, player1_name: 'Older', match_date: Time.zone.local(2022, 1, 1, 12))
      create(:result, player1_name: 'Newer', match_date: Time.zone.local(2022, 1, 2, 12))

      get results_path
      expect(response).to have_http_status(:ok)
      expect(listed_rows.pluck(1)).to eq(%w[Newer Older])
    end

    it 'shows 20 results per page' do
      create_list(:result, 21)

      get results_path
      expect(listed_rows.size).to eq(20)

      get results_path(page: 2)
      expect(response).to have_http_status(:ok)
      expect(listed_rows.size).to eq(1)
    end

    it 'shows a message when there are no results' do
      get results_path
      expect(response.body).to include('対象データがありません。')
    end

    it 'shows the page name in the title' do
      get results_path
      expect(response.parsed_body.at_css('title').text).to eq('試合結果一覧 - Cyber Live Arena')
    end

    it 'links each search label to its input' do
      get results_path
      form = response.parsed_body.at_css('form')
      linked = form.css('label').map { |label| [label.text, form.at_css("input##{label['for']}")&.[]('name')] }
      expect(linked).to eq([
                             %w[プレイヤー1 q[player1_name_or_player2_name_cont]],
                             %w[プレイヤー2 q[player2_name_or_player1_name_cont]],
                             %w[チーム1 q[player1_team_or_player2_team_cont]],
                             %w[チーム2 q[player2_team_or_player1_team_cont]]
                           ])
    end
  end

  describe 'GET /results/search' do
    it 'finds results by player name on either side' do
      create(:result, player1_name: 'Bian')
      create(:result, player2_name: 'Bian')
      create(:result)

      get search_results_path(q: { player1_name_or_player2_name_cont: 'Bian' })
      expect(response).to have_http_status(:ok)
      expect(listed_player_names).to contain_exactly(include('Bian'), include('Bian'))
    end

    it 'finds results by team name on either side' do
      create(:result, player2_team: 'Juventus')
      create(:result)

      get search_results_path(q: { player1_team_or_player2_team_cont: 'Juve' })
      expect(listed_rows).to contain_exactly(include('Juventus'))
    end

    it 'keeps the search conditions in the pagination links' do
      create_list(:result, 21, player1_name: 'Bian')

      get search_results_path(q: { player1_name_or_player2_name_cont: 'Bian' })
      href = response.parsed_body.at_css('a[href*="page=2"]')['href']
      expect(URI.decode_www_form(URI(href).query).to_h)
        .to include('page' => '2', 'q[player1_name_or_player2_name_cont]' => 'Bian')
    end

    it 'ignores conditions on columns that are not searchable' do
      create(:result, player1_season_number: 1)
      create(:result, player1_season_number: 2)

      get search_results_path(q: { player1_season_number_eq: 2 })
      expect(response).to have_http_status(:ok)
      expect(listed_rows.size).to eq(2)
    end
  end
end
