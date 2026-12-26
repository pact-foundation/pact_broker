describe "adding the WIP query optimization indexes", migration: true do
  let(:publications_index) { :idx_pp_provider_created }
  let(:verifications_index) { :idx_verifications_provider_lookup }

  def applied?(version)
    database[:schema_migrations].where(Sequel.like(:filename, "#{version}_%")).any?
  end

  def index_oid(name)
    database[:pg_class].where(relname: name.to_s).get(:oid)
  end

  before do
    PactBroker::TestDatabase.migrate(20260210)
  end

  context "when an interrupted run has already created the first index" do
    before do
      database.add_index(:pact_publications, [:provider_id, :created_at], name: publications_index)
    end

    it "creates the missing index" do
      PactBroker::TestDatabase.migrate(20260217)

      expect(database.indexes(:pact_publications)).to include(publications_index)
      expect(database.indexes(:verifications)).to include(verifications_index)
      expect(applied?(20260217)).to be true
    end

    it "keeps the existing index", skip: !::PactBroker::TestDatabase.postgres? do
      expect { PactBroker::TestDatabase.migrate(20260217) }.to_not change { index_oid(publications_index) }
    end
  end

  context "when an interrupted run has left an invalid index", skip: !::PactBroker::TestDatabase.postgres? do
    before do
      database.add_index(:pact_publications, [:provider_id, :created_at], name: publications_index)
      database[:pg_index].where(indexrelid: index_oid(publications_index)).update(indisvalid: false)
    end

    it "rebuilds the invalid index" do
      expect(database.indexes(:pact_publications)).to_not include(publications_index)

      PactBroker::TestDatabase.migrate(20260217)

      expect(database.indexes(:pact_publications)).to include(publications_index)
      expect(database.indexes(:verifications)).to include(verifications_index)
      expect(applied?(20260217)).to be true
    end
  end
end
