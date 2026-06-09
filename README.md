# AI Code Review Agent — Ruby

An automated pull request reviewer for GitHub, built with Ruby on Rails. When a pull request is opened or updated, the application receives a webhook, analyzes the code diff with an LLM, and posts a structured review comment directly on the PR.

## Features

- **GitHub webhook integration** with HMAC-SHA256 signature verification
- **Asynchronous processing** via Sidekiq and Redis
- **AI-powered code analysis** using Groq (Llama 3.3 70B)
- **Structured review output** across four review pillars
- **Persistent audit log** of every review in PostgreSQL

## Architecture

```mermaid
sequenceDiagram
    participant GitHub
    participant Rails as Rails API
    participant Redis as Redis / Sidekiq
    participant Worker as CodeReviewWorker
    participant Groq as Groq API

    GitHub->>Rails: POST /webhooks/github
    Rails->>Rails: Verify signature
    Rails->>Rails: Create CodeReview (pending)
    Rails->>Redis: Enqueue CodeReviewWorker
    Rails->>GitHub: 200 OK
    Redis->>Worker: Perform job
    Worker->>GitHub: Fetch PR file diffs
    Worker->>Groq: Analyze diff
    Groq->>Worker: Markdown review
    Worker->>GitHub: Post PR comment
    Worker->>Rails: Update CodeReview (completed)
```

## Tech Stack

| Layer | Technology |
|-------|------------|
| Framework | Ruby on Rails 8.1 |
| Language | Ruby 3.3.1 |
| Database | PostgreSQL |
| Background Jobs | Sidekiq + Redis |
| GitHub API | Octokit |
| AI Provider | Groq (`llama-3.3-70b-versatile`) |
| HTTP Client | Faraday |

## Review Pillars

Every AI review is structured into four sections:

1. **PR Reviewer** — Behavioral logic, regressions, and edge cases
2. **Security Checker** — OWASP risks, SQL injection, secrets, unsafe DB patterns
3. **Gas/Resource Optimization** — N+1 queries, memory bottlenecks, performance
4. **Architecture Feedback** — SOLID principles, abstractions, maintainability

## Prerequisites

- Ruby 3.3.1
- PostgreSQL
- Redis
- A [GitHub Personal Access Token](https://github.com/settings/tokens) with `repo` or `public_repo` scope
- A [Groq API key](https://console.groq.com)
- A tunnel tool for local development ([localtunnel](https://localtunnel.github.io/www/), [ngrok](https://ngrok.com/), or [Cloudflare Tunnel](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/))

## Installation

```bash
# Clone the repository
git clone <repository-url>
cd ai_agent_rails

# Install dependencies
bundle install

# Configure environment variables
cp .env.example .env
# Edit .env with your credentials

# Setup database
bin/rails db:create db:migrate
```

## Environment Variables

Copy `.env.example` to `.env` and configure:

| Variable | Description |
|----------|-------------|
| `DATABASE_USERNAME` | PostgreSQL username |
| `DATABASE_PASSWORD` | PostgreSQL password |
| `DATABASE_HOST` | PostgreSQL host (default: `localhost`) |
| `GITHUB_WEBHOOK_SECRET` | Random secret shared with GitHub webhook settings |
| `GITHUB_ACCESS_TOKEN` | GitHub PAT for reading PRs and posting comments |
| `GROQ_API_KEY` | Groq API key for AI analysis |
| `REDIS_URL` | Redis connection URL (default: `redis://localhost:6379/0`) |

Generate a webhook secret:

```bash
openssl rand -hex 32
```

> **Note:** PR comments are posted as the GitHub user who owns the PAT. Use a dedicated bot account if you want comments attributed to a separate identity.

## Running the Application

Start all three processes in separate terminals:

```bash
# Terminal 1 — Background job processor
bundle exec sidekiq

# Terminal 2 — Rails web server
bin/rails server

# Terminal 3 — Public tunnel (local development only)
npx localtunnel --port 3000
```

Verify the app is healthy:

```bash
curl http://localhost:3000/up
```

## GitHub Webhook Setup

1. Open your repository on GitHub → **Settings** → **Webhooks** → **Add webhook**
2. Configure the webhook:

| Field | Value |
|-------|--------|
| Payload URL | `https://<your-tunnel-url>/webhooks/github` |
| Content type | `application/json` |
| Secret | Same value as `GITHUB_WEBHOOK_SECRET` in `.env` |
| SSL verification | Enable |
| Events | **Pull requests** only |

3. Save and confirm **Recent Deliveries** returns `200 OK`

## Demo

With Sidekiq, Rails, and your tunnel running:

1. Open a new pull request on the configured repository
2. GitHub sends a `pull_request` webhook (`opened` or `synchronize`)
3. Within ~15 seconds, a structured AI review comment appears on the PR

Check review status in the database:

```bash
bin/rails runner "CodeReview.all.each { |cr| puts \"PR ##{cr.pr_number} | #{cr.status}\" }"
```

## Project Structure

```
app/
├── controllers/webhooks/
│   └── github_controller.rb    # Webhook endpoint + signature verification
├── models/
│   └── code_review.rb          # Review record + status validation
├── services/
│   └── ai_analyzer_service.rb  # Groq LLM integration
└── workers/
    └── code_review_worker.rb   # Async PR review pipeline

config/
├── initializers/sidekiq.rb     # Redis / Sidekiq configuration
└── routes.rb                   # POST /webhooks/github

db/
└── migrate/                    # CodeReview schema
```

## CodeReview Status Lifecycle

| Status | Description |
|--------|-------------|
| `pending` | Record created, waiting for Sidekiq |
| `processing` | Worker fetching diff and calling AI |
| `completed` | Review posted successfully |
| `failed` | Error occurred (see `analysis_result`) |

## API Endpoint

```
POST /webhooks/github
```

- Accepts GitHub `pull_request` events (`opened`, `synchronize`)
- Requires valid `X-Hub-Signature-256` header
- Returns `200 OK` on success, `401 Unauthorized` on invalid signature

## Troubleshooting

| Symptom | Solution |
|---------|----------|
| Webhook returns `403` | Tunnel blocking GitHub; try Cloudflare Tunnel instead of localtunnel |
| Webhook returns `401` | `GITHUB_WEBHOOK_SECRET` mismatch; restart Rails after updating `.env` |
| Status stays `pending` | Sidekiq is not running |
| `401 Bad credentials` | Regenerate `GITHUB_ACCESS_TOKEN` with correct repo scope |
| Groq API error | Verify `GROQ_API_KEY`; check rate limits at [console.groq.com](https://console.groq.com) |
| Comment shows as your account | Expected with PAT auth; use a bot account token to change author |

## Security

- Never commit `.env` or API keys to version control
- Rotate tokens if they are exposed
- Webhook signatures are verified on every request
- Use separate GitHub accounts/tokens for development and production

## License

This project is provided as-is for educational and demonstration purposes.
