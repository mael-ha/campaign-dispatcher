module CampaignsHelper
  def progress_bar_color(campaign)
    if campaign.failed_count > 0 && campaign.sent_count == 0
      "bg-red-500"
    elsif campaign.failed_count > 0
      "bg-yellow-500"
    else
      "bg-green-500"
    end
  end
end
