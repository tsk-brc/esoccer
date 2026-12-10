# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ApplicationHelper do
  describe '#page_title' do
    it 'puts the page name before the site name' do
      expect(helper.page_title('選手名鑑')).to eq('選手名鑑 - Cyber Live Arena')
    end

    it 'shows only the site name when the page has no name' do
      expect(helper.page_title(nil)).to eq('Cyber Live Arena')
    end
  end
end
