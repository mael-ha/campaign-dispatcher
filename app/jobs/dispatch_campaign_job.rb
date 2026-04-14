class DispatchCampaignJob < ApplicationJob
  queue_as :default

  def perform(campaign_id)
    campaign = Campaign.find(campaign_id)
    campaign.dispatch!
  rescue ActiveRecord::RecordNotFound
    # Campaign was deleted between enqueue and execution — nothing to do
  rescue => e
    campaign&.update(status: :failed) if campaign&.processing?
    raise
  end
end
