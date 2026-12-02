require "simplecov"
require "simplecov-cobertura"

SimpleCov.formatters = [
  SimpleCov::Formatter::HTMLFormatter,
  SimpleCov::Formatter::CoberturaFormatter
]

SimpleCov.minimum_coverage 90

if ENV["SIMPLECOV_COMMAND_NAME"]
  SimpleCov.command_name ENV["SIMPLECOV_COMMAND_NAME"]
  case ENV["SIMPLECOV_COMMAND_NAME"]
  when "spec:quick"
    SimpleCov.minimum_coverage 92
  when "spec:slow"
    SimpleCov.minimum_coverage 92
  when "pact:v2:verify"
    SimpleCov.minimum_coverage 62
  end
end

SimpleCov.start do
  enable_coverage :branch
  enable_coverage :method
  skip "/db/"
  skip "/example/"
  skip "/spec/"
  skip "/tasks/"
  skip "/script/"
end
