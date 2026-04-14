require "rails_helper"

RSpec.describe "Campaign dispatch", type: :system do
  it "creates a campaign and shows it in the list" do
    visit root_path

    click_link "New Campaign"

    fill_in "Title", with: "My Test Campaign"
    fill_in "recipients_text", with: "Alice, alice@test.com\nBob, bob@test.com"
    click_button "Create Campaign"

    expect(page).to have_content("My Test Campaign")
    expect(page).to have_content("2 recipients")
  end

  it "dispatches a campaign and shows real-time progress" do
    campaign = Campaign.create!(title: "Live Test", total_count: 3)
    campaign.recipients.create!(name: "Alice", email: "alice@test.com")
    campaign.recipients.create!(name: "Bob", email: "bob@test.com")
    campaign.recipients.create!(name: "Carol", email: "carol@test.com")

    visit campaign_path(campaign)

    expect(page).to have_content("0 of 3")

    accept_confirm do
      click_button "Dispatch"
    end

    expect(page).to have_content("3 of 3", wait: 15)
  end
end
