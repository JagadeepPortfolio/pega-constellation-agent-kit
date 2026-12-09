# Blueprint scenario brief — <APPLICATION NAME>

Fill this in for any new project, then run `/pega-blueprint <this file>`.
Keep it in business language; Blueprint reads prose well.

---

## Application
- **Name:** <e.g. SwiftFix Field Services>
- **Purpose (≤ 64 chars — HARD LIMIT):** <one short line; detail goes below>
- **Industry:** <closest of Blueprint's list, or "Other">
- **Department:** <e.g. Field Service Operations>

## Business overview
<2–4 sentences: what the business does, who it serves, what to automate.>

## Workflows (these become case types — number them)
1. <Workflow — actors, key steps, approvals, outcome>
2. <…>
3. <…>

> Tip: name genuinely dependent work as a **child** ("… which creates a X request"),
> and batch/scheduled work as such ("each day, the system …") so Blueprint models it right.

## Personas (mark each: APP USER or NOT)
- <Role> — APP USER — <what they do in the app>
- <Role> — NOT an app user — <why: no login / registered by someone else / external>

> The curation step removes any persona that isn't an app user. Be explicit here so the
> agent doesn't have to guess (and doesn't miss a duplicate).

## Data objects
- Core: <Client, Order, …>
- **Reference / config (Blueprint won't infer these — list them):** <tax rate, discount
  config, region/metro, status catalogs, pricing bands …>

## Integrations (external systems over REST)
- **<SystemA>** — <what it provides> — owning data object: <e.g. Rating>
- **<SystemB>** — <what it provides> — owning data object: <e.g. Invoice>

## Deferred / future scope (design questions, NOT built)
- <new service line / multi-region / recurring contracts / …>

## Build-time reshapes to record (not done in Blueprint)
- <batch allocation, child cases, RBAC+ABAC, Live Data sourcing, reporting, decisioning>
