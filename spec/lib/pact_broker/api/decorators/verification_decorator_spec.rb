require "pact_broker/api/decorators/verification_decorator"

module PactBroker
  module Api
    module Decorators
      describe VerificationDecorator do
        before do
          allow_any_instance_of(VerificationDecorator).to receive(:verification_triggered_webhooks_url).and_return("http://triggered-webhooks")
          allow_any_instance_of(VerificationDecorator).to receive(:pact_version_with_consumer_version_metadata_url).and_return("http://pact")
        end

        let(:verification) do
          instance_double("PactBroker::Domain::Verification",
            number: 1,
            success: true,
            provider_version_number: "4.5.6",
            provider_name: "Provider",
            consumer_name: "Consumer",
            test_results: { "arbitrary" => "json" },
            build_url: "http://build-url",
            pact_version_sha: "1234",
            execution_date: execution_date,
            provider_version_tags: provider_version_tags,
            verified_by_implementation: "Ruby",
            verified_by_version: "1234",
            verified_by_client_implementation: "go test",
            verified_by_client_version: "2.2.0",
            verified_by_client_test_framework: "pact-go")
        end

        let(:pact) do
          instance_double("PactBroker::Domain::Pact",
            name: "A name",
            provider_name: "Provider",
            consumer_name: "Consumer",
            consumer_version_number: "1.2.3",
            pact_version_sha: "1234",
          )
        end

        let(:execution_date) { Time.utc(2021, 9, 1, 0, 7, 21) }

        let(:provider_version_tags) { [instance_double(PactBroker::Domain::Tag, name: "prod", latest?: true)] }

        let(:options) { { user_options: { base_url: "http://example.org", pact: pact } } }

        let(:json) { VerificationDecorator.new(verification).to_json(options) }

        subject { JSON.parse json, symbolize_names: true }

        it "includes the success status" do
          expect(subject[:success]).to eq true
        end

        it "includes the verification date as an ISO 8601 date-time" do
          expect(subject[:verificationDate]).to eq "2021-09-01T00:07:21+00:00"
        end

        it "includes the provider version" do
          expect(subject[:providerApplicationVersion]).to eq "4.5.6"
        end

        it "includes the test results" do
          expect(subject[:testResults]).to eq(arbitrary: "json")
        end

        it "includes the build URL" do
          expect(subject[:buildUrl]).to eq "http://build-url"
        end

        it "includes a link to itself" do
          expect(subject[:_links][:self][:href]).to match %r{http://example.org/.*/verification-results/1}
        end

        it "includes a link to its pact" do
          expect(subject[:_links][:'pb:pact-version'][:href]).to eq "http://pact"
        end

        it "includes a link to the triggered webhooks" do
          expect(subject[:_links][:'pb:triggered-webhooks'][:href]).to eq "http://triggered-webhooks"
        end

        it "includes the framework that did the verification" do
          expect(subject[:verifiedBy][:implementation]).to eq "Ruby"
          expect(subject[:verifiedBy][:version]).to eq "1234"
        end
      end
    end
  end
end
