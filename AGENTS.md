# AGENTS.md — Pothole & Bump Map (always active)

## Project
Free, open mobile app that detects and maps potholes (çukur) and speed bumps/humps (tümsek).
Data sources: (1) automatic phone-sensor detection, (2) manual user reports.
Stack: Flutter (Dart), MapLibre, Supabase (PostgreSQL + PostGIS). Android first, iOS later via cloud CI (no Mac).
Budget rule: **every dependency and service must have a free tier. Never add a paid service without the owner's written approval.**

## Team model
- **Claude = CHIEF** (architect, planner, reviewer, only one allowed to approve and merge).
- **All other models = WORKERS** (implement exactly one task card each).
- The human owner decides product questions. Talk to the owner in **Turkish**; code, identifiers, commits in English.
Details: `.agents/rules/00-roles.md`.

## Read first
1. `docs/ARCHITECTURE.md` 2. `docs/ROADMAP.md` 3. your task card in `docs/tasks/`.

## Hard rules (everyone)
1. No work without a task card (`docs/tasks/T-xxx.md`). Workers only touch files listed in the card.
2. Do not change architecture, folder layout, dependencies or DB schema unless the card says so. Propose it to the Chief instead.
3. Never commit secrets (`.env`, service-role keys). Only the Supabase anon key may ship in the app.
4. Never store route history or personal data. See `.agents/rules/05-security-privacy.md`.
5. Every change needs tests or a written reason why not. `flutter analyze` and `flutter test` must pass.
6. When unsure, stop and ask the Chief. Do not guess.
