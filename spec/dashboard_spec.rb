# frozen_string_literal: true

require "json"

RSpec.describe "Grafana RED dashboard (dashboards/red_dashboard.json)" do
  let(:path) { File.expand_path("../dashboards/red_dashboard.json", __dir__) }
  let(:doc) { JSON.parse(File.read(path)) }
  let(:panels) { doc["panels"] || [] }
  let(:titles) { panels.map { |p| p["title"].to_s.downcase } }

  it "is valid JSON" do
    expect { JSON.parse(File.read(path)) }.not_to raise_error
  end

  it "leaves no TODO markers" do
    expect(File.read(path)).not_to include("TODO")
  end

  it "has at least three panels" do
    expect(panels.size).to be >= 3
  end

  it "has a Rate panel" do
    expect(titles).to include(a_string_matching(/rate|requests|throughput/))
  end

  it "has an Errors panel" do
    expect(titles).to include(a_string_matching(/error/))
  end

  it "has a Duration/latency panel" do
    expect(titles).to include(a_string_matching(/duration|latency|p99|p95/))
  end

  it "queries the span-derived RED metrics in its panel targets" do
    exprs = panels.flat_map { |p| (p["targets"] || []).map { |t| t["expr"].to_s } }.join(" ")
    expect(exprs).to include("traces_span_metrics")
  end
end
