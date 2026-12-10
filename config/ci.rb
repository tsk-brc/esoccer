# frozen_string_literal: true

# Run using bin/ci

CI.run do
  step 'Style: Ruby', 'bin/rubocop'
  step 'Style: ERB', 'bin/erb_lint --lint-all'

  step 'Security: Gem audit', 'bin/bundler-audit'
  step 'Security: Brakeman code analysis', 'bin/brakeman --quiet --no-pager --exit-on-warn --exit-on-error'

  step 'Tests: Prepare database', 'bin/rails db:test:prepare'
  step 'Tests: RSpec', 'bundle exec rspec'
end
