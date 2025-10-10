# C2S — Email-to-Customer Ingestion (Rails 8)

Overview
- Upload .eml email files.
- Auto-detect sender and parse key fields (name, email, phone, product_code, subject).
- Persist customers (idempotent by email), email uploads, and parsing logs.
- Process asynchronously with Sidekiq for responsiveness and full traceability.

Core Features
- Pluggable parsers via a simple registry (easy to add new senders).
- Full attempt history in ParsingLogs (success/failure with details).
- Customer upsert keyed by email.
- Active Storage retains the original .eml (downloadable from the UI).
- Filters and pagination across pages; CSV export for Customers.

Tech Stack
- Ruby 3.4.7, Rails 8.x
- PostgreSQL, Redis, Sidekiq
- Active Storage, mail gem
- RSpec (+ SimpleCov), FactoryBot, Shoulda Matchers
- Kaminari, sidekiq-cron
- Docker/Compose for local parity; GitHub Actions CI

Prerequisites
- Option A (Docker): Docker Desktop (includes Docker Compose)
- Option B (Local):
  - Ruby 3.4.7 (rbenv/asdf recommended)
  - Bundler 2.x
  - PostgreSQL 15+ (or use compose) and Redis 7+

Quick Start (Docker)
1) Build and start databases:
   - docker compose up -d postgres redis
2) Build and start the app (web + worker):
   - docker compose up -d --build web worker
3) Open the app:
   - http://localhost:3000
4) Sidekiq dashboard (development):
   - http://localhost:3000/sidekiq

Quick Start (Local)
1) Install gems:
   - gem install bundler -v "~> 2.6"
   - bundle install
2) Start Postgres and Redis (either locally or via Docker):
   - docker compose up -d postgres redis
3) Prepare the database:
   - DATABASE_URL=postgres://postgres:postgres@localhost:5432/c2_s_development \
     REDIS_URL=redis://localhost:6379/0 \
     bin/rails db:prepare
4) Run the web server:
   - bin/rails server -p 3000
5) Run the worker (separate shell):
   - REDIS_URL=redis://localhost:6379/0 bundle exec sidekiq
6) App is at http://localhost:3000 (Sidekiq UI at /sidekiq).

Testing It Quickly
- Sample .eml: public/samples/fornecedor_a.eml (also in spec/fixtures/emails/...)
- Upload via UI: http://localhost:3000/email_uploads/new
- After upload:
  - Check /sidekiq to see the job process.
  - See results at /email_uploads and detailed logs at /parsing_logs.
  - Customers at /customers (CSV export at /customers.csv).
- You can reprocess from the Email Upload show page or Logs show page.

How It Works (Flow)
1) Upload .eml -> EmailUpload created (status=queued) -> EmailProcessJob enqueued.
2) Sidekiq runs the job -> status=processing.
3) MailProcessor selects parser via ParserRegistry and extracts data.
4) On success: Customer upsert, EmailUpload updated (status=success, parsed_payload), ParsingLog created.
5) On failure: EmailUpload updated (status=failed, error_message), ParsingLog created.

Adding a New Parser
1) Create app/services/parsers/<name>.rb inheriting Parsers::Base.
2) Implement parse_body using Base helpers (extract_name/email/phone/product_code/subject).
3) Register it in ParserRegistry::MAPPINGS (pattern => "Parsers::<Class>").
4) Add fixtures under spec/fixtures/emails/<name>/ and a spec in spec/services/parsers/.
5) Update README (Supported Senders section) and optionally add a sample .eml in public/samples/.

Supported Senders (examples)
- Fornecedor A (domain matches fornecedor-a.com)
- Parceiro B (domain matches parceiro-b.com)

Environment Variables
- REDIS_URL (default dev: redis://localhost:6379/0)
- LOG_RETENTION_DAYS (default: 30)
- ENABLE_SIDEKIQ_WEB (non-dev: set to true to mount /sidekiq)
- SIDEKIQ_WEB_USERNAME, SIDEKIQ_WEB_PASSWORD (for /sidekiq basic auth in non-dev)
- DATABASE_URL (used in Docker/CI or local override)
- RAILS_MAX_THREADS (optional), WEB_CONCURRENCY (optional)

Running Tests
- Test framework: RSpec lives under `spec/` (requests, services, jobs, models, parsers, system, support helpers).
- Run entire suite: `bin/rails spec` (or inside Docker: `docker compose run --rm -e RAILS_ENV=test web bash -lc "bundle exec rspec"`).
- Coverage threshold: 90% line coverage enforced by SimpleCov.
- Request tests: `spec/requests/`
- Service + parser specs: `spec/services/`
- Jobs + models: `spec/jobs/`, `spec/models/`
- Fixtures & support helpers: `spec/fixtures/`, `spec/support/`

CI (GitHub Actions)
- Workflow at .github/workflows/ci.yml
- Boots Postgres + Redis, installs Ruby 3.4.7, runs db:prepare and rspec, then Brakeman

Sidekiq & Cron
- Sidekiq is the ActiveJob adapter (config/application.rb)
- Cron via sidekiq-cron loads config/sidekiq_schedule.yml
- CleanupParsingLogsJob deletes logs older than LOG_RETENTION_DAYS daily

Troubleshooting
- "You must use Bundler 2 or greater with this lockfile":
  - gem install bundler -v "~> 2.6" (or use rbenv/asdf Ruby 3.4.7) then bundle install
- Postgres connection errors in tests:
  - Ensure PGHOST=localhost PGUSER=postgres PGPASSWORD=postgres PGPORT=5432
  - Run: RAILS_ENV=test bin/rails db:prepare
- Jobs don’t run:
  - Start Sidekiq with the same REDIS_URL as the app, and ensure DB reachable
- Favicon doesn’t change:
  - Place files in public/ (icon.svg, icon.png, favicon.ico), update links in layout, hard refresh / new tab
- Upload parsing fails with unknown sender:
  - Ensure the Return-Path/From domain matches a registry entry (ParserRegistry)

Common Commands (Local)
- Start DBs only: docker compose up -d postgres redis
- Server: bin/rails server -p 3000
- Worker: REDIS_URL=redis://localhost:6379/0 bundle exec sidekiq
- DB prepare: bin/rails db:prepare
- Tests: bin/rails spec

Common Commands (Docker)
- Build app: docker compose build
- Start services: docker compose up -d postgres redis web worker
- Tail logs: docker compose logs -f web worker
- Stop: docker compose down
- Reset DB volume (careful): docker volume rm c2s_pgdata

Security Notes
- In production, protect /sidekiq with basic auth (ENABLE_SIDEKIQ_WEB=true and creds set)
- Sanitize displayed content by default; JSON rendered in code blocks in views

License
- Internal/demo project; add your preferred license if distributing.
