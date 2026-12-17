require "pact_broker/api/resources/pagination_methods"

module PactBroker
  module Api
    module Resources
      describe PaginationMethods do
        let(:resource_class) do
          Class.new do
            include PaginationMethods

            attr_reader :request

            def initialize(request)
              @request = request
            end
          end
        end

        let(:request) { double("request", query: query) }

        subject { resource_class.new(request).pagination_options }

        context "with no pagination parameters" do
          let(:query) { {} }

          it { is_expected.to eq({}) }
        end

        context "with page and size" do
          let(:query) { { "page" => "2", "size" => "50" } }

          it { is_expected.to eq(page_number: 2, page_size: 50) }
        end

        context "with pageNumber and pageSize" do
          let(:query) { { "pageNumber" => "2", "pageSize" => "50" } }

          it { is_expected.to eq(page_number: 2, page_size: 50) }
        end

        context "with only page" do
          let(:query) { { "page" => "2" } }

          it { is_expected.to eq(page_number: 2, page_size: 100) }
        end

        context "with only pageSize" do
          let(:query) { { "pageSize" => "50" } }

          it { is_expected.to eq(page_number: 1, page_size: 50) }
        end

        context "with page and pageSize" do
          let(:query) { { "page" => "2", "pageSize" => "500" } }

          it { is_expected.to eq(page_number: 2, page_size: 500) }
        end

        context "with pageNumber and size" do
          let(:query) { { "pageNumber" => "2", "size" => "500" } }

          it { is_expected.to eq(page_number: 2, page_size: 500) }
        end

        context "with both formats for the same parameter" do
          let(:query) { { "page" => "2", "pageNumber" => "3", "size" => "50", "pageSize" => "500" } }

          it "uses the page and size format" do
            is_expected.to eq(page_number: 2, page_size: 50)
          end
        end
      end
    end
  end
end
