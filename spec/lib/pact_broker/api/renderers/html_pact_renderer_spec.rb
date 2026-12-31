require "pact_broker/api/renderers/html_pact_renderer"
require "timecop"

module PactBroker
  module Api
    module Renderers
      describe HtmlPactRenderer do

        before do
          ENV["BACKUP_TZ"] = ENV["TZ"]
          ENV["TZ"] = "Australia/Melbourne"
          PactBroker.configuration.enable_public_badge_access = true
          allow(PactBroker::Api::PactBrokerUrls).to receive(:pact_url).with("http://base", pact).and_return(pact_url)
          allow(PactBroker::Api::PactBrokerUrls).to receive(:matrix_for_pact_url).with(pact, "http://base").and_return(matrix_url)
          allow_any_instance_of(HtmlPactRenderer).to receive(:logger).and_return(logger)

          Timecop.freeze(created_at + 3)
        end

        after do
          ENV["TZ"] = ENV["BACKUP_TZ"]
          Timecop.return
        end

        let(:consumer_name) { "Consumer" }
        let(:provider_name) { "Provider" }
        let(:consumer_version_number) { "1.2.3" }
        let(:consumer) { double("consumer", name: consumer_name) }
        let(:provider) { double("provider", name: provider_name) }
        let(:consumer_version) { double("consumer version") }
        let(:created_at) { DateTime.new(2014, 02, 27) }
        let(:json_content) { load_fixture("renderer_pact.json") }
        let(:pact) do
          double("pact",
            json_content: json_content,
            consumer_version_number: consumer_version_number,
            consumer: consumer,
            provider: provider,
            consumer_version_tag_names: consumer_version_tag_names,
            created_at: created_at,
            consumer_version: consumer_version
            )
        end
        let(:consumer_version_tag_names) { ["prod", "master"] }
        let(:pact_url) { "/pact/url" }
        let(:matrix_url) { "/matrix/url" }
        let(:options) do
          {
            base_url: "http://base",
            badge_url: "http://badge"
           }
        end
        let(:logger) { double("logger").as_null_object }

        subject { HtmlPactRenderer.call(pact, options) }

        describe ".call" do
          it "renders the pact as HTML" do
            expect(subject).to include("<html>")
            expect(subject).to include("</html>")
            expect(subject).to include("<link rel='stylesheet'")
            expect(subject).to include("href='http://base/stylesheets/github.css'")
            expect(subject).to include("<pre><code")
            expect(subject).to include("&quot;method&quot;:")
            expect(subject).to match(/<h\d>.*Some Consumer/)
            expect(subject).to match(/<h\d>.*Some Provider/)
            expect(subject).to include("Date published:")
            expect(subject).to include("Thu 27 Feb 2014, 11:00am +11:00")
            expect(subject).to include("3 days ago")
            expect(subject).to match(/title.*Pact between Consumer and Provider/)
            expect(subject).to match(/prod, master/)
          end

          it "renders the badge image" do
            expect(subject).to include "<img src=\"http://badge\"/>"
          end

          it "renders a text area with the badge markdown" do
            expect(subject).to include "<textarea"
            expect(subject).to include "[![Consumer/Provider Pact Status](http://badge)](http://base)"
          end

          it "includes the matrix URL" do
            expect(subject).to include matrix_url
          end

          context "with markdown characters and an unbalanced parenthesis in an interaction" do
            let(:json_content) do
              {
                consumer: { name: consumer_name },
                provider: { name: provider_name },
                interactions: [
                  {
                    description: "Client.list_things(id=1)",
                    providerState: "a thing-like (object exists",
                    request: { method: "GET", path: "/things" },
                    response: { status: 200 }
                  }
                ]
              }.to_json
            end

            it "links the summary to the anchor of the interaction" do
              link_target = subject[/href="#([^"]*)"/, 1]
              anchor_name = subject[/<a name="([^"]*)"/, 1]
              expect(link_target).to eq "client_list_things_id_1_given_a_thing-like_object_exists"
              expect(anchor_name).to eq link_target
            end
          end

          context "with dodgey data" do
            let(:consumer_name) { '<script>alert("consumer");</script>' }
            let(:provider_name) { '<script>alert("provider");</script>' }
            let(:consumer_version_number) { '<script>alert("version");</script>' }
            let(:consumer_version_tag_names) { ['<script>alert("tag");</script>'] }

            it "does not contain the literal <script> anywhere except the badge markdown" do
              expect(subject).to_not include consumer_version_number
              expect(subject.scan(consumer_name).count).to eq 1
              expect(subject.scan(provider_name).count).to eq 1
              expect(subject).to include '[![<script>alert("consumer");</script>/<script>alert("provider");</script> Pact Status](http://badge)]'
            end
          end

          context "when enable_public_badge_access is false" do
            before do
              PactBroker.configuration.enable_public_badge_access = false
            end

            it "renders a message instructing the user to turn public access on" do
              expect(subject).to include "set `enable_public_badge_access` to true in the configuration"
            end
          end

          context "when the content is not a valid pact, but is still JSON" do
            before do
              allow(pact).to receive(:content_hash).and_return(content_hash)
            end

            let(:json_content) { "[1]" }
            let(:content_hash) { [1] }

            it "includes a dismissive title" do
              expect(subject).to include "A contract between Consumer and Provider"
            end

            it "includes a warning" do
              expect(subject).to include "Note:"
            end

            it "renders the JSON in HTML" do
              expect(subject).to match(/\[\s+1\s+\]/m)
            end

            it "logs a warning" do
              expect(logger).to receive(:info).with(/Could not render.*NotAPactError/)
              subject
            end
          end
        end
      end
    end
  end
end