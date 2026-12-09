# frozen_string_literal: true

class ResultsController < ApplicationController
  def index
    load_results
  end

  def search
    load_results
    render :index
  end

  private

  def load_results
    @q = Result.ransack(params[:q])
    @results = @q.result(distinct: true).order(match_date: :desc).page(params[:page]).per(20)
  end
end
