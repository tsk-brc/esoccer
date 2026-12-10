# frozen_string_literal: true

# == Schema Information
#
# Table name: results
#
#  id                          :integer          not null, primary key
#  match_date                  :datetime         not null
#  player1_name                :string(255)      not null
#  player2_name                :string(255)      not null
#  player1_team                :string(255)      not null
#  player2_team                :string(255)      not null
#  player1_fulltime_score      :integer          not null
#  player2_fulltime_score      :integer          not null
#  player1_halftime_score      :integer          not null
#  player2_halftime_score      :integer          not null
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  player1_season_number       :integer          not null
#  player1_season_match_number :integer          not null
#  player2_season_number       :integer          not null
#  player2_season_match_number :integer          not null
#

class Result < ApplicationRecord
  # qパラメータで指定された列はそのまま検索条件になるので、検索フォームにある列だけ許可する
  def self.ransackable_attributes(_auth_object = nil)
    %w[player1_name player2_name player1_team player2_team]
  end

  # 関連の検索は使わないが、定義しないとransackがエラーにする
  def self.ransackable_associations(_auth_object = nil)
    []
  end
end
