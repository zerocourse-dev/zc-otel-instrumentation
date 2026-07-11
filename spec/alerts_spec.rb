# frozen_string_literal: true

require "yaml"

RSpec.describe "Prometheus alert rules (alerts/alerts.yml)" do
  let(:path) { File.expand_path("../alerts/alerts.yml", __dir__) }
  let(:doc) { YAML.safe_load_file(path) }
  let(:rules) do
    (doc["groups"] || []).flat_map { |g| g["rules"] || [] }
  end
  let(:exprs) { rules.map { |r| r["expr"].to_s }.join("\n") }

  it "is valid YAML with a groups/rules structure" do
    expect(rules).not_to be_empty
  end

  it "leaves no TODO markers" do
    expect(File.read(path)).not_to include("TODO")
  end

  it "defines an alert for p99 latency exceeding the threshold" do
    latency_rule = rules.find { |r| r.to_s.match?(/latency|duration|p99/i) }
    expect(latency_rule).not_to be_nil
  end

  it "computes p99 with histogram_quantile over the duration histogram" do
    latency_rule = rules.find { |r| r["expr"].to_s.match?(/histogram_quantile/) }
    expect(latency_rule).not_to be_nil
    expect(latency_rule["expr"]).to include("traces_span_metrics_duration")
    expect(latency_rule["expr"]).to match(/0\.99/)
  end

  it "thresholds the latency alert at 500ms" do
    latency_rule = rules.find { |r| r["expr"].to_s.match?(/histogram_quantile/) }
    expect(latency_rule["expr"]).to match(/500/)
  end

  it "defines an alert for the error rate exceeding 1%" do
    error_rule = rules.find { |r| r.to_s.match?(/error/i) && r["expr"].to_s.match?(/rate\(/) }
    expect(error_rule).not_to be_nil
    expect(error_rule["expr"]).to include("traces_span_metrics_calls")
  end

  it "thresholds the error-rate alert at one percent" do
    error_rule = rules.find { |r| r["expr"].to_s.match?(/STATUS_CODE_ERROR|status_code/) }
    expect(error_rule["expr"]).to match(/0\.01|1\s*%|> 1/)
  end
end
