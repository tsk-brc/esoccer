# frozen_string_literal: true

module ApplicationHelper
  # TODO: どこからも呼ばれていない。削除するか、レイアウトのtitleで使うかを決めたら、このdisableを外す
  # rubocop:disable-next Rails/HelperInstanceVariable
  def page_title
    title = 'Cyber Live Arena'
    title = "#{@page_title} - #{title}" if @page_title
    title
  end
end
