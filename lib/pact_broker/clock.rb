require "time"
require "date"

module PactBroker
  # The single place for time arithmetic and coercion.
  #
  # Everything here works in (and returns) ::Time, and every offset is in
  # explicit units, so callers never need to know that Time arithmetic is in
  # seconds while Date/DateTime arithmetic is in days.
  module Clock
    extend self

    SECOND = 1
    MINUTE = 60 * SECOND
    HOUR = 60 * MINUTE
    DAY = 24 * HOUR

    def now
      Time.now
    end

    def seconds_ago(seconds, from: now)
      from - seconds
    end

    def minutes_ago(minutes, from: now)
      from - (minutes * MINUTE)
    end

    def days_ago(days, from: now)
      from - (days * DAY)
    end

    def seconds_from(seconds, from: now)
      from + seconds
    end

    def minutes_from(minutes, from: now)
      from + (minutes * MINUTE)
    end

    def days_from(days, from: now)
      from + (days * DAY)
    end

    # Elapsed seconds between two times
    def elapsed(from_time, to_time = now)
      coerce(to_time) - coerce(from_time)
    end

    def older_than?(time, seconds, as_of: now)
      elapsed(time, as_of) > seconds
    end

    # A plain Date (no time or zone) is taken as midnight UTC.
    # @param value [Time, DateTime, Date, String, nil]
    # @return [Time, nil]
    def coerce(value)
      case value
      when nil then nil
      when Time then value
      when String then Time.parse(value)
      when DateTime then value.to_time
      when Date then Time.utc(value.year, value.month, value.day) # a bare date has no zone, assume UTC like Sequel.typecast_timezone
      else value.to_time
      end
    end

    # ISO 8601 / RFC 3339 in UTC, eg 2022-02-14T01:18:00+00:00
    def format_utc(value)
      time = coerce(value)
      time&.getutc&.strftime("%Y-%m-%dT%H:%M:%S%:z")
    end
  end
end
