class EventsController < ApplicationController
  before_action :require_user
  before_action :require_admin, only: [:new, :create, :edit, :update, :destroy]
  before_action :set_event, only: [:edit, :update, :destroy]

  def show
    @event = Event.includes(:vendors).find(params[:id])
    if !current_user&.admin? && !@event.show_to_non_admins?
      redirect_to dashboard_path, alert: "You don't have access to this event."
    end
  end

  def new
    @event = Event.new
  end

  def edit
  end

  def create
    @event = Event.new(event_params)
    if @event.save
      redirect_to @event, notice: "Event was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @event.update(event_params)
      redirect_to @event, notice: "Event was successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @event.destroy

    # status: :see_other (303) is required by Turbo for DELETE redirects
    redirect_to dashboard_path, notice: "Event was successfully deleted.", status: :see_other
  end

  private

  def set_event
    @event = Event.find(params[:id])
  end

  def event_params
    params.require(:event).permit(
      :date, :title, :location, :notes, :start_time, :end_time, :address, :checkin_code,
      :show_vendors, :max_vendors, :allow_vendor_signup, :show_to_non_admins, :base_price
    )
  end
end