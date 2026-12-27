# LearnLoop Pro

## Run in GitHub Codespaces

Keep compose.yaml, start.sh and .devcontainer/ at the repository root. Set GEMINI_API_KEY as a Codespaces secret scoped to this repository if you want live hints. Do not paste the key into a tracked file. Create a codespace on the main branch. Wait for the first image build. Go to Ports and open 8082 privately. If setup stops, run `bash start.sh` from the repository root. The script creates a local database password only on first run. Do not delete .env while reusing the database volume. After adding a secret, restart the codespace. The forwarded URL is for development. Use a separately verified Serverpod Cloud deployment for submission. Check your GitHub usage allowance and stop the codespace after testing.

**Education · Aryan Rathour · IIT Patna**  
Built with AI coding assistance. Update this line if there are teammates.

## Problem and approach

A score alone cannot distinguish a confident misconception from a guess. LearnLoop asks for a fraction sum and confidence, visualizes equal parts, offers bilingual coaching and checks the same skill with new numbers. A teacher can see which pattern to address first. This is a narrow classroom prototype about adding two unit fractions. It does not assess long-term mastery.

## Files

| Location | Purpose |
| --- | --- |
| START-HERE.md | Windows guide in Hindi |
| PITCH.md | Demo, submission copy and judging questions |
| flutter_app/lib/main.dart | Responsive Flutter Web interface and teacher polling |
| flutter_app/web/index.html | Flutter bootstrap source |
| server/web/ | Compiled Flutter release including local CanvasKit. Keep these files together. |
| server/bin/main.dart | Serverpod 4.2.0 web server, input checks and HTTP routes |
| server/lib/math.dart | Integer arithmetic and follow-up selection |
| server/lib/store.dart | PostgreSQL pool and Redis client |
| server/lib/coach.dart | Gemini REST client, hint cache, fallback and hourly cap |
| server/sql/001_rounds.sql | Automatic initial schema |
| server/test/integration.dart | Math tests and mocked model with real Redis |
| tests/check.py | Local API and idempotence smoke test |
| compose.yaml and server/Dockerfile | Local three-service stack |
| Offline.html | Separate original HTML backup. Local demo only. |

## Launch

Windows with Docker Desktop running: double-click Start-Windows.cmd. Or copy .env.example to .env, set a unique PGPASSWORD and optionally GEMINI_API_KEY. Never commit .env. Run these in the project root.

    docker compose up -d --build
    docker compose logs -f app

After startup visit http://localhost:8082/ in Chrome. Open two tabs, click MATH and set the same new code in each. Select Teacher in the second tab. Counts refresh every five seconds. Stop with docker compose down. The database volume persists. Keep the original password for later starts.

## Native development

The prebuilt web UI needs no Flutter SDK at runtime. For native server development, install Dart 3.14.5, PostgreSQL and Redis. Create an empty database and grant table creation to the app user. Set these variables on the **server process**. Native Dart does not read .env automatically.

| Variables | Values |
| --- | --- |
| PGHOST, PGPORT, PGDATABASE, PGUSER, PGPASSWORD | Defaults 127.0.0.1, 5432, learnloop, loop, empty |
| PGSSL | Defaults verifyFull. Set disable only for a trusted local database. |
| REDIS_HOST, REDIS_PORT, REDIS_USER, REDIS_PASSWORD | Defaults 127.0.0.1, 6379, empty, empty |
| REDIS_TLS | Defaults true. Set false for local non-TLS Redis. |
| GEMINI_API_KEY, GEMINI_MODEL | Server-side only. Select an available generateContent model. Default gemini-3.8-flash. |
| AI_HOURLY_CAP | Default 30 uncached requests per UTC hour per Redis instance. Provider billing limits should also be set. |

From server/ run dart pub get, dart analyze bin lib test, then dart bin/main.dart. POST /lab uses JSON with op and room. Operations are start, next, save, report, coach and status. No external API is needed for the rule-based lesson. Data sent to Gemini consists of a generated math problem, selected answer, pattern and language only. Do not put personal information in room codes.

To change the UI use Flutter 3.50.4. In flutter_app/ run flutter pub get and flutter build web --release --no-web-resources-cdn. Copy the contents of build/web/ into server/web/ and restart the server. Serve the app from the root path so /lab reaches the same origin. The server uses a pinned internal Serverpod protocol for HTTP-only routes. Review it and the deprecated Flutter Material import before upgrading SDKs.

## Testing

With the local app running, run python tests/check.py from the repository root. This creates one random test room. For the model contract test use an isolated disposable Redis server without real credentials, REDIS_TLS=false and GEMINI_API_KEY=local-mock. From server/ run dart --enable-asserts test/integration.dart. A MockClient intercepts the request. No live vendor call is made. For a real inference test set your own API key, restart and choose an uncached answer. Look for Gemini, then Gemini · Redis cache for a repeat. Built-in hint means no model response was used for that hint.

## Cloud handoff

Use your own Serverpod Cloud account. Check eligibility, region, networking, pricing and trial terms before provisioning. The local compose file is not deployed by Serverpod Cloud. Provide reachable TLS PostgreSQL and Redis endpoints separately. Set the above process environment variables via your hosting environment's secrets interface. Do not assume credentials will be mapped automatically. Do not put private settings in the public repository. From server/ with the Dart CLI on PATH:

    dart install serverpod_cloud_cli
    scloud auth login
    scloud launch

Follow the console prompts for your project. After linking and configuring secrets use scloud deploy for updates. Check logs for DB connectivity and open the actual web URL in a private window. Repeat the two-tab test. If hosting cannot inject these variables, adapt env() to the platform secret store before deploying. See https://docs.serverpod.dev/cloud/getting-started/launch . No cloud resources are included. The public repo, hosting and submission must correspond to real event work and timestamps.

## Limits and safeguards

No student identifiers are requested. A room code is a grouping key, not authorization. Anyone with a code can post and view aggregate counts. Demo only. Add authentication, abuse protection, request limits, retention policies and review of model output before real classroom use. Redis hints expire after 24 hours. A failed Redis call prevents new inference and falls back to built-in guidance. The app remains usable with PostgreSQL; unavailable PostgreSQL blocks startup. Rounds are deduplicated by room and client token. Numbers are attempts, not unique users. AI does not assign grades. Review any generated advice before teaching from it.
