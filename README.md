# Toram Online Build Simulator

[![CI/CD Pipeline](https://github.com/Autsadayut-th/toramproject/actions/workflows/ci-cd.yml/badge.svg)](https://github.com/Autsadayut-th/toramproject/actions/workflows/ci-cd.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Flutter web / mobile app for **Toram Online** — plan builds, skills, and gear with calculators and libraries.

<!-- Add your live demo URL below -->
> **Live Demo:** [toramproject.vercel.app](https://toramproject.vercel.app/)

## Features

- **Build Simulator** — equipment, stats, save/load, AI-assisted recommendations (rules first, LLM for wording).
- **Skill Menu** — interactive skill trees and presets by weapon type.
- **Equipment / Monster / Map Libraries** — browse and filter game data.
- **AI Recommendations** — rule-based analysis with optional LLM explanation layer.
- **Critical Simulator** — simulate critical damage output.
- **Compare Builds** — side-by-side radar & stats table comparison.
- **Firebase Auth** — sign-in with Google and cloud persistence.
- **Dark / Light Theme** — toggle between themes from the app shell.

## What's in the repo

| Area | Role |
|------|------|
| `lib/` | Flutter UI and logic (build simulator, skill menu, libraries, auth shell, etc.) |
| `api/` | Vercel serverless handlers (e.g. `/api/recommend`) — Node.js |
| `assets/` | Game data (rules, icons, skill trees, items, …) |
| `docs/` | Design notes, including AI architecture |
| `test/` | Flutter widget & unit tests + API tests |

Deployment is oriented around **Vercel**: `vercel.json` builds the Flutter web app (`scripts/vercel-build.sh`) and routes `/api/*` to the API while SPA paths fall through to `index.html`.

## Requirements

- **Flutter** — SDK compatible with `environment.sdk` in `pubspec.yaml` (currently `^3.9.2`).
- **Node.js** — optional, for running API unit tests (`npm test` / `npm run test:api`).

## Quick Start

```bash
# Install Flutter dependencies
flutter pub get

# Run on your preferred device
flutter run

# Run on Chrome (web)
flutter run -d chrome
```

Configure Firebase for local runs if you use auth or Firestore (see FlutterFire / your `firebase_options.dart` setup).

## Testing

### Flutter tests

```bash
flutter test
```

### API tests (Node.js)

```bash
npm install
npm run test:api
```

## AI Recommendations & Vercel

The app calls an API endpoint at **`/api/recommend`** for AI-driven build suggestions. **Rule-based output is the source of truth**; the configured LLM provider adds a short summary and per-item explanations when keys and quotas allow.

### Environment variables

In **Vercel → Project → Settings → Environment Variables**, set:

**Providers (one or more):**

- `GEMINI_API_KEY` — Google AI Studio / Gemini  
- `GROQ_API_KEY` — [Groq console](https://console.groq.com/)  
- `OPENAI_API_KEY` — OpenAI  

**Optional tuning:**

- `AI_PROVIDER`: `auto`, `gemini`, `groq`, `openai`, or empty  
  - `auto` (default): tries **Gemini → Groq → OpenAI** in order  
  - A specific value uses only that provider  
- `GEMINI_MODEL` (default: `gemini-3.1-flash-lite-preview`)  
- `GROQ_MODEL` (default: `llama-3.1-8b-instant`)  
- `OPENAI_MODEL` (default: `gpt-4o-mini`)  
- `GEMINI_MAX_OUTPUT_TOKENS` (default: `128`, range `96`–`1024`)  
- `GEMINI_REQUEST_TIMEOUT_MS` (default: `15000`)  
- `GROQ_REQUEST_TIMEOUT_MS` (default: `10000`)  
- `OPENAI_REQUEST_TIMEOUT_MS` (default: `10000`)  
- `AI_RETRY_ATTEMPTS` (default: `2`)  
- `AI_TOTAL_TIMEOUT_MS` (default: `18000`)  
- `AI_CACHE_TTL_MS` (default: `300000`)  

### Provider selection & fallback

- Invalid `AI_PROVIDER` values result in fallback behavior from the API (no external LLM).  
- On failure (missing key, quota, timeout, model error, 503, etc.), **`auto` tries the next provider** in the chain.  
- If all configured providers fail, the app still receives **local rule-based recommendations** without LLM text.

### Free-tier friendly setup

1. Create a key at [Groq](https://console.groq.com/).  
2. Add `GROQ_API_KEY` in Vercel.  
3. Set `AI_PROVIDER=groq` or leave `auto` so Groq is used when Gemini is unavailable.

## Documentation

| Document | Description |
|----------|-------------|
| [`docs/ai_system_architecture.md`](docs/ai_system_architecture.md) | AI pipeline design (rule engine, analyzers, LLM explanation layer) |
| [`docs/API_SECURITY.md`](docs/API_SECURITY.md) | API security guidelines |
| [`docs/API_SECURITY_DEPLOYMENT.md`](docs/API_SECURITY_DEPLOYMENT.md) | Security deployment checklist |
| [`docs/API_SECURITY_EXAMPLES.md`](docs/API_SECURITY_EXAMPLES.md) | Security implementation examples |
| [`docs/CI_CD_RUNBOOK.md`](docs/CI_CD_RUNBOOK.md) | CI/CD pipeline runbook |
| [`docs/GITHUB_ACTIONS_SETUP.md`](docs/GITHUB_ACTIONS_SETUP.md) | GitHub Actions setup guide |
| [`docs/TESTING_GUIDE.md`](docs/TESTING_GUIDE.md) | Testing strategy & guide |
| [`docs/TESTING_QUICK_START.md`](docs/TESTING_QUICK_START.md) | Quick start for running tests |
| [`docs/custom_equipment_sync_qa_checklist.md`](docs/custom_equipment_sync_qa_checklist.md) | Custom equipment sync QA checklist |
| [`IMAGE_OPTIMIZATION_USAGE.md`](IMAGE_OPTIMIZATION_USAGE.md) | Image optimization guide |
| [`WEB_OPTIMIZATION_GUIDE.md`](WEB_OPTIMIZATION_GUIDE.md) | Web performance optimization guide |

## License

This project is licensed under the MIT License — see [LICENSE](LICENSE) for details.
