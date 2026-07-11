# frozen_string_literal: true

source "https://rubygems.org"

# The OpenTelemetry SDK and the OTLP exporter that ships spans to the
# collector. The RED metrics are derived from those spans by the
# collector's span_metrics connector — the app never emits metrics itself.
gem "opentelemetry-sdk", "~> 1.8"
gem "opentelemetry-exporter-otlp", "~> 0.30"
gem "opentelemetry-semantic_conventions"

# A tiny Rack app stands in for your Rails app — the instrumentation
# concepts are identical.
gem "rack", "~> 3.1"

group :test do
  gem "rspec", "~> 3.13"
  gem "rack-test", "~> 2.1"
end
