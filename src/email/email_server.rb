# Copyright The OpenTelemetry Authors
# SPDX-License-Identifier: Apache-2.0

require "ostruct"
require "pony"
require "sinatra"
require "json"

require "opentelemetry/sdk"
require "opentelemetry/exporter/otlp"
require "opentelemetry/instrumentation/sinatra"

# --- Important Docker fix: bind to all interfaces, not just localhost ---
set :bind, '0.0.0.0'
set :port, ENV.fetch("EMAIL_PORT", 8080)

# --- Health + root endpoints ---
get "/" do
  "Email service is running!"
end

get "/health" do
  status 200
  "OK"
end

# --- OpenTelemetry setup ---
OpenTelemetry::SDK.configure do |c|
  c.use "OpenTelemetry::Instrumentation::Sinatra"
end

# --- Routes ---
post "/send_order_confirmation" do
  data = JSON.parse(request.body.read, object_class: OpenStruct)

  # get the current auto-instrumented span
  current_span = OpenTelemetry::Trace.current_span
  current_span.add_attributes({
    "app.order.id" => data.order.order_id,
  })

  send_email(data)

  # ✅ return a proper JSON response instead of empty reply
  content_type :json
  {
    status: "success",
    message: "Order confirmation email sent",
    order_id: data.order.order_id,
    email: data.email
  }.to_json
end

# --- Error handling ---
error do
  OpenTelemetry::Trace.current_span.record_exception(env['sinatra.error'])
end

# --- Email sending ---
def send_email(data)
  tracer = OpenTelemetry.tracer_provider.tracer('email')
  tracer.in_span("send_email") do |span|
    Pony.mail(
      to:       data.email,
      from:     "noreply@example.com",
      subject:  "Your confirmation email",
      body:     erb(:confirmation, locals: { order: data.order }),
      via:      :test
    )
    span.set_attribute("app.email.recipient", data.email)
    puts "Order confirmation email sent to: #{data.email}"
  end
end
