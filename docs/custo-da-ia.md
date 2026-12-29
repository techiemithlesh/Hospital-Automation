# How much the AI costs — from the screens

For anyone who uses the panel and wants to answer the question that comes up most: **"how much
does the AI cost per client?"**, without opening SQL. The screens in the **Follow the agent**
section answer almost everything; this guide shows where to click.

They aren't in the side menu: open **AI agent › See all in AI** and look for the section about
following the agent. Both screens need the **manager or admin** role.

No price is written by hand here, because prices change. Every value you see comes from
`llm_calls.cost_cents`, calculated with the price table in the code itself.

## Usage and budget — the total for the period

Open **AI agent › See all in AI**, then **Usage and budget** (address `/app/ai/usage`, after your
installation's domain).

The screen shows:

- the **cost in the period** and the **average cost per turn**;
- the **monthly AI budget** card, with the month's spending limit. The spending month starts at
  midnight on the 1st in the **company's time zone**, not yours (#6149);
- the **Agent** and **Type of use** filters, which split the cost by agent and by AI item. That is
  how you find the item that uses the most. In the SQL runbook, the same split is the column
  `llm_calls.purpose`, if you need to go one level down.

This is the screen to answer "how much did I spend this month" and to see whether usage is getting
close to the limit.

When the product doesn't know the price of the model in use, the cost of those calls isn't counted
and the card warns that part of what the AI spent this month isn't included. With that warning on
the screen, the number shown is lower than the real one; also check the spending in your AI
provider's own panel.

## Runs — each call, one by one

Open **AI agent › See all in AI**, then **Runs** (address `/app/ai/runs`).

Each row is one call the AI made, with what worked and, when it failed, what happened. What helps
with cost:

- **Subscription or paid key:** when the ChatGPT subscription failed and the call went through the
  paid OpenAI key, the run shows a **subscription backup** badge and the **reason** (#6353). This is
  where you see whether an unexpected cost came from calls outside the subscription.

## Agent test — the cost of one test

Open **AI agent › Agents**, enter the agent and go to the **Test** tab (available once the agent has
a version). After each test, the panel shows **Tokens in/out** and the test's **Cost (cents)**
(#6768). Use it before putting a new prompt into production: the cost appears at once, without
waiting for the usage screen to refresh.

## Average cost of each conversation

The total per conversation ("how much does one client cost") combines turns with helper calls and
has no screen of its own today. The ready path is in the
[cost and latency runbook](runbooks/medir-custo-e-latencia-da-ia.md), **section 2**. To be clear:
that is SQL, run on the VPS.

---

## Summary

| Question | Where to click |
|---|---|
| How much did I spend this month? | **Usage and budget** |
| Which AI item uses the most? | **Usage and budget**, **Type of use** filter |
| Why did the cost go up today? | **Runs** (backup badge + reason) |
| How much does testing a prompt cost? | The agent's **Test** tab |
| How much does each conversation cost? | Cost runbook, section 2 (SQL) |
