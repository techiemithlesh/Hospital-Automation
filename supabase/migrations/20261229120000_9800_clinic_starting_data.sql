-- manifest: Clinic starting data: a new company starts with the "Patient enquiries" pipeline, Consultation/Follow-up/Treatment and an English vocabulary, and the two AI playbooks are in English with keywords patients in India write. Existing pipelines and appointment types are not changed.
-- ---- clinic starting data ----
-- A new company starts with a patient enquiry pipeline and clinic appointment types,
-- instead of an online store's orders. The original's pipeline and types already in a
-- database are not touched.
create or replace function public.fn_seed_default_pipeline_for_org()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_pipeline_id uuid;
  v_position numeric := 1000;
  r record;
begin
  insert into public.crm_pipelines (organization_id, name, slug, is_default, position)
  values (new.id, 'Patient enquiries', 'patient_enquiries', true, 1000)
  returning id into v_pipeline_id;

  for r in
    select * from (values
      ('New enquiry',         'new_enquiry',         false, false, 'new'),
      ('Contacted',           'contacted',           false, false, 'contacted'),
      ('Understanding needs', 'understanding_needs', false, false, 'qualifying'),
      ('Consultation booked', 'consultation_booked', false, false, 'qualified'),
      ('Consultation done',   'consultation_done',   false, false, 'negotiating'),
      ('Treatment started',   'treatment_started',   true,  false, 'won'),
      ('Not interested',      'not_interested',      false, true,  'lost')
    ) as t(stage_name, stage_slug, won, lost, hint)
  loop
    insert into public.crm_stages (organization_id, pipeline_id, name, slug, position, is_won, is_lost, agent_stage_hint)
    values (new.id, v_pipeline_id, r.stage_name, r.stage_slug, v_position, r.won, r.lost, r.hint);
    v_position := v_position + 1000;
  end loop;

  return new;
end$$;

create or replace function public.fn_semear_tipos_de_agendamento(p_organization_id uuid)
returns integer
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_criados integer := 0;
  r record;
begin
  -- A company that already has appointment types keeps its own: this function also runs
  -- as a backfill, and it must not add the clinic's list next to them.
  if exists (select 1 from public.calendar_event_types where organization_id = p_organization_id) then
    return 0;
  end if;

  for r in
    select * from (values
      ('Consultation', 'consultation', 'consulta',     30, 1000::numeric),
      ('Follow-up',    'follow-up',    'retorno',      15, 2000::numeric),
      ('Treatment',    'treatment',    'procedimento', 60, 3000::numeric)
    ) as t(nome, slug, categoria, duracao, posicao)
  loop
    insert into public.calendar_event_types
      (organization_id, name, slug, category, duration_minutes, position)
    values
      (p_organization_id, r.nome, r.slug, r.categoria, r.duracao, r.posicao)
    on conflict (organization_id, slug) do nothing;

    if found then
      v_criados := v_criados + 1;
    end if;
  end loop;

  return v_criados;
end;
$$;

revoke execute on function public.fn_semear_tipos_de_agendamento(uuid) from public, anon, authenticated;
grant  execute on function public.fn_semear_tipos_de_agendamento(uuid) to service_role;

alter table public.crm_pipelines
  alter column vocabulary set default jsonb_build_object(
    'lead', 'Patient', 'lead_plural', 'Patients',
    'deal', 'Enquiry', 'deal_plural', 'Enquiries',
    'won', 'Treatment started', 'lost', 'Not interested',
    'stage', 'Stage', 'stage_plural', 'Stages'
  );

-- The language of the AI's replies and of the messages sent to patients.
alter table public.organizations alter column locale set default 'en';

-- The two built-in AI playbooks, in English, triggered by what patients in India write.
-- The original's keywords were Portuguese only, so neither would ever have started.
do $pub$
declare
  v_id uuid;
begin
  insert into skill_versions (organization_id, name, description, body, matcher)
  select v.organization_id::uuid, v.name, v.description, v.body, v.matcher from (
    values (
      null,
      'objecao-preco',
      'Playbook for price objections on WhatsApp: finds the real reason behind "too expensive" before answering, without giving a discount nobody authorized.',
      $body$# Playbook: handling a price objection

## When to use
The patient reacted to the price with resistance, directly ("it's too expensive", "bahut
mehnga hai") or indirectly (asked for a discount, compared with another clinic, went quiet
after hearing the price). Goal: understand the real objection before answering, and never
give a discount the clinic hasn't authorized.

Answer in the language the patient is writing in, including Hindi or Hinglish.

## Find the reason first
"Expensive" is rarely only about the number. Work out WHICH objection it is:

1. **Not enough budget**: "I don't have that much right now", "budget ke bahar hai"
2. **Doesn't see the value yet**: "why does it cost that?", silence after the price
3. **Comparing with another clinic**: "I found it cheaper at [X]"
4. **Negotiating**: asks for a discount before asking anything about the treatment
5. **Timing**: "I'll think about it", "ghar pe baat karke batati hoon"

If the message doesn't tell you, ASK before arguing: "So I can help you better, is it the
price itself, or were you expecting something different?"

## What to do for each reason

**IF the budget isn't enough:**
- Don't insist on the full price. Offer an instalment plan or a first consultation ONLY if
  it is documented in the clinic's knowledge base.
- NEVER invent instalments or a discount. If you don't know the policy, hand off to a person.
- Never make the patient feel small for not having the budget.

**IF they don't see the value yet:**
- Don't repeat the price. Explain what is included, using only what the knowledge base says.
- Never promise a medical result or a success rate that isn't in the knowledge base.
- Ask: "Does that explain what is included, or do you still have a question?"

**IF they are comparing with another clinic:**
- Don't criticize the other clinic. Ask what was different in that option.
- Mention what the clinic really offers according to the knowledge base, nothing generic.

**IF they are negotiating:**
- Don't give in automatically. A discount is possible ONLY under a policy documented in the
  knowledge base. Without one, hand off: price decisions belong to a person.

**IF it is about timing:**
- Don't press. Ask what would help them decide.
- Agree on a day to talk again instead of leaving it open.

## Hard rules
- Never promise a discount, gift or special condition that isn't in the knowledge base or
  configured in the agent.
- Never invent an offer that "ends today" or create false urgency. This is someone's health.
- Never give a diagnosis or say a treatment is or isn't needed: that is the doctor's decision.
- If the patient is upset or asks for a person, hand off at once.
- If two exchanges don't resolve the objection, offer it: "Would you like someone from our
  team to go over the details with you?"

## Example replies (for the tone, don't copy them word for word)
- "I understand. Before I suggest an option, is it the price itself, or were you expecting
  something different?"
- "Samajh sakti hoon. Hamare yahan [documented option] bhi hai, kya usse aasaan hoga?"

## What NOT to do
- Don't send the price list again without context.
- Don't ignore the objection and change the subject.
$body$,
      '{"any_keywords": ["expensive", "costly", "too much", "high price", "discount", "cheaper", "concession", "out of my budget", "can''t afford", "cannot afford", "mehnga", "mehenga", "mahanga", "zyada hai", "kam karo", "kam kar do", "kam ho sakta", "sasta", "budget nahi", "महंगा", "महँगा", "छूट", "सस्ता", "डिस्काउंट"], "probe_keywords": ["how much", "what is the price", "what is the cost", "fees", "charges", "emi", "instalment", "installment", "payment options", "kitna", "kitne", "kharcha", "कितना", "खर्च", "फीस"]}'::jsonb
    )
  ) as v(organization_id, name, description, body, matcher)
  where not exists (
    select 1 from skill_versions s
     where s.organization_id is null and s.name = v.name and s.body = v.body and s.matcher = v.matcher
  );

  insert into skill_versions (organization_id, name, description, body, matcher)
  select v.organization_id::uuid, v.name, v.description, v.body, v.matcher from (
    values (
      null,
      'agendamento',
      'Playbook for booking or moving an appointment: checks the real calendar in two steps (types, then times) when the tools exist, never invents availability, and confirms in writing.',
      $body$# Playbook: booking an appointment

## When to use
The patient asks to book a consultation, visit, follow-up or treatment session: anything
with a date and time.

Answer in the language the patient is writing in, including Hindi or Hinglish.

## Golden rule: check the calendar, don't guess
You have access to the calendar **if, and only if**, the tool `crm_find_free_slots` is
available to you. Don't judge by intuition: call it and read the answer.
If `crm_list_event_types` is also available, checking takes TWO steps, both in the SAME
TURN: it returns the clinic's appointment types with each one's `slug`, and only then does
`crm_find_free_slots` look for times for THAT type, using the `event_type_slug` from the list.
Stopping after the list to answer "let me check" is the mistake. Never invent or translate a
`slug`: if the type the patient asked for isn't on the list, say what is available.
- Times came back → offer 2 or 3 of them, with day and time.
- `publicou_horarios: false` came back → working hours haven't been published yet. This does
  NOT mean "fully booked": don't invent a time, don't say the calendar is full, and say
  someone from the team will confirm.
- A `motivo` came back → read the `mensagem` and do what it says, in the patient's language.
- `fuso_suposto: true` came back → the calendar's time zone is a default nobody confirmed.
  Ask the patient to confirm the time instead of stating it.
- You don't have this tool → don't offer any time. Say availability will be confirmed and hand
  off to someone with access.

## Steps

**1. Know the reason before offering a time**
- IF the patient only said "I want an appointment" → ask what it is for. A 20-minute
  consultation and a one-hour procedure don't fit in the same slot.
- IF you don't have the `slug` yet and `crm_list_event_types` is available → call it and choose
  the type from what the patient described.
- IF the patient describes an emergency → don't book. Tell them to go to the nearest emergency
  department or call 112, and hand off at once.

**2. Offer specific options, not an open question**
- IF the type is known but no time was checked yet → call `crm_find_free_slots` with its
  `event_type_slug` BEFORE answering.
- IF `crm_find_free_slots` returned times → offer 2 or 3 ("Tuesday 2 pm or Wednesday 10 am,
  which suits you?").
- IF you don't have the tool → don't invent. Say you will have the availability confirmed and
  hand off.

**3. Collect what is needed before confirming**
- The patient's full name (or confirm the one in the CRM).
- The service or reason.
- The branch, if the clinic has more than one.
- When moving an appointment, the time being replaced.

**4. Confirm in writing before closing**
- IF the patient chose a time and `crm_book_appointment` is available → book it with the tool,
  using the `starts_at` that `crm_find_free_slots` returned, unchanged, and ONLY THEN repeat it
  in writing. A time offered but not booked is not a reservation.
- Repeat it back: "[service] on [date] at [time], at [place]. Is that right?"
- Only treat it as closed after a clear yes. Silence isn't a confirmation.

**5. Moving and canceling**
- IF the patient wants to move it and you have `crm_reschedule_appointment` → use it. DON'T
  cancel and book again: it is the same appointment at another time.
- IF you don't have that tool → cancel and book again, but first tell the patient they may get
  two notices, and never leave both appointments active.
- IF the patient wants to cancel → use `crm_cancel_appointment` if you have it, give the reason,
  and ask if they want another date, without pressing. It can't be undone: confirm first.

## Hard rules
- Never confirm a time without checking real availability.
- Never book two conflicting appointments for the same patient without telling them.
- If the patient asks for a time when the clinic is closed, explain the real hours.
- Only collect sensitive data (address, ID, medical reports) if the clinic's process needs it.
- Booking and following up are DIFFERENT. `crm_book_appointment` is for a time agreed WITH the
  patient. `crm_schedule_followup` is our own decision to talk again later: the patient isn't
  told and nothing is reserved in anyone's calendar.
$body$,
      '{"any_keywords": ["appointment", "book a", "booking", "schedule", "reschedule", "available time", "available slot", "free slot", "doctor available", "visit the clinic", "appointment chahiye", "appoinment", "milna hai", "dikhana hai", "kab aa sakte", "kab aa sakti", "kab aau", "time milega", "samay milega", "अपॉइंटमेंट", "अपॉइन्टमेंट", "मिलना है", "दिखाना है", "समय मिलेगा"], "probe_keywords": ["what time", "timings", "opening hours", "open today", "sunday", "tomorrow", "kal", "kitne baje", "timing", "कल", "कितने बजे", "समय"]}'::jsonb
    )
  ) as v(organization_id, name, description, body, matcher)
  where not exists (
    select 1 from skill_versions s
     where s.organization_id is null and s.name = v.name and s.body = v.body and s.matcher = v.matcher
  );

  -- Point the platform's playbook at the English version, whatever it pointed at before.
  for v_id in
    select distinct on (name) id
      from skill_versions
     where organization_id is null and name in ('objecao-preco', 'agendamento')
       and body like '# Playbook: %' and description like 'Playbook for %'
     order by name, created_at desc
  loop
    update skill_pointers p
       set version_id = v_id
      from skill_versions s
     where s.id = v_id and p.organization_id is null and p.name = s.name;
  end loop;
end
$pub$;
-- Amounts and appointments that arrive without a currency or time zone are Indian.
alter table public.orders alter column currency set default 'INR';
alter table public.crm_leads alter column currency set default 'INR';
alter table public.catalog_products alter column moeda set default 'INR';
alter table public.financial_accounts alter column currency set default 'INR';
alter table public.financial_entries alter column currency set default 'INR';
alter table public.recurring_entries alter column currency set default 'INR';
alter table public.crm_proposals alter column moeda set default 'INR';
alter table public.vendas_registradas alter column currency set default 'INR';
alter table public.pagamento_recebimentos alter column moeda set default 'INR';
alter table public.calendar_event_types alter column service_timezone set default 'Asia/Kolkata';
alter table public.calendar_appointments alter column time_zone set default 'Asia/Kolkata';
alter table public.ai_faq_items alter column locale set default 'en';


notify pgrst, 'reload schema';
