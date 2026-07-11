# frozen_string_literal: true

require "json"

# Reads the JSONL file the OpenTelemetry Collector writes (one OTLP
# ExportRequest per line) and flattens it into plain span and metric
# hashes the specs can assert against. Provided — you do not edit this.
module Telemetry
  module_function

  def out_path
    ENV.fetch("OTEL_FILE_OUT", File.expand_path("../../otel/out/telemetry.jsonl", __dir__))
  end

  def reset!
    File.write(out_path, "") if File.exist?(out_path)
  end

  def raw_lines
    return [] unless File.exist?(out_path)

    File.readlines(out_path).reject { |l| l.strip.empty? }
  end

  # All spans exported so far, newest export last.
  def spans
    raw_lines.flat_map do |line|
      doc = JSON.parse(line)
      next [] unless doc["resourceSpans"]

      doc["resourceSpans"].flat_map do |rs|
        (rs["scopeSpans"] || []).flat_map do |ss|
          (ss["spans"] || []).map { |sp| normalize_span(sp) }
        end
      end
    rescue JSON::ParserError
      []
    end
  end

  # All metric data points exported so far.
  def metrics
    raw_lines.flat_map do |line|
      doc = JSON.parse(line)
      next [] unless doc["resourceMetrics"]

      doc["resourceMetrics"].flat_map do |rm|
        (rm["scopeMetrics"] || []).flat_map do |sm|
          (sm["metrics"] || []).map { |m| normalize_metric(m) }
        end
      end
    rescue JSON::ParserError
      []
    end
  end

  def metric_names
    metrics.map { |m| m[:name] }.uniq
  end

  def find_span(name)
    spans.find { |s| s[:name] == name }
  end

  def children_of(span_id)
    spans.select { |s| s[:parent_span_id] == span_id }
  end

  def normalize_span(sp)
    {
      name: sp["name"],
      span_id: sp["spanId"],
      parent_span_id: sp["parentSpanId"],
      kind: sp["kind"],
      status: sp.dig("status", "code"),
      attributes: attrs(sp["attributes"]),
      events: (sp["events"] || []).map { |e| { name: e["name"], attributes: attrs(e["attributes"]) } }
    }
  end

  def normalize_metric(m)
    kind, points =
      if m.key?("sum") then [:sum, m.dig("sum", "dataPoints")]
      elsif m.key?("histogram") then [:histogram, m.dig("histogram", "dataPoints")]
      elsif m.key?("gauge") then [:gauge, m.dig("gauge", "dataPoints")]
      else [:unknown, []]
      end
    {
      name: m["name"],
      kind: kind,
      unit: m["unit"],
      data_points: (points || []).map { |dp| { attributes: attrs(dp["attributes"]), value: dp["asInt"] || dp["asDouble"] } }
    }
  end

  # The highest value seen for a metric whose data-point attributes include
  # all of `where` (span_metrics reports cumulative totals, so the largest
  # export is the current count).
  def metric_max(name, where = {})
    matching = metrics.select { |m| m[:name] == name }.flat_map { |m| m[:data_points] }
    matching = matching.select { |dp| where.all? { |k, v| dp[:attributes][k].to_s == v.to_s } }
    matching.map { |dp| dp[:value].to_i }.max
  end

  def attrs(list)
    (list || []).each_with_object({}) do |a, h|
      v = a["value"] || {}
      h[a["key"]] = v["stringValue"] || v["intValue"] || v["doubleValue"] || v["boolValue"]
    end
  end
end
