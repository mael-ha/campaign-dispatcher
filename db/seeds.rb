puts "Creating seed data..."

# A completed campaign with mixed results (for demo)
completed = Campaign.create!(
  title: "Q4 Customer Satisfaction Survey",
  status: :completed,
  dispatched_at: 2.hours.ago,
  completed_at: 1.hour.ago
)

completed_recipients = [
  { name: "Sarah Chen", email: "sarah.chen@example.com", status: :sent },
  { name: "Michael Rivera", email: "m.rivera@example.com", status: :sent },
  { name: "Jennifer Park", email: "jennifer.park@example.com", status: :sent },
  { name: "Robert Kim", email: "robert.kim@example.com", status: :sent },
  { name: "Lisa Thompson", email: "l.thompson@example.com", status: :sent },
  { name: "James Wilson", email: "james.wilson@example.com", status: :sent },
  { name: "Maria Garcia", email: "maria.garcia@example.com", status: :sent },
  { name: "David Lee", email: "david.lee@example.com", status: :sent },
  { name: "Amanda White", email: "a.white@example.com", status: :sent },
  { name: "Chris Johnson", email: "c.johnson@example.com", status: :sent },
  { name: "Laura Martinez", email: "laura.martinez@example.com", status: :failed, error_message: "Provider timeout after 30s" },
  { name: "Kevin Brown", email: "kevin.brown@example.com", status: :failed, error_message: "SMTP connection refused by remote server" }
]

sent_count = 0
failed_count = 0

completed_recipients.each do |data|
  completed.recipients.create!(
    name: data[:name],
    email: data[:email],
    status: data[:status],
    delivered_at: data[:status] == :sent ? rand(30..90).minutes.ago : nil,
    error_message: data[:error_message],
    attempt_count: 1
  )
  data[:status] == :sent ? sent_count += 1 : failed_count += 1
end

completed.update!(sent_count: sent_count, failed_count: failed_count, total_count: completed_recipients.size)

# A pending campaign ready to dispatch (for live demo)
pending_campaign = Campaign.create!(title: "January Newsletter Follow-up")

[
  [ "Alice Johnson", "alice.johnson@example.com" ],
  [ "Bob Williams", "bob.williams@example.com" ],
  [ "Carol Davis", "carol.davis@example.com" ],
  [ "David Brown", "david.brown@example.com" ],
  [ "Emma Wilson", "emma.wilson@example.com" ],
  [ "Frank Miller", "frank.miller@example.com" ],
  [ "Grace Taylor", "grace.taylor@example.com" ],
  [ "Henry Anderson", "henry.anderson@example.com" ]
].each do |name, email|
  pending_campaign.recipients.create!(name: name, email: email)
end

pending_campaign.update!(total_count: pending_campaign.recipients.count)

puts "Seed data created!"
puts "  - 1 completed campaign (#{sent_count} sent, #{failed_count} failed)"
puts "  - 1 pending campaign (#{pending_campaign.total_count} recipients, ready to dispatch)"
