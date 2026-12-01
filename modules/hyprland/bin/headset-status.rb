# frozen_string_literal: true

require "json"

SOURCE = "alsa_input.usb-Logitech_PRO_X_Wireless_Gaming_Headset-00.mono-fallback"
PORT = "#{SOURCE}:capture_MONO"

def read_command(*args)
  output = IO.popen(args, &:read)
  output if $?.success?
rescue SystemCallError
  nil
end

def mic_state
  case read_command("pactl", "get-source-mute", SOURCE)&.strip
  when "Mute: yes" then return ["muted", "Microphone muted"]
  when "Mute: no"  # Check capture links below.
  else return ["idle", "Microphone unavailable"]
  end

  links = read_command("pw-link", "-l")
  return ["idle", "PipeWire unavailable"] unless links

  # Inspect only outgoing links from the headset microphone.
  lines = links.lines(chomp: true)
  port_index = lines.index(PORT)
  if port_index
    targets = lines.drop(port_index + 1).take_while { |line| line.start_with?(" ", "\t") }
    return ["recording", "Microphone in use"] if targets.any? { |line| line.strip.start_with?("|-> ") && line.strip != "|-> PulseAudio Volume Control:input_MONO" }
  end

  ["idle", "Microphone ready"]
end

def read_battery
  output = read_command("device-battery", "headset")
  JSON.parse(output) if output
rescue JSON::ParserError
  nil
end

def render(battery)
  return { text: "" } if battery.nil? || battery.fetch("text", "").empty?

  state, mic_tooltip = mic_state
  {
    text: battery.fetch("text"),
    alt: state,
    class: battery.fetch("class"),
    tooltip: "#{battery.fetch("tooltip")}\n#{mic_tooltip}"
  }
end

ENV["LC_ALL"] = "C"
puts JSON.generate(render(read_battery))
