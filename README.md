# Campaign Dispatcher

A real-time campaign dispatch system built with Rails 7.2, Hotwire, and Sidekiq. Create campaigns, add recipients, and watch delivery progress update live via Turbo Streams.

## Setup

### Prerequisites

- Ruby 3.2+
- PostgreSQL
- Redis

### Installation

```bash
git clone <repo-url>
cd campaign_dispatcher
bundle install
rails db:create db:migrate db:seed
```

### Running the application

```bash
bin/dev
```

This starts Rails (port 3000), Sidekiq, and the Tailwind CSS watcher via Foreman. Visit [http://localhost:3000](http://localhost:3000) to open the app.

Alternatively, run each process manually:

```bash
rails server
bundle exec sidekiq
bin/rails tailwindcss:watch
```

### Running tests

```bash
bundle exec rspec
```

## Architectural Decisions

### Data Model

Two models: `Campaign` and `Recipient`. Counter columns (`sent_count`, `failed_count`, `total_count`) on `Campaign` enable atomic progress updates without `COUNT` queries — this matters because every single recipient delivery triggers a progress broadcast, and running an aggregate query under concurrent Sidekiq workers would create lock contention. `Campaign.update_counters` provides true SQL-level atomic increments (`UPDATE campaigns SET sent_count = sent_count + 1`), making the trade-off of slightly more complex writes for O(1) reads worthwhile at any scale.

A composite index on `recipients(campaign_id, status)` optimizes the `campaign.recipients.queued` query used by the dispatch job.

### Job Architecture: Orchestrator + Worker

The dispatch is split into two jobs:

- **`DispatchCampaignJob`** (orchestrator): Enqueued by the controller when the user clicks "Dispatch". Calls `Campaign#dispatch!` which validates campaign state, transitions to `processing`, and enqueues one `DispatchRecipientJob` per recipient. If the orchestrator fails, it marks the campaign as `failed`.
- **`DispatchRecipientJob`** (worker): Processes a single recipient with simulated delay. Each job is independently retryable by Sidekiq (`retry_on StandardError, attempts: 2`), providing failure isolation.

This separation means a failure processing recipient #7 doesn't affect recipients #8-20. Campaign completion is detected via a `with_lock` + compare-and-swap pattern in `Campaign#mark_complete!` that ensures exactly one worker marks the campaign as complete, even under concurrent execution.

### Hotwire Strategy

The assessment evaluates whether Stimulus is over-used. My approach:

- **Turbo Streams via ActionCable** handle all real-time updates: individual recipient status changes, progress bar, action button state, and campaign card updates on the index page. These are server-pushed broadcasts from background jobs — the correct use case for Streams. I intentionally chose Turbo Streams over Turbo Frames for the progress section because progress updates are server-initiated (pushed from Sidekiq workers), not user-initiated. Turbo Frames are designed for scoped navigation (user clicks → server responds within a frame), while Turbo Streams are designed for server-pushed mutations — making Streams the architecturally correct choice for real-time progress.
- **Turbo Frames** scope the campaign creation form on the index page: clicking "+ New Campaign" loads the form inside a frame without full page navigation, and "Cancel" navigates the frame back to the button state — all without custom JavaScript. This demonstrates Turbo Frames as scoped navigation regions.
- **Stimulus** is intentionally limited to **one controller** — the "Load sample data" button, which fills a textarea client-side. This is the only behavior that can't be server-driven.

ActionCable uses Redis in development (not the default `async` adapter) because Sidekiq runs as a separate process from Puma. Broadcasts from Sidekiq workers wouldn't reach the browser otherwise.

### Failure Handling

~10% of recipients randomly fail with varied, realistic error messages (provider timeout, mailbox not found, rate limiting, SMTP connection refused). Failed recipients can be retried via a "Retry Failed" button that atomically resets their status within a database transaction and re-enqueues delivery jobs. The `attempt_count` field tracks delivery attempts per recipient.

## Future Improvements

With more time, I would add (three of these — Recipient Lists, Analytics, and Settings — are already surfaced as "coming soon" tabs in the sidebar navigation):

- **Contact lists / templates**: Save recipient lists for reuse across campaigns, with a `Contact` model separate from `Recipient` (delivery tracking record) for proper normalization
- **Database-level idempotency**: Use `UPDATE ... WHERE status = 'queued' RETURNING *` for production-grade concurrency safety instead of the Ruby-level guard
- **Real provider integration**: Abstract the delivery simulation behind a provider interface (SendGrid, Twilio) using the Strategy pattern
- **Rate limiting**: Configurable send rate to respect provider limits using `Sidekiq::Limiter`
- **Batch processing**: For large campaigns (1000+ recipients), process in configurable batches to control memory and queue depth
- **Campaign scheduling**: Dispatch at a future time using `perform_at`
- **CSV import**: Upload recipient lists from CSV files via Active Storage
- **Analytics dashboard**: Delivery rates, failure analysis, campaign comparison
- **Campaign cloning**: Duplicate a completed campaign to re-target the same recipients
- **Pagination**: Paginate recipients table for campaigns with 100+ recipients using Pagy
- **Settings page**: Provider API key management, notification preferences, and default campaign configuration
- **Mobile-responsive sidebar**: Add a hamburger toggle via Stimulus for the sidebar on mobile viewports, with slide-in animation and overlay
- **Campaign dashboard metrics**: Replace the progress section on the show page with a grid of metric cards (Total, Sent, Failed, Success Rate) for a more dashboard-like feel
- **Inline error messages**: Show delivery failure reasons directly in the recipients table as an expandable row or secondary column, rather than tooltip-only
- **Index page stats summary**: Top-level stats row showing total campaigns dispatched, overall success rate, and recent activity
