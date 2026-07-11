# frozen_string_literal: true

require_relative "tracing"

# Stand-ins for a database and a cache. In a real Rails app these would be
# ActiveRecord and Redis; here they just sleep briefly and tag the current
# span with the right semantic-convention attributes so a trace looks
# realistic. You do not need to edit this file — call these from your
# route handlers inside the child spans you create.
module Backends
  module_function

  # Simulates a PostgreSQL query. Tags the enclosing span with db.system.
  def query(sql)
    span = OpenTelemetry::Trace.current_span
    span.set_attribute("db.system", "postgresql")
    span.set_attribute("db.statement", sql)
    sleep 0.002
    [{ "id" => 1 }]
  end

  # Simulates a Redis GET. Tags the enclosing span with db.system.
  def cache_get(key)
    span = OpenTelemetry::Trace.current_span
    span.set_attribute("db.system", "redis")
    span.set_attribute("db.statement", "GET #{key}")
    sleep 0.001
    "4200"
  end
end
