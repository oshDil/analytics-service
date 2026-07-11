# Analytics Service

Ingests web analytics events from the frontend (`Front-End/src/api/analytics.js`)
and writes them into ClickHouse for Metabase dashboards. Write-only by
design — Metabase queries ClickHouse directly for charts, so this service
doesn't need read endpoints.

## Local ClickHouse setup

Homebrew's `clickhouse` cask is currently broken (fails macOS Gatekeeper, the
binary never even downloads). Use the official install script instead, which
fetches a working binary directly:

```bash
mkdir -p ~/clickhouse-local && cd ~/clickhouse-local
curl https://clickhouse.com/ | sh
./clickhouse server   # foreground; use nohup/tmux to background it
```

Data is stored under `~/clickhouse-local/` (wherever you ran `server` from).
HTTP interface listens on `localhost:8123` — `curl 'http://localhost:8123/?query=SELECT%201'`
should return `1`. This needs to be running before Analytics Service (or
Metabase, later) can connect.

For production, this would run in Kubernetes instead (see architecture doc —
"ClickHouse (self-hosted on Kubernetes)").

## Setup

```bash
npm install
cp .env.example .env   # point at your ClickHouse instance
```

Create the ClickHouse database/table:

```bash
./src/db/apply-schema.sh
```

(ClickHouse's HTTP interface rejects multi-statement requests, so this script
splits `schema.sql` and applies each statement separately — don't pipe
`schema.sql` straight into `curl`.)

## Run

```bash
npm start        # node src/index.js
npm run dev      # auto-restart on file changes
```

Server listens on `PORT` (default `4004`).

## API

| Method | Path         | Description                          |
|--------|--------------|----------------------------------------|
| POST   | `/analytics` | Ingest one analytics event             |
| GET    | `/health`    | Liveness/readiness check               |

### Event payload

```json
{
  "event_type": "page_viewed",
  "session_id": "b3f1...",
  "page": "/events/1001",
  "timestamp": "2026-07-11T10:00:00.000Z",

  "button": "view_event_details",
  "scroll_percent": 82,
  "duration_seconds": 14,
  "event_id": 1001,
  "status": "success"
}
```

`event_type`, `session_id`, `page`, and `timestamp` are required; everything
else is event-specific and optional. The full original payload is also
stored as-is in the `raw` column, so nothing is lost even for fields not
promoted to a typed column.

## Events captured (see Front-End's analytics.js)

| event_type            | Captures                                                          |
|------------------------|--------------------------------------------------------------------|
| `page_viewed`          | Every route change                                                  |
| `scroll_depth`         | Max scroll % reached on a page before navigating away              |
| `time_on_page`         | Seconds spent on a page before navigating away                     |
| `button_click`         | Key CTA clicks (view details, register, nav links)                 |
| `registration_attempt` | Attempted/succeeded/failed registrations, tied to a specific event |
| `low_seats_exposure`   | A viewer sees the "Almost full" badge on a low-seat event          |

`registration_attempt` and `low_seats_exposure` are the two metrics tied
directly to this platform's business logic (conversion funnel + scarcity
effect) rather than generic web analytics every project collects — see the
report's Web Analytics section for the reasoning.

## Dashboard queries

`dashboard_queries.sql` has the ClickHouse queries for the Metabase charts
the assignment asks for (top viewed pages, average session duration, most
clicked buttons, scroll depth) plus one for the `low_seats_exposure` /
`registration_attempt` differentiator metric. Point Metabase's ClickHouse
connector at this database and these become saved questions on a dashboard.

"Registrations per day" pulls from MySQL (Registration Service's
`registrations` table) instead — Metabase can query both sources on one
dashboard.

## CORS note

`navigator.sendBeacon` always sends credentialed requests, which the CORS
spec forbids combining with a wildcard `Access-Control-Allow-Origin`. This
service reflects the request's actual origin instead (`cors({ origin: true,
credentials: true })`) rather than using `CORS_ORIGIN=*` like the other
services — restrict this to the real frontend origin in production.
