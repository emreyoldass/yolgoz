---
trigger: always_on
description: Privacy, security and KVKK
---
# Security & privacy
- Anonymous auth only (Supabase anonymous sign-in). No names, emails, phone numbers.
- Store only discrete hazard events. Never store trips, routes, or continuous location traces.
- Do not log coordinates to analytics or crash reports.
- Ask location (and background location, notification) permission with a clear in-app explanation first; app must work in manual mode if denied.
- Provide in-app privacy notice (KVKK) and a "delete my data" action (deletes by `device_id`).
- Validate all input server-side (SQL constraints), rate-limit reports per device.
- Driver safety: no interaction that requires looking at the screen while moving; manual report buttons large, voice/passenger friendly, with a warning on first use.
