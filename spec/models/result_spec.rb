# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Result do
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
end
