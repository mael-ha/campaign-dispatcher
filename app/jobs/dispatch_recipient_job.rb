class DispatchRecipientJob < ApplicationJob
  queue_as :default

  FAILURE_MESSAGES = [
    "Provider timeout after 30s",
    "Invalid email address: mailbox not found",
    "Rate limit exceeded: retry after 60s",
    "SMTP connection refused by remote server"
  ].freeze

  retry_on StandardError, wait: 5.seconds, attempts: 2

  def perform(recipient_id)
    recipient = Recipient.find(recipient_id)
    return unless recipient.queued?

    sleep(rand(1..3))

    if rand(100) < 10
      recipient.mark_failed!(FAILURE_MESSAGES.sample)
    else
      recipient.mark_sent!
    end
  rescue ActiveRecord::RecordNotFound
    # Recipient was deleted between enqueue and execution
  end
end
