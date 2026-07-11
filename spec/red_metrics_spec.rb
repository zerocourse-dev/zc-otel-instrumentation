# frozen_string_literal: true

# The RED metrics are derived from your spans by the collector's
# span_metrics connector, which emits a "calls" counter (Rate + Errors,
# split by status) and a "duration" histogram (Duration). These specs
# prove your spans are rich enough for that derivation to work.
RSpec.describe "RED metrics (derived from spans)" do
  CALLS = "traces.span.metrics.calls"
  DURATION = "traces.span.metrics.duration"

  before(:all) do
    3.times { drive(:get, "/checkout") }
    drive(:get, "/boom")
    Tracing.flush!
    wait_for_metric(CALLS)
    wait_for_metric(DURATION)
    # The connector's rollup lags the spans slightly; wait until the error
    # dimension for /boom has been counted.
    wait_until(8.0) { (Telemetry.metric_max(CALLS, "http.route" => "/boom").to_i) >= 1 }
  end

  it "emits a request-rate counter derived from spans" do
    expect(Telemetry.metric_names).to include(CALLS)
  end

  it "emits a duration histogram derived from spans" do
    expect(Telemetry.metric_names).to include(DURATION)
  end

  it "records duration as a histogram, not a counter" do
    duration = Telemetry.metrics.find { |m| m[:name] == DURATION }
    expect(duration[:kind]).to eq(:histogram)
  end

  it "records the request count as a monotonic sum" do
    calls = Telemetry.metrics.find { |m| m[:name] == CALLS }
    expect(calls[:kind]).to eq(:sum)
  end

  it "counts the /checkout requests it served" do
    expect(Telemetry.metric_max(CALLS, "http.route" => "/checkout")).to be >= 3
  end

  it "splits errors out by span status (the Errors of RED)" do
    error_calls = Telemetry.metrics
                           .select { |m| m[:name] == CALLS }
                           .flat_map { |m| m[:data_points] }
                           .select { |dp| dp[:attributes]["status.code"] == "STATUS_CODE_ERROR" }
    expect(error_calls).not_to be_empty
    expect(error_calls.map { |dp| dp[:attributes]["http.route"] }).to include("/boom")
  end

  it "tags the derived metrics with the http.route dimension" do
    routes = Telemetry.metrics
                      .select { |m| m[:name] == CALLS }
                      .flat_map { |m| m[:data_points] }
                      .map { |dp| dp[:attributes]["http.route"] }
                      .compact
    expect(routes).to include("/checkout", "/boom")
  end
end
