module PactBroker
  module Api
    module Decorators
      module FormatDateTime
        # Sequel.datetime_class has been deprecated, defaults to Time
        # This from DateTime to Time as DateTime is deprecated
        DATE_TIME_CLASS = Time

        def self.call(date_time)
          if date_time.is_a?(String)
            Sequel.string_to_datetime(date_time).to_time.utc.to_datetime.xmlschema
          elsif date_time
            date_time.to_time.utc.to_datetime.xmlschema if date_time
          end
        end

        def format_date_time(date_time)
          FormatDateTime.call(date_time)
        end
      end
    end
  end
end
