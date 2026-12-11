require "rack"
require "pact_broker/matrix/parse_query"

module PactBroker
  module Matrix
    describe ParseQuery do
      describe ".call" do
        let(:query) { "q[][pacticipant]=Foo&q[][version]=1.2.3&q[][pacticipant]=Bar&q[][version]=9.9.9" }

        subject { ParseQuery.call(query) }

        it "extracts the pacticipant names and respective versions" do
          expect(subject.first).to eq([
            PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Foo", pacticipant_version_number: "1.2.3"),
            PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Bar", pacticipant_version_number: "9.9.9")
          ])
        end

        context "with spaces" do
          let(:query) { "q[][pacticipant]=Name%20With%20Spaces&q[][version]=1%202" }

          it "works" do
            expect(subject.first).to eq [{pacticipant_name: "Name With Spaces", pacticipant_version_number: "1 2"}]
          end
        end

        context "with no q" do
          let(:query) { "foo" }

          it "returns an empty hash" do
            expect(subject.first).to eq([])
          end
        end

        context "with an incorrect param names" do
          let(:query) { "q[][wrong]=Foo&q[][blah]=1.2.3" }

          it "returns nil keys or values" do
            expect(subject.first).to eq [{}]
          end
        end

        context "with indexed selectors" do
          let(:query) { "q[10][pacticipant]=Baz&q[0][pacticipant]=Foo&q[0][version]=1.2.3&q[2][pacticipant]=Bar&q[2][latest]=true" }

          it "extracts the selectors in index order" do
            expect(subject.first).to eq([
              PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Foo", pacticipant_version_number: "1.2.3"),
              PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Bar", latest: true),
              PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Baz")
            ])
          end
        end

        context "with indexed ignore selectors" do
          let(:query) { "q[][pacticipant]=Foo&ignore[1][pacticipant]=Baz&ignore[0][pacticipant]=Bar" }

          it "extracts the ignore selectors in index order" do
            expect(subject.last[:ignore_selectors]).to eq([
              PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Bar"),
              PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Baz")
            ])
          end
        end

        context "with selectors that are not key/value sets" do
          let(:query) { "q[]=Foo&q[][]=Bar" }

          it "returns an empty selector for each" do
            expect(subject.first).to eq [{}, {}]
          end
        end

        context "with a single q value" do
          let(:query) { "q=Foo" }

          it "returns an empty selector" do
            expect(subject.first).to eq [{}]
          end
        end

        context "with no options specified" do
          let(:query) { "" }

          it "sets the defaults" do
            expect(subject.last).to eq(limit: "100", ignore_selectors: [])
          end
        end

        context "with just one status specified" do
          let(:query) { "success=true" }
          it "extracts the one status" do
            expect(subject.last).to include success: [true]
          end
        end

        context "with an array of statuses" do
          let(:query) { "success[]=true&success[]=false&success[]=" }
          it "extracts the statuses" do
            expect(subject.last).to include success: [true, false, nil]
          end
        end

        context "with success[]=" do
          let(:query) { "success[]=&foo=bar" }

          it "sets an array with a nil success" do
            expect(subject.last).to include success: [nil]
          end
        end

        context "with success=" do
          let(:query) { "success=&foo=bar" }

          it "sets an array with a nil success" do
            expect(subject.last).to include success: [nil]
          end
        end

        context "when latest is true" do
          let(:query) { "q[][pacticipant]=Foo&q[][latest]=true" }

          it "returns a selector with latest true" do
            expect(subject.first).to eq [{ pacticipant_name: "Foo", latest: true }]
          end
        end

        context "when global latest is true" do
          let(:query) { "q[][pacticipant]=Foo&latest=true" }

          it "returns options with latest true" do
            expect(subject.last).to include latest: true
          end
        end

        context "when latest is not true" do
          let(:query) { "q[][pacticipant]=Foo&q[][latest]=false" }

          it "returns a selector with no latest key" do
            expect(subject.first).to eq [{ pacticipant_name: "Foo" }]
          end
        end

        context "when there is a tag" do
          let(:query) { "q[][pacticipant]=Foo&q[][tag]=prod" }

          it "returns a selector with a tag" do
            expect(subject.first).to eq [{ pacticipant_name: "Foo", tag: "prod" }]
          end
        end

        context "when a limit is specified" do
          let(:query) { "limit=200" }

          it "sets the limit" do
            expect(subject.last[:limit]).to eq "200"
          end
        end

        context "when days is specified" do
          let(:query) { "days=7" }

          it "sets the days" do
            expect(subject.last[:days]).to eq 7
          end
        end

        context "when there are ignored selectors" do
          let(:query) { "q[][pacticipant]=Foo&q[][tag]=prod&ignore[][pacticipant]=Bar&ignore[][pacticipant]=Waffle&ignore[][version]=1" }

          it "sets the pacticipants to ignore" do
            expect(subject.last[:ignore_selectors]).to eq [
              PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Bar"),
              PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Waffle", pacticipant_version_number: "1")
            ]
          end
        end

        context "when the ignored selectors isn't a hash" do
          let(:query) { "q[][pacticipant]=Foo&q[][tag]=prod&ignore=1" }

          it "sets an empty array" do
            expect(subject.last[:ignore_selectors]).to eq []
          end
        end

        context "with the flat q[]key selector encoding (production shape)" do
          context "single selector" do
            let(:query) { "q[]pacticipant=Foo&q[]version=1" }

            it "parses one selector" do
              expect(subject.first).to eq [
                PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Foo", pacticipant_version_number: "1")
              ]
            end
          end

          context "multiple selectors, keys interleaved per selector" do
            let(:query) { "q[]pacticipant=Foo&q[]version=1&q[]pacticipant=Bar&q[]version=2" }

            it "groups each pacticipant with its version" do
              expect(subject.first).to eq [
                PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Foo", pacticipant_version_number: "1"),
                PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Bar", pacticipant_version_number: "2")
              ]
            end
          end

          context "multiple flat selectors, pacticipant-only" do
            let(:query) { "q[]pacticipant=Foo&q[]pacticipant=Bar&q[]pacticipant=Baz" }

            it "parses one selector per pacticipant" do
              expect(subject.first).to eq [
                PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Foo"),
                PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Bar"),
                PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Baz")
              ]
            end
          end

          context "all pacticipants then all versions (KNOWN FRAGILITY)" do
            # This query string is parsed by Rack::Utils.parse_nested_query, which builds
            # the params hash key-by-key as it scans the query left to right:
            #   - `q[]=` appends the value to the array at `q`
            #   - `q[key]=` sets `key` on the hash at `q`
            #   - `q[][key]=` appends a new hash to the array at `q`, then sets `key` on it
            #     (a fresh hash is started only when a `q[]key=` pair repeats a key that the
            #     "current" (last) hash in the array already has)
            # This spec uses the flat `q[]key=` encoding (no `[]` around the sub-key), which
            # is not one of Rack's documented forms above but is accepted by parse_nested_query
            # as shorthand for `q[][key]=`: each `q[]pacticipant=` / `q[]version=` pair is
            # merged into the last hash in the `q` array, and only starts a new hash when the
            # key it's setting is already present on that last hash. Because this query sends
            # pacticipant, pacticipant, version, version (rather than interleaving
            # pacticipant/version pairs per selector), the repeated `pacticipant` key forces a
            # new hash after "Foo", but the two `version` keys then land on the two most
            # recently started hashes ("Bar" and a new empty one) instead of pairing back up
            # with "Foo" and "Bar" as separate selectors. The grouping is an artifact of key
            # order in the query string, not of selector intent — hence "mis-groups" below.
            # Pinned as-is; flagged for the optimisation phase.
            let(:query) { "q[]pacticipant=Foo&q[]pacticipant=Bar&q[]version=1&q[]version=2" }

            it "mis-groups the selectors (documents current behaviour)" do
              expect(subject.first).to eq [
                PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Foo"),
                PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "Bar", pacticipant_version_number: "1"),
                PactBroker::Matrix::UnresolvedSelector.new(pacticipant_version_number: "2")
              ]
            end
          end
        end

        context "with a large number of selectors (cardinality tail)" do
          let(:query) { (1..5).map { |i| "q[][pacticipant]=P#{i}&q[][version]=#{i}" }.join("&") }

          it "parses one selector per pacticipant/version pair" do
            expect(subject.first.size).to eq 5
            expect(subject.first.last).to eq(
              PactBroker::Matrix::UnresolvedSelector.new(pacticipant_name: "P5", pacticipant_version_number: "5")
            )
          end
        end

        context "with a repeated top-level option key" do
          let(:query) { "environment=test&environment=prod" }

          it "keeps the last value (documents current behaviour)" do
            expect(subject.last[:environment_name]).to eq "prod"
          end
        end

        context "when there is a branch" do
          let(:query) { "q[][pacticipant]=Foo&q[][branch]=main" }

          it "returns a selector with a branch" do
            expect(subject.first).to eq [{ pacticipant_name: "Foo", branch: "main" }]
          end
        end

        context "when there is a per-selector environment" do
          let(:query) { "q[][pacticipant]=Foo&q[][environment]=production" }

          it "returns a selector with an environment" do
            expect(subject.first).to eq [{ pacticipant_name: "Foo", environment_name: "production" }]
          end
        end

        context "when there is a per-selector mainBranch" do
          let(:query) { "q[][pacticipant]=Foo&q[][mainBranch]=true" }

          it "returns a selector with main_branch true" do
            expect(subject.first).to eq [{ pacticipant_name: "Foo", main_branch: true }]
          end
        end

        context "when there is a top-level environment option" do
          let(:query) { "q[][pacticipant]=Foo&environment=production" }

          it "sets the environment_name option" do
            expect(subject.last[:environment_name]).to eq "production"
          end
        end

        context "when there is a top-level mainBranch option" do
          let(:query) { "q[][pacticipant]=Foo&mainBranch=true" }

          it "sets the main_branch option" do
            expect(subject.last[:main_branch]).to eq true
          end
        end

        context "when latest is present but empty" do
          let(:query) { "q[][pacticipant]=Foo&latest=" }

          it "does not set the latest option" do
            expect(subject.last).to_not have_key(:latest)
          end
        end

        context "when hash has edge cases" do
          subject { ParseQuery.selector_params(value) }

          describe "no keys" do
            let(:value) { Rack::QueryParser::Params.new({}) }

            it "returns the hash wrapped in an array" do
              expect(subject).to eq([value])
            end
          end

          describe "keys are not numeric" do
            let(:value) { Rack::QueryParser::Params.new({"10" => "bar", "foo" => "20"}) }

            it "returns the hash wrapped in an array" do
              expect(subject).to eq([value])
            end
          end
        end
      end
    end
  end
end
