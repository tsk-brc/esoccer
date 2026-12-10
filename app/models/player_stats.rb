# frozen_string_literal: true

class PlayerStats
  Record = Data.define(:won, :lost, :drew, :got_goals, :gave_goals, :got_goals_matches, :gave_goals_matches) do
    def self.empty
      new(won: 0, lost: 0, drew: 0, got_goals: 0, gave_goals: 0, got_goals_matches: 0, gave_goals_matches: 0)
    end

    def +(other)
      self.class.new(**to_h.merge(other.to_h) { |_key, value, other_value| value + other_value })
    end

    def matches = won + lost + drew
    def won_rate = percentage(won)
    def double_chance_rate = percentage(won + drew)
    def got_goals_percentage = percentage(got_goals_matches)
    def gave_goals_percentage = percentage(gave_goals_matches)
    def got_goals_per_match = per_match(got_goals)
    def gave_goals_per_match = per_match(gave_goals)

    private

    # 試合が無いときは、画面に0.0ではなく0と出すため、割らずに整数の0を返す
    def percentage(count) = matches.zero? ? 0 : (count.to_f / matches * 100.0).round(2)
    def per_match(goals) = matches.zero? ? 0 : (goals.to_f / matches).round(2)
  end

  SIDES = { player1: :player2, player2: :player1 }.freeze

  attr_reader :total

  def initialize(player_name)
    @records = Hash.new(Record.empty)
    SIDES.each do |own, opponent|
      side_records(player_name, own, opponent).each do |season_number, season_match_number, *values|
        @records[[season_number, season_match_number]] += Record.new(*values.map(&:to_i))
      end
    end
    @total = @records.values.sum(Record.empty)
  end

  def record(season_number, season_match_number)
    @records[[season_number, season_match_number]]
  end

  private

  # クールと試合番号は選手ごとに振っているので、選手自身の側の列で数える
  def side_records(player_name, own, opponent)
    table = Result.arel_table
    season_number = table[:"#{own}_season_number"]
    season_match_number = table[:"#{own}_season_match_number"]
    own_score = table[:"#{own}_fulltime_score"]
    opponent_score = table[:"#{opponent}_fulltime_score"]
    Result.where(table[:"#{own}_name"].eq(player_name))
          .group(season_number, season_match_number)
          .pluck(season_number, season_match_number,
                 count_if(own_score.gt(opponent_score)), count_if(own_score.lt(opponent_score)),
                 count_if(own_score.eq(opponent_score)), own_score.sum, opponent_score.sum,
                 count_if(own_score.gt(0)), count_if(opponent_score.gt(0)))
  end

  # MySQLは比較の結果を1か0で返すので、SUMで条件に合う試合の数になる
  def count_if(condition)
    Arel::Nodes::Sum.new([condition])
  end
end
