# Calendar setup per service

The list uses the registered services, with no second list of titles. `Set up [name]` opens Service, Hours, Google and Blocks. The name/duration form stays a separate operation. Google accounts and general rules come after the list, in collapsed sections.

The tabs keep their controls mounted. Moving between them doesn't save, doesn't turn services on and doesn't ask for a sync. Hours summarise day/date, time, duration and capacity; editing keeps the weekly schedule and exceptions by date. Additional options hold professionals, resources and time zone. Validation errors open the tab and the collapsed controls they refer to.

The destination calendar is identified first by name, then by account. Selected sources stay visible; other eligible sources are collapsed. Capacity is still per service: sharing a calendar doesn't create a global limit. Looking up times, booking, human confirmation, communication and publishing remain separate facts.

## Optional general title

A manager can set up to 80 characters in the **calendar area title**, in the general rules. Empty uses the word for `Appointments` in the interface language. Service names and the custom title are free text, never HTML or translation keys. No title is sent to the contexts of agents or reviewers.

`PATCH /api/v1/settings/agenda-apresentacao` accepts strictly `{ "title": "Consultations" }`. It requires a session and the `manager` role through the existing authorization, respects the write block during support sessions and uses the session's active organization. The body accepts neither an organization nor other settings. It writes only `organizations.settings.agenda_presentation.title`, keeping the other keys, including other keys of the presentation object. Empty writes `null`; there is no migration.

Comparing with the original settings on update prevents losing a concurrent write; no match returns 409 and asks to reload. A failed read, a missing organization or an incompatible settings format prevent saving. The audit records only that a custom title exists. The strict route for deadlines stays independent.

## Compatibility

This interface depends on calendars per service. It doesn't change the engine, schema, booking payloads, expected revisions, idempotency, calendar eligibility or contexts. Draft services stay inactive. Individual types stay in the previous flow. Read-only users don't gain manager operations.
