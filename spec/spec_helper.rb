# frozen_string_literal: true

# Point the exporter at the collector before anything loads the SDK.
ENV["OTEL_EXPORTER_OTLP_ENDPOINT"] ||= "http://localhost:4318"

require "rack/test"
require_relative "support/telemetry"
require_relative "../lib/tracing"
require_relative "../app/checkout_app"

# Configure OpenTelemetry once for the whole suite. If the learner hasn't
# implemented setup! yet, don't crash the whole run — let the individual
# specs fail with a clear message.
begin
  Tracing.setup!
rescue NotImplementedError => e
  warn "Tracing.setup! not implemented yet: #{e.message}"
end

# Builds the instrumented Rack stack the specs drive.
def rack_app
  TracingMiddleware.new(CheckoutApp.new)
end

# Drives a request through the instrumented app and flushes telemetry to
# the collector. Returns the Rack response. Telemetry accumulates in the
# collector's file across the run; use wait_for_span / wait_for_metric to
# block until the piece you care about has landed.
def drive(method, path)
  session = Rack::Test::Session.new(Rack::MockSession.new(rack_app))
  session.send(method.downcase, path)
  Tracing.flush!
  session.last_response
end

# Poll the collector's exported file until a span with this name appears
# (or time out). The file exporter flushes on a short interval, so this
# is a poll rather than a fixed sleep.
def wait_for_span(name, timeout: 8.0)
  wait_until(timeout) { Telemetry.find_span(name) }
end

def wait_for_metric(name, timeout: 8.0)
  wait_until(timeout) { Telemetry.metric_names.include?(name) }
end

def wait_until(timeout)
  deadline = monotonic + timeout
  loop do
    result = yield
    return result if result
    break if monotonic > deadline

    sleep 0.1
  end
  nil
end

def monotonic
  Process.clock_gettime(Process::CLOCK_MONOTONIC)
end

RSpec.configure do |config|
  config.expect_with(:rspec) { |c| c.syntax = :expect }
  config.order = :defined
end
