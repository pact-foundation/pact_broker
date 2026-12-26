require_relative "migration_helper"

include PactBroker::MigrationHelper

Sequel.migration do
  no_transaction if PactBroker::MigrationHelper.postgres?

  # An interrupted concurrent build leaves an invalid index behind on Postgres. Sequel's indexes method
  # does not return invalid indexes, so a re-run drops and rebuilds them, and keeps the valid ones.
  up do
    if !mysql?
      if !indexes(:pact_publications).key?(:idx_pp_provider_created)
        alter_table(:pact_publications) do
          drop_index([:provider_id, :created_at], name: "idx_pp_provider_created", concurrently: true, if_exists: true) if postgres?
          add_index([:provider_id, :created_at], name: "idx_pp_provider_created", concurrently: postgres?)
        end
      end

      if !indexes(:verifications).key?(:idx_verifications_provider_lookup)
        alter_table(:verifications) do
          drop_index([:provider_id, :provider_version_id, :success, :wip, :pact_version_id], name: "idx_verifications_provider_lookup", concurrently: true, if_exists: true) if postgres?
          add_index([:provider_id, :provider_version_id, :success, :wip, :pact_version_id], name: "idx_verifications_provider_lookup", concurrently: postgres?)
        end
      end
    end
  end

  down do
    if !mysql?
      alter_table(:pact_publications) do
        drop_index([:provider_id, :created_at], name: "idx_pp_provider_created")
      end

      alter_table(:verifications) do
        drop_index([:provider_id, :provider_version_id, :success, :wip, :pact_version_id], name: "idx_verifications_provider_lookup")
      end
    end
  end
end
