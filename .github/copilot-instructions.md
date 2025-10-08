# Copilot / ChatGPT Project Instructions

Purpose
This Rails 8 application ingests uploaded .eml email files, parses sender‑specific formats to extract structured customer data, and persists both results and detailed processing logs. All parsing happens asynchronously via Sidekiq to keep the UI responsive and auditable.

High‑Level Goals
- Simple, extensible parser architecture (open for new senders; closed for modification of existing code).
- Robust logging + traceability (every attempt persisted, success or failure).
- Idempotent customer upsert keyed by email.
- Clear separation of concerns: upload, selection, parsing, persistence, logging, presentation.
- Comprehensive automated test coverage (services, jobs, models, parsers, controllers, views minimal happy path).

Technology Baseline
- Ruby 3.4.7, Rails 8.0.x
- PostgreSQL, Redis, Sidekiq (ActiveJob adapter)
- Active Storage for raw .eml retention
- mail gem for MIME parsing
- RSpec (+ factory_bot_rails, shoulda-matchers, SimpleCov)
- Kaminari for pagination
- sidekiq-cron (periodic cleanup)
- Docker / Compose for local + CI parity

Domain Models (intended columns)
1. EmailUpload
  - sender:string
  - subject:string
  - status:integer enum { queued, processing, success, failed }
  - error_message:text (nullable)
  - parsed_payload:jsonb (raw extracted hash)
  - has_one_attached :raw_file (the .eml)
2. Customer
  - name:string
  - email:string (index, unique or unique partial where not null)
  - phone:string
  - product_code:string
  - source_sender:string
  - source_subject:string
3. ParsingLog
  - email_upload:references
  - status:integer enum { success, failure }
  - extracted_data:jsonb
  - error_details:text
  - processed_by:string (parser class name)
  - filename:string
  - processed_at:datetime (default NOW)

Enumerations: prefer Rails enum with explicit integer mapping locked in a comment.

Service / Parser Architecture
- app/services/
  - parser_registry.rb (ParserRegistry)
  - parsers/base.rb (Parsers::Base)
  - parsers/fornecedor_a.rb (Parsers::FornecedorA)
  - parsers/parceiro_b.rb (Parsers::ParceiroB)
  - mail_processor.rb (MailProcessor)
  - email_process_job.rb (if not using app/jobs/; normally job stays in app/jobs/)

ParserRegistry
- Provides .fetch(domain_or_sender) -> parser class or nil.
- Internal mapping Hash { /regex_or_string/ => Parsers::Concrete }.
- Adding a new parser = create class + register in one place (no edits elsewhere).

Parsers::Base
- Class method .call(mail) returning Result object (Plain PORO or Dry::Monads style struct) with: success? boolean, data hash, errors array/messages.
- Provides protected helpers: extract_name, extract_email, extract_phone, extract_product_code, extract_subject (subject may come from mail.subject directly).
- Contract: If name/email/phone ALL missing => failure.
- Normalize data keys: :name, :email, :phone, :product_code, :subject, :raw (optional extra details per parser).

Concrete Parsers
- Implement parse_body(mail) or override call to fill data using Base helpers.
- Avoid side effects; no DB writes here.
- Must rescue only parser‑specific recoverable errors, re‑raising unexpected ones to be handled upstream.

MailProcessor
- Input: EmailUpload (with attached file) or a path/IO.
- Steps:
  1. Load raw .eml content -> Mail.read / Mail.new
  2. Determine sender (prefer envelope from; fallback to headers).
  3. Identify parser via ParserRegistry (match by domain or full address).
  4. Invoke parser .call(mail)
  5. Return structured Result (success/failure, parser_class, data, error(s)).
- Never persist directly (delegated to Job). Must not raise for known parse failures; instead return failure result.

Background Job (EmailProcessJob)
- Loads EmailUpload by id; exit if missing.
- Status flow: queued -> processing -> success/failed.
- Wrap in transaction when writing Customer + EmailUpload + ParsingLog.
- On success: upsert Customer (email key) + set EmailUpload.parsed_payload.
- On failure: set EmailUpload.error_message.
- Always create ParsingLog with all contextual data.
- Reprocessing: if invoked again, treat like fresh (append new log entry) but preserve historical logs.

Cleanup Job
- Runs daily via sidekiq-cron; deletes ParsingLog older than retention (ENV['LOG_RETENTION_DAYS'] default 30) using a batched delete.

Controllers & Views
- EmailUploadsController: new/create/index (upload multiple .eml). Enqueue job per file.
- CustomersController: index (paginated table) + show (optional).
- ParsingLogsController: index with filters (status, date range, parser) + show JSON details + rerun action (POST -> enqueue reprocess).
- Mount Sidekiq::Web at /sidekiq in development behind basic auth in production.
- Layout: Use Bootstrap (import via CDN first; later via assets if needed). Keep pages minimal.

Routes (conceptual)
resources :email_uploads, only: %i[index new create show] do
  post :reprocess, on: :member
end
resources :customers, only: %i[index show]
resources :parsing_logs, only: %i[index show]
require 'sidekiq/web'
mount Sidekiq::Web => '/sidekiq' if Rails.env.development? || ENV['ENABLE_SIDEKIQ_WEB'] == 'true'

Active Storage
- Run rails active_storage:install migration early.
- Use disk locally, configurable (ENV). In Docker dev keep volume for persistence.

Error Handling & Logging
- Use Rails.logger for operational logs; ParsingLog for domain parsing attempt history.
- Do not swallow unexpected exceptions; Job should catch, mark failed, log error_details with backtrace (trim to reasonable length), then re-raise or notify.

Testing Guidelines
- Parsers: given sample .eml fixtures (complete & partial) assert extracted fields and failure when contact info absent.
- MailProcessor: parser selection (mock registry or use real), result integrity.
- EmailProcessJob: status transitions, customer upsert (change of phone updates), log creation, failure path.
- Models: validations, enum values, associations, JSON defaults.
- Controllers: happy path requests, pagination presence, filtering.
- System tests (optional) for upload -> success path.
- Use factories; avoid hitting external services.
- Maintain >90% coverage with SimpleCov.

Coding Conventions
- Ruby style: prefer RuboCop defaults (add config later). Freeze string literals (magic comment) if enabled.
- Service objects: single public entrypoint .call returning clear Result.
- Avoid multi-responsibility classes; extract helpers if service exceeds ~120 LOC.
- Use early returns for guard clauses.
- Prefer keyword arguments for clarity.
- Use Safe Navigation (&.) over complex conditionals.
- Avoid metaprogramming for simple mapping; explicit registry hash is fine.

Result Object Pattern
Simple Struct or value object: Result = Struct.new(:success, :data, :errors, :parser) with predicate success?. Keep data as symbolized hash. Failure: data may be {}.

Adding a New Parser (Checklist)
1. Create app/services/parsers/<snake_name>.rb inheriting Parsers::Base.
2. Implement extraction in #call or #parse_body.
3. Register in ParserRegistry (add mapping constant or method entry).
4. Add RSpec spec with success + failure scenarios using new .eml fixtures.
5. Add sample .eml fixtures under spec/fixtures/emails/<parser_key>/.
6. Update README (Supported Senders section).
7. (Optional) Add integration test uploading new sample.

Reprocessing Flow
- Users click Reprocess on EmailUpload -> controller enqueues EmailProcessJob again -> new ParsingLog appended; EmailUpload status updated; previous logs untouched.

Performance / Scalability Notes
- Keep .eml file reading streaming if large (IO.binread acceptable for typical sizes).
- Add DB indexes: email_uploads(status), customers(email unique), parsing_logs(processed_at), parsing_logs(status).
- Batch cleanup with find_in_batches or single delete_all range condition.

Security / Safety
- Validate content type and extension (.eml) at upload; store original filename.
- Sanitize or escape displayed JSON (use simple_format / code block) in logs view.
- Restrict Sidekiq Web with auth in non-dev.

Environment Variables (examples)
- REDIS_URL
- LOG_RETENTION_DAYS=30
- DATABASE_URL (for production / CI)
- RAILS_MAX_THREADS, WEB_CONCURRENCY (puma tuning)

Docker / Compose Expectations
- Services: web (Rails), worker (Sidekiq), postgres, redis.
- Bind mount app source in dev, precompile assets only in production build stage.

CI Expectations
- Workflow: bundle install (cached), rubocop, brakeman (if added), rspec, upload coverage artifact.

AI Usage Guidance
When requesting code generation:
- Specify the layer (model, parser, service, job, controller, spec).
- Provide target file path if adding/modifying.
- Prefer incremental changes; avoid rewriting whole files unless necessary.
- Maintain registry & base class contracts.
- Never embed secrets or real credentials.
- Follow naming patterns already established.

Prompts Examples
- Add migration for ParsingLog with described columns.
- Implement Parsers::FornecedorA using provided body structure (paste example snippet) to extract phone & product code.
- Write RSpec spec for EmailProcessJob covering success + failure.

Anti-Patterns to Avoid
- Hard-coding sender-specific logic inside MailProcessor (must live in parser classes only).
- Mixing ActiveRecord persistence inside parser classes.
- Using global state for registry (keep within class scope constant / method).
- Silent rescues without logging.

Definition of Done (feature level)
- Code + specs passing + docs (README or inline YARD comments) + registry updated + no RuboCop offenses (once RuboCop integrated).

Future Enhancements (not immediate)
- Webhook endpoint for inbound email (e.g., SES, Mailgun) to create EmailUpload automatically.
- Admin authentication layer.
- Export customers / logs as CSV.
- Notification on parse failure (email / Slack).

Keep this file updated as conventions evolve.
