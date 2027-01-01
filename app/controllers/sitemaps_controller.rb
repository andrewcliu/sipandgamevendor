class SitemapsController < ApplicationController
  def show
    @pages = [
      root_url,
      carmichael_url,
      alameda_url,
      gallery_url,
      all_about_sip_url,
      marketplace_requests_url,
      events_url,
      directory_vendors_url,
      new_vendor_session_url,
      new_sponsor_url,
      new_attendee_session_url,
      new_attendee_url
    ]

    @events = Event.order(date: :desc)
    @pages += @events.map { |event| event_url(event) }

    respond_to do |format|
      format.xml { render :show, formats: [:xml], layout: false }
    end
  end
end