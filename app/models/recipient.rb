class Recipient < ApplicationRecord
  belongs_to :campaign

  enum :status, { queued: 0, sent: 1, failed: 2 }, validate: true

  validates :name, :email, presence: true

  scope :ordered, -> { order(:created_at) }

  def mark_sent!
    update!(status: :sent, delivered_at: Time.current, attempt_count: attempt_count + 1)
    Campaign.update_counters(campaign_id, sent_count: 1)
    broadcast_status_update
    campaign.mark_complete!
  end

  def mark_failed!(message = "Delivery failed")
    update!(status: :failed, error_message: message, attempt_count: attempt_count + 1)
    Campaign.update_counters(campaign_id, failed_count: 1)
    broadcast_status_update
    campaign.mark_complete!
  end

  private

  def broadcast_status_update
    broadcast_replace_to campaign, target: dom_id,
      partial: "recipients/recipient", locals: { recipient: self }

    campaign.reload
    broadcast_replace_to campaign, target: "campaign_#{campaign_id}_progress",
      partial: "campaigns/progress", locals: { campaign: campaign }
    broadcast_replace_to campaign, target: "campaign_card_#{campaign_id}",
      partial: "campaigns/campaign_card", locals: { campaign: campaign }
  end

  def dom_id
    "recipient_#{id}"
  end
end
