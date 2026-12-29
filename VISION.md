# 🧭 Vision — DeskcommCRM (the base of Medbandhu)

> **The open source, WhatsApp-native sales operating system with AI agents.**
> This is the original project's positioning document, translated from Portuguese. Medbandhu is built on this code (MIT License).

---

## The name

**Deskcomm** comes from **Desk** + **comm** (commerce): **the sales desk**.
The idea behind the name: a business's whole sales operation (conversations, qualification, pipeline, after-sales) run from a single desk, by people and AI agents working together.

"CRM" in the name is the entry category, not the ceiling. DeskcommCRM is **more than a CRM**: it is the system where the sale happens.

## Where it came from and where it is going

The project started in 2026 as an operational CRM for **Brazilian e-commerce**: WhatsApp through WAHA, Nuvemshop integration, native privacy compliance. When the code was opened, the community decided otherwise: most adopters started running Deskcomm in **clinics, digital products, real estate, agencies and service providers**, any business that sells by talking.

The community's feature requests pushed the product towards what is its identity today: **AI agents that are more and more capable, integrated with the system through MCP, really operating the CRM**. E-commerce is still a first-class use case, but it is **one** vertical, not **the** product.

**The transition in one sentence:** from "e-commerce CRM with AI" to **"sales operating system with AI agents, for any business that sells on WhatsApp"**.

## What we believe about AI agents

1. **An agent that operates, not a decorative chatbot.** Our agent reads real context (history, profile, order), consults the tenant's knowledge base (RAG per organization), replies, qualifies, moves the lead in the pipeline, and is a **first-class assignee** in the system, with the same governance rules as a human agent.

2. **Agents that improve themselves.** The system is designed as a flywheel: resolved conversations become new knowledge in the RAG base; handoffs to people show where the agent can't reach yet; metrics and a budget per tenant close the loop. Each day of operation makes the agent better, with a **human gate** on the decisions that matter. This is the roadmap's central bet.

3. **MCP as the nervous system.** The whole CRM is offered as MCP tools, first to internal agents, then as a public contract. A business should be able to plug in the agent it wants (Claude, or whatever comes) and have it **operate** Deskcomm: create leads, reply to clients, book, look up orders. The CRM becomes infrastructure for agents.

4. **People in command.** Audited handoff, scope by role (RBAC), a queue with positions, an AI budget per organization. The agent's autonomy grows as governance proves that it gets things right.

## The pillars of the product

| Pillar | What it means in practice |
|---|---|
| **Native AI agents** | RAG per tenant, sentiment analysis, audited AI→human handoff, AI as assignee, budget per org |
| **CRM automated by AI** | The agent moves leads, applies tags, runs WHEN/IF/THEN automations; the pipeline moves by itself |
| **Tools for the sales team** | Real-time inbox, kanban with fractional indexing, customer 360, metrics per agent, automatic routing |
| **WhatsApp-native** | Multi-number WAHA, anti-ban, media, STOP detection |
| **Multi-niche by design** | Configurable `vocabulary` per pipeline (lead = Client/Patient/Buyer; won = Paid/Booked/Closed). The same core serves e-commerce, clinics, real estate and digital products |
| **Really self-hosted** | Your data on your VPS, one-command installation kit, self-healing `baseline.sql`, one-script update |
| **Native compliance** | Multi-tenant with RLS tested in CI, privacy by design (redact, data_request, anonymization), append-only audit |

## Positioning

**Entry category (anchor):** the **open source, self-hosted** alternative to closed WhatsApp service and sales platforms (Kommo, Octadesk, Intercom, Zendesk).

**Own category (flag):** **sales operating system with AI agents** (*AI Sales OS*). The incumbents sell a chat subscription with a bot attached; this project delivers a system where the AI agent is a native operator and the code is yours.

**One-liner:**
> Open-source AI sales OS: a self-hosted CRM where AI agents natively operate sales and support over WhatsApp — an open alternative to Kommo, Octadesk and Intercom.

**Audience:** businesses that sell on WhatsApp (e-commerce, clinics, real estate, digital products, agencies, services) and the dev/self-hosted community that installs it for themselves or for clients.

## The original project's model (no small print)

- **The software is 100% open source (MIT), complete, with no paid version.** The original project sells no subscription; whoever installs it can charge their own clients ([ADR-0004](docs/adr/0004-cobranca-do-revendedor.md)). No feature is locked.
- **It earns through infrastructure:** the original project is developed in partnership with **HostGator**; its recommended production path is their VPS (datacenter in São Paulo), installed by `hostgator-setup-kit` with one command.
- **The generic path is never sabotaged:** `docker compose` and the self-host kit work on any VPS. The partnership is the recommended path, never the only one.

## Communication principles

1. **Keyword first, jargon later.** In every public title: "open source", "AI agents", "WhatsApp", "CRM", "self-hosted" before any internal subsystem name.
2. **Show, don't describe.** A product screenshot/GIF in the first scroll of any page.
3. **Explicit anchor.** "Open source alternative to X" appears in GitHub's About, in the README and on the website.
4. **E-commerce is an example, not the definition.** When naming use cases, always use a multi-niche list ("e-commerce, clinics, real estate...").
5. **A transparent model.** The HostGator partnership and telemetry are stated in plain language in the README, never hidden.

## 3-year goal

To be the default answer to **"what is the best open source CRM with AI agents and WhatsApp?"**, with thousands of self-hosted instances running, an ecosystem of agents connected through public MCP, and a self-improvement flywheel that makes each instance sell better with each month of operation.

---

*Last reviewed in the original: 2026-09-29 (whoever installs can charge their own clients, ADR-0004). Before that: 2026-07-19 (repositioning from e-commerce to multi-niche / AI Sales OS).*
