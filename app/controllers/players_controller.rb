# frozen_string_literal: true

class PlayersController < ApplicationController
  def index; end

  def show
    @stats = PlayerStats.new(params[:player1_name])
  end
end
