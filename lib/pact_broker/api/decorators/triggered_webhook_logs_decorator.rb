require_relative "base_decorator"

module PactBroker
  module Api
    module Decorators
      class TriggeredWebhookLogsDecorator < BaseDecorator
        class WebhookExecutionDecorator < BaseDecorator
          property  :success
          property  :logs
          # Sequel now returns Time. Convert back to DateTime so the JSON is unchanged from before #1108.
          property  :created_at, as: :createdAt, getter: ->(represented:, **) { d = represented.created_at; d.is_a?(Time) ? d.to_datetime : d }
        end


        property :event_name, as: :eventName
        property :consumer_name, as: :consumerName
        property :provider_name, as: :providerName

        nested :triggeredWebhook, embedded: true do
          property :uuid
        end

        collection :webhook_executions, as: :executions, :class => PactBroker::Webhooks::Execution, :extend => WebhookExecutionDecorator

        link :self do | options |
          {
            title: "Triggered webhook logs",
            href: options[:resource_url]
          }
        end

        link :'pb:webhook' do | context |
          if represented.webhook
            {
              href: webhook_url(represented.webhook.uuid, context[:base_url]),
              title: "Webhook"
            }
          end
        end
      end
    end
  end
end
