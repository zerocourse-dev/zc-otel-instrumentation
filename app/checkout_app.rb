# frozen_string_literal: true

require "rack"
require_relative "../lib/tracing"
require_relative "../lib/backends"

# A tiny checkout service that stands in for a Rails app. Every request
# opens a root server span (via TracingMiddleware); each route wraps its
# "database" and "cache" work in child spans so a trace shows the full
# call tree. The collector derives the RED metrics from these spans.
class CheckoutApp
  ROUTES = {
    "/checkout" => :checkout,
    "/health" => :health,
    "/boom" => :boom
  }.freeze

  def call(env)
    req = Rack::Request.new(env)
    handler = ROUTES[req.path]
    return not_found unless handler

    send(handler, req)
  end

  private

  # GET /checkout — read a cart from the "database" and a price from the
  # "cache", each inside its own child span (Tracing.tracer.in_span),
  # so the trace shows the full call tree. Use Backends.query and
  # Backends.cache_get for the work. Return 200 with a JSON body.
  def checkout(_req)
    raise NotImplementedError, "CheckoutApp#checkout: wrap the db + cache work in child spans"
  end

  def health(_req)
    [200, { "content-type" => "text/plain" }, ["ok"]]
  end

  # GET /boom — always raises, so we can prove errors are recorded on the
  # span (and counted by the collector's error metric).
  def boom(_req)
    raise "checkout failed: payment gateway timeout"
  end

  def not_found
    [404, { "content-type" => "text/plain" }, ["not found"]]
  end
end

# Rack middleware that wraps every request in a SERVER span, sets the HTTP
# semantic-convention attributes (http.method, http.route, http.scheme,
# http.status_code), and marks the span as errored (recording the
# exception, setting an error status) when the app raises. Rich spans here
# are what let the collector build RED metrics downstream.
class TracingMiddleware
  def initialize(app)
    @app = app
  end

  # Open a server span named "<METHOD> <route>", set the HTTP attributes,
  # call the app, and on a raised error record the exception + set the
  # span status to error and return a 500.
  def call(env)
    raise NotImplementedError, "TracingMiddleware#call: open a server span, set attributes, record errors"
  end
end
