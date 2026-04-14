require "rails_helper"

RSpec.describe DispatchRecipientJob, type: :job do
  let(:campaign) { Campaign.create!(title: "Test Campaign", total_count: 3, status: :processing) }
  let(:recipient) { campaign.recipients.create!(name: "Alice", email: "alice@example.com") }

  before do
    allow_any_instance_of(DispatchRecipientJob).to receive(:sleep)
  end

  context "when delivery succeeds" do
    before do
      allow_any_instance_of(DispatchRecipientJob).to receive(:rand).with(100).and_return(50)
      allow_any_instance_of(DispatchRecipientJob).to receive(:rand).with(1..3).and_return(1)
    end

    it "updates recipient status to sent" do
      perform_enqueued_jobs do
        DispatchRecipientJob.perform_later(recipient.id)
      end

      recipient.reload
      expect(recipient.status).to eq("sent")
      expect(recipient.delivered_at).to be_present
      expect(recipient.attempt_count).to eq(1)
    end

    it "increments campaign sent counter atomically" do
      perform_enqueued_jobs do
        DispatchRecipientJob.perform_later(recipient.id)
      end

      campaign.reload
      expect(campaign.sent_count).to eq(1)
    end

    it "marks campaign as completed when all recipients are processed" do
      r1 = campaign.recipients.create!(name: "Bob", email: "bob@example.com")
      r2 = campaign.recipients.create!(name: "Carol", email: "carol@example.com")

      perform_enqueued_jobs do
        DispatchRecipientJob.perform_later(recipient.id)
        DispatchRecipientJob.perform_later(r1.id)
        DispatchRecipientJob.perform_later(r2.id)
      end

      campaign.reload
      expect(campaign.status).to eq("completed")
      expect(campaign.completed_at).to be_present
      expect(campaign.sent_count).to eq(3)
    end
  end

  context "when delivery fails" do
    before do
      allow_any_instance_of(DispatchRecipientJob).to receive(:rand).with(100).and_return(5)
      allow_any_instance_of(DispatchRecipientJob).to receive(:rand).with(1..3).and_return(1)
    end

    it "updates recipient status to failed with error message" do
      perform_enqueued_jobs do
        DispatchRecipientJob.perform_later(recipient.id)
      end

      recipient.reload
      expect(recipient.status).to eq("failed")
      expect(recipient.error_message).to be_present
      expect(recipient.attempt_count).to eq(1)
    end
  end

  it "skips already processed recipients (idempotency)" do
    recipient.update!(status: :sent, delivered_at: Time.current, attempt_count: 1)

    perform_enqueued_jobs do
      DispatchRecipientJob.perform_later(recipient.id)
    end

    recipient.reload
    expect(recipient.attempt_count).to eq(1)
  end
end
