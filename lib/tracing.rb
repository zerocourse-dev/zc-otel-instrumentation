# frozen_string_literal: true

require "opentelemetry/sdk"
require "opentelemetry/exporter/otlp"

# Configures OpenTelemetry for the app: a tracer that ships spans to the
# collector over OTLP. Call Tracing.setup! once at boot, then use
# Tracing.tracer to create spans.
#
# The RED metrics — Rate, Errors, Duration — are NOT emitted by the app.
# They are derived from your spans by the collector's span_metrics
# connector (see otel/collector.yaml), which is how RED dashboards are
# built in production: instrument once with good spans, and the metrics
# fall out. Your job is to make the spans rich enough — correct names,
# http.route attributes, and error status on failures.
#
# The OTLP endpoint comes from OTEL_EXPORTER_OTLP_ENDPOINT (the harness
# points it at the collector). Export spans eagerly (SimpleSpanProcessor)
# so a test can flush and immediately read the result.
module Tracing
  SERVICE_NAME = "checkout-service"

  class << self
    # Configure the SDK: set the service name and add a span processor that
    # exports over OTLP to OTEL_EXPORTER_OTLP_ENDPOINT.
    def setup!
      raise NotImplementedError, "Tracing.setup!: configure the OpenTelemetry SDK + OTLP exporter"
    end

    # Return a tracer for creating spans.
    def tracer
      raise NotImplementedError, "Tracing.tracer: return an OpenTelemetry tracer"
    end

    # Flush exported spans so telemetry is on disk before a test inspects it.
    def flush!
      raise NotImplementedError, "Tracing.flush!: force-flush the tracer provider"
    end
  end
end
