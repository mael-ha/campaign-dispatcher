require "rails_helper"

RSpec.describe "Campaigns", type: :request do
  describe "POST /campaigns" do
    it "creates a campaign with recipients from textarea" do
      recipients_text = "Alice Johnson, alice@example.com\nBob Williams, bob@example.com\nCarol Davis, carol@example.com"

      expect {
        post campaigns_path, params: {
          campaign: { title: "Test Campaign" },
          recipients_text: recipients_text
        }
      }.to change(Campaign, :count).by(1)
        .and change(Recipient, :count).by(3)

      campaign = Campaign.last
      expect(campaign.title).to eq("Test Campaign")
      expect(campaign.status).to eq("pending")
      expect(campaign.total_count).to eq(3)
      expect(campaign.recipients.pluck(:email)).to contain_exactly(
        "alice@example.com", "bob@example.com", "carol@example.com"
      )
    end

    it "rejects a campaign with no recipients" do
      post campaigns_path, params: {
        campaign: { title: "Empty Campaign" },
        recipients_text: ""
      }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(Campaign.count).to eq(0)
    end

    it "rejects a campaign without a title" do
      post campaigns_path, params: {
        campaign: { title: "" },
        recipients_text: "Alice, alice@example.com"
      }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(Campaign.count).to eq(0)
    end
  end

  describe "POST /campaigns/:id/dispatch" do
    it "dispatches a pending campaign" do
      campaign = Campaign.create!(title: "Test", total_count: 1)
      campaign.recipients.create!(name: "Alice", email: "alice@example.com")

      expect {
        post start_dispatch_campaign_path(campaign)
      }.to have_enqueued_job(DispatchCampaignJob).with(campaign.id)

      expect(response).to redirect_to(campaign_path(campaign))
    end

    it "rejects dispatching a processing campaign" do
      campaign = Campaign.create!(title: "Test", status: :processing, total_count: 1)

      post start_dispatch_campaign_path(campaign)

      expect(response).to redirect_to(campaign_path(campaign))
      expect(flash[:alert]).to be_present
    end
  end
end
