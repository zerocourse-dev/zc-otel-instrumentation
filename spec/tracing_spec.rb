# frozen_string_literal: true

RSpec.describe "distributed tracing" do
  describe "a successful /checkout request" do
    before(:all) do
      drive(:get, "/checkout")
      wait_for_span("GET /checkout")
      wait_for_span("SELECT carts")
      wait_for_span("GET price:1")
    end

    it "exports a root server span for the request" do
      root = Telemetry.find_span("GET /checkout")
      expect(root).not_to be_nil
      expect(root[:parent_span_id].to_s).to satisfy { |p| p.nil? || p.empty? }
    end

    it "marks the request span as a SERVER span" do
      root = Telemetry.find_span("GET /checkout")
      # OTLP span kind 2 == SERVER
      expect(root[:kind]).to eq(2)
    end

    it "sets the HTTP semantic-convention attributes on the request span" do
      root = Telemetry.find_span("GET /checkout")
      expect(root[:attributes]["http.method"]).to eq("GET")
      expect(root[:attributes]["http.route"]).to eq("/checkout")
    end

    it "records the response status code on the request span" do
      root = Telemetry.find_span("GET /checkout")
      expect(root[:attributes]["http.status_code"].to_i).to eq(200)
    end

    it "creates a child span for the database query" do
      db = Telemetry.find_span("SELECT carts")
      expect(db).not_to be_nil
      expect(db[:attributes]["db.system"]).to eq("postgresql")
    end

    it "creates a child span for the cache lookup" do
      cache = Telemetry.find_span("GET price:1")
      expect(cache).not_to be_nil
      expect(cache[:attributes]["db.system"]).to eq("redis")
    end

    it "nests the database span under the request span" do
      root = Telemetry.find_span("GET /checkout")
      db = Telemetry.find_span("SELECT carts")
      expect(db[:parent_span_id]).to eq(root[:span_id])
    end

    it "nests the cache span under the request span" do
      root = Telemetry.find_span("GET /checkout")
      cache = Telemetry.find_span("GET price:1")
      expect(cache[:parent_span_id]).to eq(root[:span_id])
    end

    it "gives the request span exactly two children" do
      root = Telemetry.find_span("GET /checkout")
      expect(Telemetry.children_of(root[:span_id]).map { |s| s[:name] })
        .to contain_exactly("SELECT carts", "GET price:1")
    end
  end

  describe "a failing /boom request" do
    before(:all) do
      drive(:get, "/boom")
      wait_for_span("GET /boom")
    end

    it "still exports a span for the failed request" do
      expect(Telemetry.find_span("GET /boom")).not_to be_nil
    end

    it "marks the span status as error" do
      span = Telemetry.find_span("GET /boom")
      # OTLP status code 2 == ERROR
      expect(span[:status]).to eq(2)
    end

    it "records the exception as a span event" do
      span = Telemetry.find_span("GET /boom")
      event = span[:events].find { |e| e[:name] == "exception" }
      expect(event).not_to be_nil
      expect(event[:attributes]["exception.message"]).to match(/payment gateway timeout/)
    end

    it "records a 500 status code on the errored span" do
      span = Telemetry.find_span("GET /boom")
      expect(span[:attributes]["http.status_code"].to_i).to eq(500)
    end
  end
end
