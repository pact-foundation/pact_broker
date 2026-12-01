require "pact_broker/clock"

module PactBroker
  describe Clock do
    let(:base) { Time.utc(2026, 1, 10, 12, 0, 0) }

    describe ".now" do
      it "returns a Time" do
        expect(Clock.now).to be_a(Time)
      end
    end

    describe "offsets" do
      it "subtracts seconds" do
        expect(Clock.seconds_ago(30, from: base)).to eq Time.utc(2026, 1, 10, 11, 59, 30)
      end

      it "subtracts minutes" do
        expect(Clock.minutes_ago(5, from: base)).to eq Time.utc(2026, 1, 10, 11, 55, 0)
      end

      it "subtracts days" do
        expect(Clock.days_ago(3, from: base)).to eq Time.utc(2026, 1, 7, 12, 0, 0)
      end

      it "adds seconds, minutes and days" do
        expect(Clock.seconds_from(1, from: base)).to eq Time.utc(2026, 1, 10, 12, 0, 1)
        expect(Clock.minutes_from(1, from: base)).to eq Time.utc(2026, 1, 10, 12, 1, 0)
        expect(Clock.days_from(1, from: base)).to eq Time.utc(2026, 1, 11, 12, 0, 0)
      end

      it "supports fractional days" do
        expect(Clock.days_ago(0.5, from: base)).to eq Time.utc(2026, 1, 10, 0, 0, 0)
      end

      it "defaults to now" do
        allow(Clock).to receive(:now).and_return(base)
        expect(Clock.days_ago(1)).to eq Time.utc(2026, 1, 9, 12, 0, 0)
      end
    end

    describe ".elapsed" do
      it "returns seconds" do
        expect(Clock.elapsed(base, base + 90)).to eq 90
      end

      it "accepts a DateTime" do
        expect(Clock.elapsed(DateTime.new(2026, 1, 10, 12, 0, 0), base + 90)).to eq 90
      end
    end

    describe ".older_than?" do
      it "is true when more than the given seconds have elapsed" do
        expect(Clock.older_than?(base, 60, as_of: base + 61)).to be true
      end

      it "is false when within the given seconds" do
        expect(Clock.older_than?(base, 60, as_of: base + 60)).to be false
      end
    end

    describe ".coerce" do
      it "returns nil for nil" do
        expect(Clock.coerce(nil)).to be_nil
      end

      it "returns a Time unchanged" do
        expect(Clock.coerce(base)).to equal base
      end

      it "converts a DateTime" do
        expect(Clock.coerce(DateTime.new(2026, 1, 10, 12, 0, 0))).to eq base
      end

      it "converts a Date to midnight UTC" do
        expect(Clock.coerce(Date.new(2026, 1, 10))).to eq Time.utc(2026, 1, 10)
      end

      it "parses a String" do
        expect(Clock.coerce("2026-01-10T12:00:00Z")).to eq base
      end
    end

    describe ".format_utc" do
      it "formats in UTC" do
        expect(Clock.format_utc(Time.parse("2022-02-14T15:18:00+14:00"))).to eq "2022-02-14T01:18:00+00:00"
      end

      it "does not mutate the time it is given" do
        time = Time.parse("2022-02-14T15:18:00+14:00")
        expect { Clock.format_utc(time) }.to_not change { time.utc_offset }
      end

      it "returns nil for nil" do
        expect(Clock.format_utc(nil)).to be_nil
      end
    end
  end
end
