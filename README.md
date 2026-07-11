# OpenTelemetry Instrumentation

Instrument a service with OpenTelemetry so a single request traces itself
through the request handler, the "database", and the "cache" — then let
the collector turn those spans into the RED metrics (Rate, Errors,
Duration) a real dashboard is built on. You write the instrumentation and
the dashboard and alert definitions; the tests run a real OpenTelemetry
Collector and check your spans actually export with the right shape.

## The idea

You instrument **once**, with good spans, and the metrics fall out. The
app emits spans; the collector's `span_metrics` connector
(`otel/collector.yaml`, provided) derives request-count, error-count, and
duration-histogram metrics from them — exactly how RED dashboards work in
production. So your job is to make the spans rich: correct names,
`http.route` attributes, and error status on failures.

## What you build

| File | What |
|---|---|
| `lib/tracing.rb` | Configure the SDK + OTLP exporter; expose a tracer and a flush |
| `app/checkout_app.rb` | Wrap each route's db/cache work in child spans; the `TracingMiddleware` opens the root server span, sets HTTP attributes, and records errors |
| `dashboards/red_dashboard.json` | A Grafana dashboard with Rate, Errors, and Duration panels querying the span-derived metrics |
| `alerts/alerts.yml` | Prometheus alerts: p99 latency > 500ms and error rate > 1% |

Provided (don't edit): `lib/backends.rb` (the db/cache stand-ins),
`otel/collector.yaml` (the collector config), and the spec harness.

## Getting started

You need **Ruby 4.0**, **Docker**, and **git**.

```bash
# 1. Start the collector (writes telemetry to otel/out/telemetry.jsonl):
mkdir -p otel/out
docker run -d --name otel-collector \
  -p 4317:4317 -p 4318:4318 \
  -v "$PWD/otel:/cfg:ro" -v "$PWD/otel/out:/out" \
  otel/opentelemetry-collector-contrib:0.115.1 --config=/cfg/collector.yaml

# 2. Run the tests:
bundle install
bundle exec rspec
```

The specs drive requests through your instrumented app, flush, and read
the collector's exported spans and metrics back.

## What the tests check

- Spans export: a root server span per request, with `db` and `cache`
  child spans nested under it, carrying `http.method` / `http.route` /
  `db.system` attributes.
- The `/boom` route records an error span (exception event + error
  status).
- The collector derives RED metrics (`traces_span_metrics_calls_total`,
  `traces_span_metrics_duration_milliseconds_*`).
- The dashboard has Rate/Errors/Duration panels querying those metrics.
- The alert rules use `histogram_quantile(0.99, ...)` at 500ms and an
  error ratio at 1%.

## The written half

`NOTES.md` asks you to capture a flame graph of a slow endpoint and read
it — where the time goes, and what you'd change. The AI review reads it
alongside your instrumentation.
