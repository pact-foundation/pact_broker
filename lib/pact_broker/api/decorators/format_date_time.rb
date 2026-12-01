require "pact_broker/clock"
module PactBroker
  module Api
    module Decorators
      module FormatDateTime
        def self.call(date_time)
          date_time = Sequel.string_to_datetime(date_time) if date_time.is_a?(String)
          Clock.format_utc(date_time)
        end

        def format_date_time(date_time)
          FormatDateTime.call(date_time)
        end
      end
    end
  end
end
