# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Results routes' do
  it 'routes the list and the search' do
    expect(get: '/results').to route_to('results#index')
    expect(get: '/results/search').to route_to('results#search')
  end

  it 'does not route actions that are not implemented' do
    { get: ['/results/1', '/results/new', '/results/1/edit'], post: ['/results'], patch: ['/results/1'],
      delete: ['/results/1'] }.each do |verb, paths|
      paths.each { |path| expect(verb => path).not_to be_routable }
    end
  end
end
