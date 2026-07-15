# PaceSense

PaceSense is a Spezi-based iOS app for **energy pacing** and PEM-aware self-management. It helps people with limited daily energy (fatigue, post-exertional malaise risk, boom–bust patterns) structure their day with check-ins, a transparent step budget, a plan timeline (events + medicines + optional phone-calendar sync), curated Learn cards, care contacts, and an AI Pace Coach that stays locked to pacing—not clinical care.

> **Not medical advice.** PaceSense does not diagnose, treat, prescribe, or replace clinicians or emergency services. Vital thresholds and Learn articles are demo/education stubs unless replaced with clinician-reviewed content.

Based on the [Stanford Spezi Template Application](https://github.com/StanfordSpezi/SpeziTemplateApplication).

---

## Who it’s for

- People managing **limited daily energy**, fatigue, or **PEM (post-exertional malaise)** risk
- Care partners who want a clear weekly pacing picture to discuss together
- Builders and demos of Spezi health apps (HealthKit, Scheduler, Account, SpeziLLM, EventKit)

**Primary goals**

1. Stay inside a sustainable energy envelope (steps goal + ceiling)
2. Keep morning/evening check-ins and planned activity visible on one timeline
3. Learn pacing fundamentals without replacing clinical education
4. Chat with a pacing-only coach that uses today’s live context
5. Share a weekly summary with chosen care contacts
6. Plan around real calendar busy times and optionally export PaceSense events to a separate phone calendar

---

## Features

### Tabs

| Tab | What you get |
|-----|----------------|
| **Dashboard** | Energy bank, weekly/month pacing, AI assists, Care Contacts, Alerts, Account |
| **Plan** | Day/week calendar, check-ins, events, medicines (former Meds tab lives here) |
| **Learn** | Curated education stubs |
| **Coach** | SpeziLLM pacing chat (OpenAI or Gemini) |

### Dashboard

- **Energy Bank** — today’s steps vs rule-based **goal** and **ceiling (budget)** from morning check-in (energy, sleep, PEM, planned intensity)
- Progress status: **No data** / **Below goal** / **In range** / **Over ceiling**
- Latest heart rate and optional HealthKit profile line (age / height / weight)
- **Weekly pacing** card — narrative insight, 7-day activity chart, recent check-ins
- Chart tap opens **Plan → Week**
- **Month at a glance** calendar with day pace status colors and day detail
- **AI pacing assists** — one-tap prompts into Coach (Plan my day, Morning briefing, Interpret week, Deepen insight)
- Toolbar: **Care Contacts**, **Alerts** inbox (unread badge), **Account** (when Firebase account is enabled)
- Share weekly summary with care contacts from the weekly card

### Plan (day calendar + medicines)

Former Meds tab is merged here—one place for schedule and doses.

- **Today / Week** modes and swipeable week day chips
- **Day timeline** (roughly 6:00–22:00) showing:
  - Morning & evening check-ins and weekly review tasks
  - User events (exercise, appointment, custom)
  - Medicine dose slots with **Taken**
  - **Phone calendar overlays** — read-only busy blocks from device calendars (when Calendar access is granted)
- Events **span their duration** on the grid; medicines stay fixed-size pins
- **Overlapping items** lay out in side-by-side columns
- **Edit / reschedule** — edit sheet; drag plan events on the timeline (snapped times); context-menu delete
- **Week agenda** — per-day events and dose counts; tap a day for timeline view
- **Calendar sync** (toolbar calendar icon) — optionally export PaceSense plan events to a dedicated **“PaceSense”** EventKit calendar on the phone
- **+ menu**
  - **Add event** — Exercise (Walk, Run, Bike, Swim, Yoga, Strength, Stretch, Other), Appointment, or Custom  
    - Exercise: duration + energy-load estimate (soft budget warning)  
    - Appointment / Custom: start + end times  
    - Recurrence: none / daily / weekdays / weekly  
    - Optional “Ask Coach about this plan”
  - **Add medicine**
- **Your medicines** section — up next, Taken, edit/delete
- Scheduled prompts:
  - Morning Energy Check-In
  - Evening Check-In
  - Weekly Pacing Review (Sunday)

> Rest windows are pacing **guidance** (and a Learn education stub). There is no separate scheduled “rest window” task on the Plan timeline.

### Check-ins

**Morning:** energy (0–10), sleep hours, PEM crash (yes / somewhat / no), planned intensity (rest / light / normal) → drives today’s step budget.

**Evening:** energy, overdid?, crash feeling, tomorrow intent, notes.

### Learn

- 12 curated **education stubs** (search + tag filters)
- Topics: pacing/PEM, energy budget, rest windows (education only), sleep, boom–bust, cognitive load, Coach safety, HealthKit privacy, when to see a clinician, first week, and more
- Article detail with **Ask Coach about this**
- Clearly labeled as demo stubs—not clinician-reviewed content by default

### Coach (Pace Coach)

- Chat via **OpenAI (GPT-4o)** or **Google Gemini 2.5 Flash** (SpeziLLM)
- API keys entered in-app and stored in **Keychain** (never commit keys)
- Live context: check-ins, steps/budget, today’s plan lines, optional meds next-reminder times, Health profile, and **phone calendar busy times** (day + week summaries when authorized)
- Suggestion chips (including calendar-aware prompts such as **Block movement**) plus pending prompts from Dashboard / Learn / Plan
- When Coach returns a structured plan, a **Suggested plan** widget lets you pick blocks and **Add to Plan** (optionally sync to the PaceSense phone calendar)
- Transcript persisted across tabs; Clear chat available
- Safety: pacing only—no diagnosis, labs, or medication dosing advice; redirects to clinician / Learn safety content

### Care Contacts

- Reachable from Dashboard toolbar (and Account overview)
- Defaults: Care Team, Caregiver Support, Crisis Resources (911 / 988 — crisis entry protected)
- First-time setup and pencil edit: name, role, org, phone, email, prefer text, weekly summary toggle
- Add custom contacts; Call / Text / Email once configured
- **Share weekly summary** — preview, pick recipients, Messages / Mail / copy / system share  
  (does **not** auto-message clinicians)

### Alerts

- Inbox with unread badge, mark read / dismiss
- **Urgent** demo thresholds (not clinical): high HR, high BP, out-of-range glucose (high or low) → may present an urgent sheet
- **Non-urgent:** medicine due; gentle movement nudge later in the day if under step goal
- Uses HealthKit vitals when available (iPhone; Watch samples when present)

### Account, HealthKit, Calendar, Firebase, notifications

| Area | Behavior |
|------|----------|
| **Account** | Email/password + Sign in with Apple when Firebase is on |
| **Firebase** | Disabled by default via scheme flag `--disableFirebase` (good for demos) |
| **HealthKit** | Steps, HR, body mass, height, blood pressure, glucose, DOB, biological sex |
| **Calendar (EventKit)** | Onboarding + Plan settings; read busy times; optional write to a PaceSense calendar |
| **Notifications** | Check-in nudges and scheduler / medicine-related alerts |
| **Background** | Fetch + processing; Spezi Scheduler BGTask `edu.stanford.spezi.scheduler.notifications-scheduling` |
| **Local storage** | Check-ins, plan events, meds, contacts, coach transcript, and calendar sync preference work without Firebase |

### Onboarding

1. Welcome  
2. How PaceSense helps (Dashboard / Plan / Learn / Coach overview)  
3. Account (skipped when Firebase is disabled)  
4. Consent  
5. HealthKit access  
6. Notifications  
7. **Calendar access** (skipped if already authorized)

Onboarding is the root view until complete (avoids sheet presentation issues on newer iOS simulators).

---

## Requirements

- macOS with **Xcode** (app targets **iOS 18.6+**)
- iPhone Simulator or device
- Optional: OpenAI and/or Gemini API key for Coach
- Optional: Calendar permission for busy-time overlays and phone sync
- Optional: Firebase project if you enable cloud account/storage

---

## Getting started

1. Clone this repository.
2. Open **`PaceSense.xcodeproj`** in Xcode.
3. Select the **PaceSense** scheme and an iPhone simulator.
4. Run (⌘R).

### Useful launch arguments

Already set on the shared scheme for demos:

- `--disableFirebase` — skip cloud account; local demo mode

Others:

- `--skipOnboarding` / `--showOnboarding`
- `--setupTestAccount` (needs Firebase)
- `--useFirebaseEmulator` (on device; emulator is used on simulator when Firebase is enabled)

### Coach API keys

In the Coach tab → **API Keys** → paste OpenAI and/or Gemini keys. Keys stay in Keychain. **Never commit API keys or secret plist values.**

---

## Project layout

```text
PaceSense.xcodeproj      # Xcode project
PaceSense/               # App sources
  Account/               # Account sheet / button / setup header
  Alerts/                # Alert inbox + vital evaluators
  Calendar/              # EventKit read + PaceSense calendar export
  Coach/                 # SpeziLLM chat, Suggested plan import, Keychain keys
  Contacts/              # Care contacts + weekly summary share
  Dashboard/             # Energy bank, weekly/month views, AI assist entry
  Firestore/             # Firebase configuration
  Health/                # Health profile formatting helpers
  Learn/                 # Education stubs
  Medications/           # Medication store + editor (UI via Plan)
  Onboarding/            # First-run flow (incl. Calendar permissions)
  Pacing/                # Check-in models/store
  Plan/                  # Day timeline, week agenda, events, evening check-in, calendar settings
  Resources/             # Consent, questionnaires, strings, assets
  Schedule/              # Spezi Scheduler tasks + morning / weekly forms
  SharedContext/         # Feature flags, storage keys
  Supporting Files/      # Info.plist, entitlements, GoogleService-Info
Vendor/SpeziLLM          # Vendored SpeziLLM (see note below)
```

`ScheduleView` is a thin wrapper around `PlanView`. Medicines are edited from Plan; there is no separate Meds tab.

---

## SpeziLLM vendor note

Xcode 26 / Swift 6.2+ can fail to build upstream SpeziLLM when OpenAPI generation uses `accessModifier: package`. PaceSense uses `Vendor/SpeziLLM` with:

`Sources/GeneratedOpenAIClient/openapi-generator-config.yaml` → `accessModifier: public`

See `Vendor/README.md` if present.

---

## Privacy & safety

- Health, calendar, and account data stay under Apple / Spezi / Firebase controls you configure
- Coach keys are device Keychain–backed
- Phone calendar export writes only to a dedicated PaceSense calendar (not your other calendars)
- Crisis contact entry is intended for emergency resources; the app does not replace 911 / local emergency services
- Always seek professional care for medical decisions

---

## License

MIT — see [LICENSE.md](LICENSE.md).  
Copyright notices follow the Stanford Spezi Template Application lineage unless otherwise noted.

---

## Acknowledgments

Built with [Stanford Spezi](https://spezi.stanford.edu) modules (Account, Onboarding, Consent, Contact, HealthKit, Scheduler, Questionnaire, Notifications, Views, Firebase, SpeziLLM, and related packages).
