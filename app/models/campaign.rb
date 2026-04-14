class Campaign < ApplicationRecord
  has_many :recipients, dependent: :destroy

  enum :status, { pending: 0, processing: 1, completed: 2, failed: 3 }, validate: true

  validates :title, presence: true

  scope :ordered, -> { order(created_at: :desc) }

  def dispatchable?
    pending? || failed?
  end

  def dispatch!
    raise "Campaign is not dispatchable" unless dispatchable?

    update!(status: :processing, dispatched_at: Time.current, completed_at: nil)
    recipients.queued.find_each do |recipient|
      DispatchRecipientJob.perform_later(recipient.id)
    end
  end

  def retry_failed!
    raise "No failed recipients to retry" unless failed_count > 0

    transaction do
      failed_recipients = recipients.failed
      count = failed_recipients.update_all(status: :queued, error_message: nil, delivered_at: nil)

      Campaign.update_counters(id, failed_count: -count)
      update!(status: :processing, completed_at: nil)
    end

    recipients.queued.find_each do |recipient|
      DispatchRecipientJob.perform_later(recipient.id)
    end
  end

  def mark_complete!
    completed_now = with_lock do
      reload
      next false unless processing?
      next false unless sent_count + failed_count >= total_count

      update!(status: :completed, completed_at: Time.current)
      true
    end

    broadcast_completion if completed_now
  end

  def progress_percentage
    return 0 if total_count.zero?
    ((sent_count + failed_count).to_f / total_count * 100).round
  end

  def processed_count
    sent_count + failed_count
  end

  private

  def broadcast_completion
    broadcast_replace_to self, target: "campaign_#{id}_progress",
      partial: "campaigns/progress", locals: { campaign: self }
    broadcast_replace_to self, target: "campaign_#{id}_actions",
      partial: "campaigns/actions", locals: { campaign: self }
    broadcast_replace_to self, target: "campaign_card_#{id}",
      partial: "campaigns/campaign_card", locals: { campaign: self }
  end
end
