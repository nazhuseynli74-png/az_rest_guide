## Backend Setup

This folder contains Firebase Functions scaffolding for:

- Stripe payment intents for reservation deposits
- Stripe payment intents for sponsored promotion packs
- OpenAI-backed AI chat proxy for restaurant assistant
- Stripe webhook handling
- Offline queue sync intake
- Scheduled reservation reminders
- Scheduled campaign digests
- Sponsored placement rotation

### Required steps

1. Install dependencies:
   - `cd functions`
   - `npm install`
2. Create `.env` from `.env.example`
   - add `OPENAI_API_KEY`
   - optionally set `OPENAI_MODEL`
3. Set Firebase admin roles and custom admin claims where needed
4. Deploy:
   - `firebase deploy --only functions,firestore`

### AI Chat setup

The Flutter app now calls the callable function `aiChat` instead of sending the
OpenAI key from the client.

1. Copy `.env.example` to `.env`
2. Set:
   - `OPENAI_API_KEY=sk-...`
   - `OPENAI_MODEL=gpt-4.1-mini`
   - `OPENAI_PROJECT=` if your OpenAI project header is required
3. Deploy:
   - `firebase deploy --only functions:aiChat`

If `aiChat` is not deployed or OpenAI is not configured, the app falls back to
the local rule-based assistant response.

### Important note

Client-side Flutter code currently uses local fallback payment/offline flows.
To fully switch to production mode, the app should call these deployed callable
functions and use the webhook-confirmed payment state from Firestore.
