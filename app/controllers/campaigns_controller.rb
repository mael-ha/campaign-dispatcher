class CampaignsController < ApplicationController
  before_action :set_campaign, only: [ :show, :start_dispatch, :retry_failed ]

  def index
    @campaigns = Campaign.ordered
  end

  def show
  end

  def new
    @campaign = Campaign.new
  end

  def create
    @campaign = Campaign.new(campaign_params)
    recipients_data = parse_recipients(params[:recipients_text])

    if recipients_data.empty?
      @campaign.errors.add(:base, "Please add at least one recipient")
      render :new, status: :unprocessable_entity
      return
    end

    Campaign.transaction do
      @campaign.save!
      recipients_data.each do |data|
        @campaign.recipients.create!(name: data[:name], email: data[:email])
      end
      @campaign.update!(total_count: recipients_data.size)
    end

    respond_to do |format|
      format.turbo_stream {
        render turbo_stream: [
          turbo_stream.prepend("campaigns_list", partial: "campaigns/campaign_card", locals: { campaign: @campaign }),
          turbo_stream.replace("new_campaign", partial: "campaigns/new_campaign_button")
        ]
      }
      format.html { redirect_to @campaign, notice: "Campaign created successfully." }
    end
  rescue ActiveRecord::RecordInvalid
    render :new, status: :unprocessable_entity
  end

  def start_dispatch
    if @campaign.dispatchable?
      DispatchCampaignJob.perform_later(@campaign.id)
      redirect_to @campaign, notice: "Campaign dispatch started!"
    else
      redirect_to @campaign, alert: "Campaign cannot be dispatched."
    end
  end

  def retry_failed
    if @campaign.failed_count > 0
      @campaign.retry_failed!
      redirect_to @campaign, notice: "Retrying failed recipients..."
    else
      redirect_to @campaign, alert: "No failed recipients to retry."
    end
  end

  private

  def set_campaign
    @campaign = Campaign.find(params[:id])
  end

  def campaign_params
    params.require(:campaign).permit(:title)
  end

  def parse_recipients(text)
    return [] if text.blank?

    text.strip.split("\n").filter_map do |line|
      line = line.strip
      next if line.blank?

      parts = line.split(",").map(&:strip)
      next unless parts.length >= 2

      { name: parts[0], email: parts[1] }
    end
  end
end
