module EventsHelper
  LOCATION_IMAGES = {
    "pacific lighthouse" => "pacific_lighthouse.jpg",
    "college of alameda" => "expo.jpg",
    "carmichael"   => "carmichael.jpg",
    "dragon gate" => "dragon_gate.jpg",
    "marriott" => "marriott.jpg"
  }.freeze

  def event_card_image_path(event)
    loc = event.location.to_s.downcase
    matched_key = LOCATION_IMAGES.keys.find { |key| loc.include?(key) }
    matched_key ? LOCATION_IMAGES[matched_key] : nil
  end
end