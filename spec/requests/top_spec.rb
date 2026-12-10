# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Top' do
  describe 'GET /' do
    it 'links to the results and players pages' do
      get root_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include(search_results_path, players_path)
    end

    it 'shows the page name in the title' do
      get root_path
      expect(response.parsed_body.at_css('title').text).to eq('トップページ - Cyber Live Arena')
    end
  end
end
