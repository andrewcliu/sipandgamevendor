class VendorSessionsController < ApplicationController
  def new
  end

  def create
    handle = params[:ig_handle].to_s.strip.delete_prefix("@").downcase
    pin = params[:pin].to_s.strip

    # Match IG handle case-insensitively (pick the most recent record if vendors appear across multiple events)
    vendor = Vendor.where("LOWER(ig_handle) = ?", handle).order(created_at: :desc).first

    if vendor.nil?
      flash.now[:alert] = "Instagram handle not found. Double-check your handle or message @sipandgame."
      return render :new, status: :unprocessable_entity
    end

    unless vendor.pin_set?
      flash.now[:alert] = "Your PIN hasn't been set yet. DM @sipandgame on Instagram with the 4–6 digit PIN you'd like to use."
      return render :new, status: :unprocessable_entity
    end

    if vendor.authenticate_pin(pin)
      session[:vendor_id] = vendor.id
      redirect_to vendor_path(vendor), notice: "Welcome back, @#{vendor.ig_handle}!"
    else
      flash.now[:alert] = "Incorrect PIN."
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    session.delete(:vendor_id)
    redirect_to root_path, notice: "Logged out."
  end
end