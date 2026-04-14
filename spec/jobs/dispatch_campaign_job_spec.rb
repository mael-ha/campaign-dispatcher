require "rails_helper"

RSpec.describe DispatchCampaignJob, type: :job do
  let(:campaign) { Campaign.create!(title: "Test Campaign", total_count: 2) }

  before do
    campaign.recipients.create!(name: "Alice", email: "alice@example.com")
    campaign.recipients.create!(name: "Bob", email: "bob@example.com")
  end

  it "dispatches the campaign and enqueues recipient jobs" do
    expect {
      DispatchCampaignJob.perform_now(campaign.id)
    }.to have_enqueued_job(DispatchRecipientJob).exactly(2).times

    campaign.reload
    expect(campaign.status).to eq("processing")
    expect(campaign.dispatched_at).to be_present
  end

  it "skips non-dispatchable campaigns" do
    campaign.update!(status: :processing)

    expect {
      DispatchCampaignJob.perform_now(campaign.id)
    }.to raise_error("Campaign is not dispatchable")
  end

  it "handles deleted campaigns gracefully" do
    campaign_id = campaign.id
    campaign.destroy!

    expect {
      DispatchCampaignJob.perform_now(campaign_id)
    }.not_to raise_error
  end
end
