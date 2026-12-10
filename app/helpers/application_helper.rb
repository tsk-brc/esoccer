# frozen_string_literal: true

module ApplicationHelper
  def page_title(title)
    [title, 'Cyber Live Arena'].compact_blank.join(' - ')
  end
end
