# Routing by sender

Where it belongs: core. Identifying the sender and selecting the agent are shared infrastructure; with zero rules, the previous behavior is unchanged.

CONFIRMED in the code: `ai_routers.config.sender_routes` accepts up to 100 pairs of `phone` (country code, normalized to E.164) and `agent_id`. The router editor lets you add, remove and change the pairing. The PATCH requires admin and validates that the agents belong to the same organization. There is no schema change.

With one or more rules, the router works only by identity: it resolves the chat number the channel recorded on the last message received in the conversation (the WAHA message id), filtering by organization, channel and session. The phone on the contact's record isn't used, because it can be edited on the screen and by a data proposal. A chat without a number (`@lid`) uses the public fallback. A message claiming to be the secretary doesn't affect the choice. A number without a rule uses the required public fallback, which is different from the reserved agents. Intents, campaigns and sticky don't change this choice. Rules are read again on every turn, including follow-ups. Identifying by number doesn't replace additional authentication for sensitive actions. If the router can't be read, the turn is stopped instead of continuing with the session's agent.

The text classification test doesn't simulate the source. To validate, send messages from the authorized test numbers and look at the agent that actually ran. Don't open it to the public without also testing a sender with no rule. Before turning the router off or removing all the rules, review the channel's publications: the normal behavior returns.

Living System Checklist:
1. Input: `loadActiveRouter` and the last message received in the conversation (`messages.external_id` recorded by WAHA ingestion), tenant-aware.
2. Output: `resolveTurnAgent` chooses the published configuration by ID and company.
3. Audit: existing PATCH `ai.router_updated`; the real decision in `ai_router_decisions` by inbound-turn, intent `remetente_autorizado`.
4. Screen: the Routers editor and the agent's runs. Failures keep the worker's mechanism.
5. Entry: AI agent → Routers, existing.
6. Staying alive: retry/failure of the turn's job, with no generic fallback on an identity error.
7. Configuration: list in the editor and public fallback.
8. Continuity: existing operating policy/handoff after selection; no tool permission is widened.
9. Return: the operator reviews the chosen agent and fixes the pairing in the editor for the next turns.
10. Map: `docs/architecture/roteamento-remetente.architecture.json`.
