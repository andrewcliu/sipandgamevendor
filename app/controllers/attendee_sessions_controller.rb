class AttendeeSessionsController < ApplicationController
  def new
  end

def create
    raw_id = (params[:identifier] || params[:username]).to_s.strip.downcase
    normalized_handle = raw_id.delete_prefix("@")

    attendee = Attendee.find_by(
      "LOWER(username) = :id OR LOWER(email) = :id OR LOWER(REPLACE(ig_handle, '@', '')) = :handle",
      id: raw_id,
      handle: normalized_handle
    )

    if attendee&.authenticate_pin(params[:pin].to_s.strip)
      session[:attendee_id] = attendee.id
      redirect_to attendee_path(attendee), notice: "Welcome back, #{attendee.username}!"
    else
      flash.now[:alert] = "Invalid username, email, @IG, or PIN."
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    session.delete(:attendee_id)
    redirect_to root_path, notice: "Signed out."
  end

end