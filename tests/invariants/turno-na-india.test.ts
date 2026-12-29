/* eslint-disable @typescript-eslint/no-unused-vars -- a bancada é a mesma de portoes-de-atendimento-no-turno */
import { afterAll, beforeAll, beforeEach, describe, expect, it, vi } from "vitest";
import pg from "pg";

import type * as InboundTurn from "@/lib/agent-engine/agent/inbound-turn";
import type * as FollowupTurn from "@/lib/agent-engine/agent/followup-turn";
import type * as CaseReplyTurn from "@/lib/agent-engine/agent/case-reply-turn";
import type * as AvisoForaDoHorario from "@/lib/agent-engine/agent/aviso-fora-do-horario";
import type * as AgentConfig from "@/lib/agent-engine/agent/agent-config";
import type * as Preview from "@/lib/agent-engine/agent/preview";
import type * as Providers from "@/lib/agent-engine/edge/llm/providers";
import type * as Queue from "@/lib/agent-engine/queue/queue";
import type * as Fronteira from "@/lib/atendimento/fronteira-server";
import type { LogFields, Logger } from "@/lib/agent-engine/obs/logger";
import type { ChannelSendResult } from "@/lib/agent-engine/channel-adapter";

/**
 * O TURNO NA INSTALAÇÃO INDIANA — banco real, mensagem em inglês e hinglish.
 *
 * A mesma bancada de `portoes-de-atendimento-no-turno.test.ts`, com o país IN:
 * risco à saúde vai para uma pessoa a qualquer hora, sem o modelo.
 */
process.env.NEXT_PUBLIC_PAIS_DA_INSTALACAO = "IN";

/** O que o turno fez, na ordem: leituras das réguas, pedido do aviso, reagendamento, passagem. */
let passos: string[] = [];
let pedidosDeAviso: AvisoForaDoHorario.EntradaDoAviso[] = [];
let desfechoDoAviso: AvisoForaDoHorario.DecisaoDoAviso | Error;
const JA_AVISADO = { enviar: false, motivo: "ja_avisado" } as AvisoForaDoHorario.DecisaoDoAviso;
vi.mock("@/lib/agent-engine/agent/aviso-fora-do-horario", async (original) => ({
  ...(await original<typeof AvisoForaDoHorario>()),
  enviaAvisoForaDoHorario: async (_portas: unknown, entrada: AvisoForaDoHorario.EntradaDoAviso) => {
    passos.push("aviso do horário");
    pedidosDeAviso.push(entrada);
    if (desfechoDoAviso instanceof Error) throw desfechoDoAviso;
    return desfechoDoAviso;
  },
}));

const container = process.env.TEST_DB_CONTAINER;
if (!container) {
  throw new Error("TEST_DB_CONTAINER not set — rode via `pnpm test:db` (scripts/test-db.sh)");
}

process.env.NEXT_PUBLIC_SUPABASE_URL ??= "https://placeholder.supabase.co";
process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY ??= "placeholder-anon";
process.env.SUPABASE_SERVICE_ROLE_KEY ??= "placeholder-service";

const pool = new pg.Pool({
  host: "127.0.0.1",
  port: Number(process.env.TEST_DB_PORT ?? 54329),
  user: "postgres",
  password: "postgres",
  database: "postgres",
  max: 3,
});

const ORG = "a7e0de00-9799-4000-8000-000000000001";
const CONTACT = "a7e0de00-9799-4000-8000-000000000002";
const SESSION = "a7e0de00-9799-4000-8000-000000000003";
const CONV = "a7e0de00-9799-4000-8000-000000000004";
const AGENT = "a7e0de00-9799-4000-8000-000000000005";
const CASO = "a7e0de00-9799-4000-8000-000000000006";
const WORKER = "turno-na-india";

/** Sexta, 14:30 em São Paulo: dentro da janela anti-ban de resposta e de disparo. */
const SEXTA = new Date("2026-09-04T17:30:00Z");
/** Segunda, 7 de setembro, 10:00 em São Paulo: feriado nacional em dia de semana. */
const FERIADO = new Date("2026-09-07T13:00:00Z");
const HORA = 3_600_000;
const DEZ_MIN = 600_000;

type Modules = {
  createInboundTurnHandler: typeof InboundTurn.createInboundTurnHandler;
  runAgentPreview: typeof InboundTurn.runAgentPreview;
  loadAgentVersionConfig: typeof AgentConfig.loadAgentVersionConfig;
  preview: typeof Preview;
  JobSettledError: typeof InboundTurn.JobSettledError;
  createFollowupTurnHandler: typeof FollowupTurn.createFollowupTurnHandler;
  createCaseReplyTurnHandler: typeof CaseReplyTurn.createCaseReplyTurnHandler;
  queue: typeof Queue;
  createFakeRegistry: typeof Providers.createFakeRegistry;
  readCurrentServiceBoundary: typeof Fronteira.readCurrentServiceBoundary;
};
let m: Modules;

// ── a versão publicada do agente, caso a caso ────────────────────────────────

/** Atende de segunda a sexta, das 8h às 12h: às 14:30 de sexta está fechado. */
const SO_DE_MANHA = { timezone: "America/Sao_Paulo", start: "08:00", end: "12:00", weekdays: [1, 2, 3, 4, 5] };
/** Da sexta às 14:30 até a segunda às 8h. */
const ATE_SEGUNDA_MS = 65.5 * HORA;
const SO_ORCAMENTO = "orçamento";
/** O contato deste arquivo tem a etiqueta `cliente`. */
const SEM_CLIENTES = ["cliente"];

interface Agente {
  filtros?: {
    keyword_regex?: string;
    exclude_tags?: string[];
    business_hours?: typeof SO_DE_MANHA & {
      notice?: string;
      notice_feriado?: string;
      fechado_em_feriado_nacional?: boolean;
    };
  };
  intervaloMs?: number;
  /** Palavras de passagem da tela. Ausente: as do banco, que incluem "atendente". */
  palavrasDePassagem?: string[];
}

/** Versão publicada é imutável no banco: cada caso publica a sua. Devolve o id dela. */
async function publicar(a: Agente): Promise<string> {
  const { rows } = await pool.query<{ id: string }>(
    `insert into ai_agent_versions (organization_id, agent_id, version_number, system_prompt, provider, model,
                                    channel_session_id, status, published_at, trigger_config, reply_min_interval_ms,
                                    handoff_keywords)
     select $1, $2, coalesce(max(version_number), 0) + 1, 'você é um vendedor', 'anthropic', 'claude-dos-portoes',
            $3, 'published', now(), $4::jsonb, $5,
            coalesce($6::text[], array['falar com humano', 'atendente', 'pessoa real'])
       from ai_agent_versions where agent_id = $2
     returning id`,
    [ORG, AGENT, SESSION, JSON.stringify({ filters: a.filtros ?? {} }), a.intervaloMs ?? null, a.palavrasDePassagem ?? null],
  );
  await pool.query("update ai_agents set published_version_id = $1 where id = $2", [rows[0]!.id, AGENT]);
  return rows[0]!.id;
}

// ── modelo, canal e pool ─────────────────────────────────────────────────────

const USO = {
  inputTokens: { total: 1, noCache: 1, cacheRead: 0, cacheWrite: 0 },
  outputTokens: { total: 1, text: 1, reasoning: 0 },
};
const FECHAMENTO = JSON.stringify({ commitments: [], objections: [], next_action: null, rolling_summary: "resumo" });
/** Vezes que o modelo que atende (o que recebe ferramentas) foi chamado. */
let atendimentos = 0;
let corpos: string[] = [];

const modelo = async (opts: { tools?: unknown[] }) => {
  const responde = (content: unknown[], unified: "stop" | "tool-calls") => ({
    content,
    finishReason: { unified, raw: undefined },
    usage: USO,
    warnings: [],
  });
  if ((opts.tools ?? []).length === 0) return responde([{ type: "text", text: FECHAMENTO }], "stop");
  atendimentos += 1;
  if (atendimentos > 1) return responde([{ type: "text", text: "ok" }], "stop");
  // Corpo único: o anti-repetição veta a mesma cópia entre turnos.
  const body = `Tudo certo por aqui (${crypto.randomUUID().slice(0, 8)}).`;
  return responde(
    [{ type: "tool-call", toolCallId: "c-1", toolName: "send_message", input: JSON.stringify({ body }) }],
    "tool-calls",
  );
};

/** As leituras e escritas que identificam cada régua. */
const MARCOS: ReadonlyArray<readonly [string, RegExp]> = [
  ["lê se já respondeu", /metadata->>'ai_actor_id' = \$3/],
  ["lê o país", /select country from organizations/],
  ["lê a última resposta", /^\s*select max\(created_at\) as em from messages/],
  ["reagenda", /update job_queue\s+set status = 'pending'/],
  ["passa para a equipe", /update contacts set force_human = true/],
];

/**
 * As consultas dos três primeiros portões (pessoa, lista e janela). Diferente
 * dos MARCOS, não entram em `passos`: servem para disparar algo, falhar ou
 * devolver vazio numa delas. O número diz QUAL ocorrência (a do handler vem
 * antes da do turno, e o envio relê a pausa depois).
 */
/** A mensagem de toda falha injetada: longa, para os logs mostrarem onde cortam. */
const FALHA_INJETADA = `falha injetada ${"x".repeat(300)}`;

const GANCHOS: ReadonlyArray<readonly [string, RegExp]> = [
  ["lê a pausa", /as handoff\s+from contacts c/],
  ["marca a pendência", /jsonb_build_object\('inbound_message_id'/],
  ["lê a lista", /cs\.metadata\s+as channel_metadata/],
  ["renova a autorização", /set ai_authorized_at = now\(\)/],
  ["lê a janela", /left join channel_knobs k/],
  ["abre o aviso da janela", /select \$1, 'other', 'warn', \$2, \$3, \$4, \$5/],
  ["resolve o aviso da janela", /set status = 'resolved', resolved_at = now\(\)\s+where organization_id = \$1 and ref_kind = \$2 and ref_id = \$3/],
];
type Gancho = readonly [string, number];

interface Cenario {
  agora?: Date;
  /** A consulta deste marco (ou desta ocorrência de um gancho) lança. */
  falhar?: string | Gancho;
  /** Roda quando o turno chega neste marco (ou nesta ocorrência de um gancho), antes da consulta. */
  quando?: readonly [string, () => Promise<unknown>] | readonly [string, () => Promise<unknown>, number];
  /** Esta ocorrência de um gancho devolve zero linhas, sem ir ao banco. */
  vazio?: Gancho;
  /** Roda quando o turno vai escrever o aviso da passagem, antes de a cadeia de envio conferir as travas. */
  antesDoAviso?: () => Promise<unknown>;
  /** O canal recusa o envio. */
  canalFora?: boolean;
}

/** A consulta com que o aviso da passagem começa: o idioma em que ele será escrito. */
const COMECO_DO_AVISO = /^select locale from organizations where id = \$1$/;

function poolGravador(c: Cenario): pg.Pool {
  const vistos = new Map<string, number>();
  const query = async (sql: unknown, params?: unknown[]) => {
    const s = typeof sql === "string" ? sql : ((sql as { text?: string }).text ?? "");
    if (c.antesDoAviso && COMECO_DO_AVISO.test(s)) await c.antesDoAviso();
    const gancho = GANCHOS.find(([, re]) => re.test(s))?.[0];
    if (gancho !== undefined) {
      const n = (vistos.get(gancho) ?? 0) + 1;
      vistos.set(gancho, n);
      const eh = (g: Gancho | undefined) => g !== undefined && g[0] === gancho && g[1] === n;
      if (c.quando !== undefined && c.quando[0] === gancho && (c.quando[2] ?? 1) === n) await c.quando[1]();
      if (typeof c.falhar !== "string" && eh(c.falhar)) throw new Error(FALHA_INJETADA);
      if (eh(c.vazio)) return { rows: [], rowCount: 0 };
    }
    const marco = MARCOS.find(([, re]) => re.test(s))?.[0];
    if (marco !== undefined) {
      passos.push(marco);
      if (c.quando?.[0] === marco) await c.quando[1]();
      if (c.falhar === marco) throw new Error(FALHA_INJETADA);
    }
    return (pool.query as (a: unknown, b?: unknown[]) => Promise<unknown>)(sql, params);
  };
  return new Proxy(pool, {
    get(alvo, chave) {
      if (chave === "query") return query;
      const v = Reflect.get(alvo, chave) as unknown;
      return typeof v === "function" ? v.bind(alvo) : v;
    },
  });
}

let registros: Array<{ nivel: string; msg: string; campos: LogFields }> = [];
const anotar =
  (nivel: string) =>
  (msg: string, campos: LogFields = {}) => {
    registros.push({ nivel, msg, campos });
  };
const logGravador: Logger = { info: anotar("info"), warn: anotar("warn"), error: anotar("error") };
/** Quem atende também lê o país, depois das réguas, para dizer ao modelo se hoje é feriado. */
const passosSemPais = () => passos.filter((p) => p !== "lê o país");
/** As linhas com que uma régua explica por que o turno parou. */
const paradas = () => registros.filter((r) => /^turno (pulado|adiado)/.test(r.msg));

function deps(c: Cenario): InboundTurn.InboundTurnDeps {
  return {
    crmCfg: { supabase: {} as never },
    llmCfg: { anthropicApiKey: "fake" } as never,
    knobs: {
      historyLimit: 10,
      maxContextTokens: 1000,
      notesIndexMaxTokens: 500,
      maxSteps: 4,
      queuedRetryDelayMs: 1000,
      respostaObsoletaTetoMs: 120_000,
      breaker: {
        exactFailureWarn: 2,
        exactFailureBlock: 5,
        sameToolFailureWarn: 3,
        sameToolFailureHalt: 8,
        noProgressWarn: 3,
        noProgressBlock: 5,
      },
    },
    log: logGravador,
    registry: m.createFakeRegistry(modelo as never),
    channel: () =>
      ({
        channel: "captura",
        send: async (envio: { body: string }): Promise<ChannelSendResult> => {
          if (c.canalFora) throw new Error("canal fora do ar");
          passos.push("fala com o cliente");
          corpos.push(envio.body);
          return {
            kind: "sent",
            idempotencyKey: `k-${crypto.randomUUID()}`,
            messageId: `m-${crypto.randomUUID()}`,
          } as ChannelSendResult;
        },
        sessionHealth: async () => ({ healthy: true, status: "WORKING" }),
        capabilities: () => ({ freeform: true, media: true, audio: true }),
        costPerMessage: () => ({ currency: "BRL", cents: 0 }),
      }) as never,
    clock: () => c.agora ?? SEXTA,
    sleep: async () => {},
    embed: (async () => ({ embedding: Array<number>(1536).fill(0.1), model: "text-embedding-3-small" })) as never,
  };
}

// ── rodar ────────────────────────────────────────────────────────────────────

type Kind = "inbound_turn" | "followup_turn" | "case_reply_turn";
interface Desfecho {
  kind: Kind;
  jobId: string;
  erro: Error | null;
}

async function rodar(kind: Kind, payload: Record<string, unknown>, c: Cenario): Promise<Desfecho> {
  const { job } = await m.queue.enqueueJob(pool, ORG, { kind, leadId: CONTACT, payload, maxAttempts: 3 });
  const [claimed] = await m.queue.claimJobs(pool, { workerId: WORKER, maxConcurrency: 1 });
  expect(claimed?.id).toBe(job.id);
  const handler = {
    inbound_turn: m.createInboundTurnHandler,
    followup_turn: m.createFollowupTurnHandler,
    case_reply_turn: m.createCaseReplyTurnHandler,
  }[kind](deps(c));
  passos = [];
  registros = [];
  try {
    await handler(claimed!, poolGravador(c), { workerId: WORKER });
    return { kind, jobId: job.id, erro: null };
  } catch (err) {
    return { kind, jobId: job.id, erro: err as Error };
  }
}

interface DeQuem {
  direcao: "inbound" | "outbound";
  via?: string;
  /** Id do agente que assinou a fala. */
  agente?: string;
  em?: Date;
}

async function mensagem(corpo: string, de: DeQuem = { direcao: "inbound" }): Promise<string> {
  const id = crypto.randomUUID();
  await pool.query(
    `insert into messages (id, organization_id, conversation_id, channel_session_id, contact_id,
       type, direction, status, body, sent_via, sent_at, created_at, metadata)
     values ($1,$2,$3,$4,$5,'text',$6,'delivered',$7,$8,
             coalesce($9::timestamptz, clock_timestamp()), coalesce($9::timestamptz, clock_timestamp()), $10::jsonb)`,
    [
      id,
      ORG,
      CONV,
      SESSION,
      CONTACT,
      de.direcao,
      corpo,
      de.via ?? "external_device",
      de.em ?? null,
      JSON.stringify(de.agente ? { ai_actor_id: de.agente } : {}),
    ],
  );
  return id;
}
const falaDaIa = (agente: string, em?: Date) =>
  mensagem("Já te falo", { direcao: "outbound", via: "ai", agente, ...(em ? { em } : {}) });

/** O turno de uma mensagem; sem `inboundId`, o cliente acabou de escrever `corpo`. */
async function responder(corpo: string, c: Cenario & { inboundId?: string } = {}): Promise<Desfecho> {
  const inboundId = c.inboundId ?? (await mensagem(corpo));
  return rodar(
    "inbound_turn",
    {
      conversation_id: CONV,
      contact_id: CONTACT,
      channel_session_id: SESSION,
      inbound_message_id: inboundId,
      crm_event_id: crypto.randomUUID(),
    },
    c,
  );
}

async function retomar(
  corpo = "Vou pensar e te falo",
  c: Cenario = {},
  extra: Record<string, unknown> = {},
): Promise<Desfecho> {
  await mensagem(corpo);
  const fronteira = await m.readCurrentServiceBoundary(pool, ORG, CONV);
  expect(fronteira, "a conversa do teste não tem fronteira de atendimento").not.toBeNull();
  return rodar("followup_turn", { service_boundary: fronteira, reason: "o cliente parou de responder", ...extra }, c);
}

/** A equipe respondeu o caso que o agente abriu; o agente repassa ao cliente. */
async function retornarCaso(corpo = "Vocês conseguem entregar na terça?", c: Cenario = {}): Promise<Desfecho> {
  await mensagem(corpo);
  await pool.query(
    `insert into agent_cases (id, organization_id, conversation_id, title, summary, blocker, status, closed_at)
     values ($1,$2,$3,'Entrega','cliente quer terça','prazo fora da tabela','resolved',now())`,
    [CASO, ORG, CONV],
  );
  return rodar("case_reply_turn", { case_id: CASO, action: "resolved", body: "Entregamos na terça sim." }, c);
}

/** Os turnos que não respondem uma mensagem nova. */
const SEM_MENSAGEM_NOVA = [
  ["follow-up", () => retomar()],
  ["retorno de caso", () => retornarCaso()],
] as const;
const TODO_TURNO = [["mensagem", () => responder("Oi")], ...SEM_MENSAGEM_NOVA] as const;

/** O teste do agente na tela ("Testar"): a mesma conversa, sem job e sem cliente do outro lado. */
async function testarNaTela(versao: string, corpo: string, c: Cenario = {}): Promise<Preview.PreviewResult> {
  const agent = await m.loadAgentVersionConfig(pool, ORG, AGENT, versao);
  expect(agent).not.toBeNull();
  const result = m.preview.newPreviewResult();
  passos = [];
  registros = [];
  await m.runAgentPreview(deps(c), poolGravador(c), {
    kind: "sandbox",
    organizationId: ORG,
    runId: crypto.randomUUID(),
    agent: agent!,
    contactId: null,
    channelId: SESSION,
    context: m.preview.scenarioContext([{ direction: "inbound", body: corpo, sent_at: SEXTA.toISOString() }]),
    result,
  });
  return result;
}

/** Pedidos que passam na frente de qualquer régua deste arquivo. */
const PEDIDOS = [
  ["pede uma pessoa", "Quero falar com um atendente", "requested_human"],
  ["pede para parar", "para de me mandar isso", "suspected_optout"],
] as const;

// ── leituras ─────────────────────────────────────────────────────────────────

const jobDe = async (jobId: string) =>
  (
    await pool.query<{
      status: string;
      attempts: number;
      last_error: string | null;
      locked_by: string | null;
      espera_ms: number;
    }>(
      `select status, attempts, last_error, locked_by,
              extract(epoch from run_after - now())::float * 1000 as espera_ms
         from job_queue where organization_id = $1 and id = $2`,
      [ORG, jobId],
    )
  ).rows[0]!;
const tracoDo = async (jobId: string) =>
  (
    await pool.query<{ status: string; messages_sent: number; error_message: string | null }>(
      "select status, messages_sent, error_message from agent_turn_traces where organization_id = $1 and job_id = $2",
      [ORG, jobId],
    )
  ).rows;
const passagens = async () =>
  (
    await pool.query<{ motivo_codigo: string }>(
      "select motivo_codigo from passagens_de_atendimento where organization_id = $1",
      [ORG],
    )
  ).rows.map((r) => r.motivo_codigo);

/** Terminou sem modelo, sem falar com o cliente e sem devolver o job: é decisão, não falha. */
async function esperaSilencio({ jobId, erro }: Desfecho): Promise<void> {
  expect(erro).toBeNull();
  expect(atendimentos).toBe(0);
  expect(corpos).toEqual([]);
  expect(passos).not.toContain("reagenda");
  expect(await passagens()).toEqual([]);
  expect(await tracoDo(jobId)).toEqual([{ status: "completed", messages_sent: 0, error_message: null }]);
}

/** O modelo atendeu e a resposta saiu. */
function esperaResposta({ erro }: Desfecho): void {
  expect(erro).toBeNull();
  expect(atendimentos).toBeGreaterThan(0);
  expect(corpos).toHaveLength(1);
  expect(paradas()).toEqual([]);
  expect(passos).not.toContain("reagenda");
}

const HORARIO = {
  motivo: "fora do horário de funcionamento do agente — turno adiado para a abertura da janela",
  erro: "fora do horário de funcionamento — job reagendado para a abertura da janela",
};
const INTERVALO = {
  motivo: "intervalo mínimo entre respostas do agente — turno adiado",
  erro: "intervalo mínimo entre respostas — job reagendado",
};

/** Devolvido à fila uma vez, sem gastar tentativa, para daqui a `esperaMs`. */
async function esperaAdiado({ jobId, erro }: Desfecho, esperaMs: number, por: typeof HORARIO): Promise<void> {
  expect(erro).toBeInstanceOf(m.JobSettledError);
  expect(erro!.message).toBe(por.erro);
  expect(atendimentos).toBe(0);
  expect(corpos).toEqual([]);
  expect(passos.filter((p) => p === "reagenda")).toHaveLength(1);
  const job = await jobDe(jobId);
  expect(job).toMatchObject({ status: "pending", attempts: 0, locked_by: null, last_error: por.motivo });
  expect(Math.abs(job.espera_ms - esperaMs)).toBeLessThan(30_000);
  expect(await tracoDo(jobId)).toEqual([{ status: "aborted", messages_sent: 0, error_message: por.erro }]);
}

/** O cliente foi avisado e a equipe recebeu a conversa, nesta ordem e sem o modelo. */
async function esperaPassagem({ erro }: Desfecho, motivo: string): Promise<void> {
  expect(erro).toBeNull();
  expect(atendimentos).toBe(0);
  expect(passos).toEqual(["fala com o cliente", "passa para a equipe"]);
  expect(await passagens()).toEqual([motivo]);
  expect(pedidosDeAviso).toEqual([]);
  expect(paradas()).toEqual([]);
}

// ── semente ──────────────────────────────────────────────────────────────────

beforeAll(async () => {
  const turno = await import("@/lib/agent-engine/agent/inbound-turn");
  m = {
    createInboundTurnHandler: turno.createInboundTurnHandler,
    runAgentPreview: turno.runAgentPreview,
    loadAgentVersionConfig: (await import("@/lib/agent-engine/agent/agent-config")).loadAgentVersionConfig,
    preview: await import("@/lib/agent-engine/agent/preview"),
    JobSettledError: turno.JobSettledError,
    createFollowupTurnHandler: (await import("@/lib/agent-engine/agent/followup-turn")).createFollowupTurnHandler,
    createCaseReplyTurnHandler: (await import("@/lib/agent-engine/agent/case-reply-turn")).createCaseReplyTurnHandler,
    queue: await import("@/lib/agent-engine/queue/queue"),
    createFakeRegistry: (await import("@/lib/agent-engine/edge/llm/providers")).createFakeRegistry,
    readCurrentServiceBoundary: (await import("@/lib/atendimento/fronteira-server")).readCurrentServiceBoundary,
  };
  await pool.query(
    `insert into organizations (id, slug, legal_name, display_name, locale)
     values ($1,'turno-na-india','Clinic','Clinic','en') on conflict (id) do nothing`,
    [ORG],
  );
  await pool.query(
    `insert into channel_sessions (id, organization_id, waha_session_name, status, webhook_secret_encrypted)
     values ($1,$2,'turno-na-india','WORKING','\\x00'::bytea) on conflict (id) do nothing`,
    [SESSION, ORG],
  );
  await pool.query(
    `insert into ai_agents (id, organization_id, name, system_prompt, kind)
     values ($1,$2,'Agente dos portões','você é um vendedor','mcp_agent') on conflict (id) do nothing`,
    [AGENT, ORG],
  );
  await pool.query(
    `with v as (
       insert into playbook_versions (organization_id, layer, content)
       select null, 'platform', E'## Identidade\\nAssistente de teste.'
       where not exists (select 1 from playbook_pointers where organization_id is null and layer = 'platform')
       returning id)
     insert into playbook_pointers (organization_id, layer, version_id)
     select null, 'platform', id from v`,
  );
});

beforeEach(async () => {
  atendimentos = 0;
  corpos = [];
  passos = [];
  registros = [];
  pedidosDeAviso = [];
  desfechoDoAviso = JA_AVISADO;
  for (const t of [
    "agent_case_events",
    "passagens_de_atendimento",
    "agent_cases",
    "agent_inbox_items",
    "agent_turn_traces",
    "lead_checkpoints",
    "lead_state",
    "outbound_copies",
    "pacing_ledger",
    "send_ledger",
    "llm_calls",
    "messages",
    "cron_jobs",
    "job_queue",
    "event_log",
    "conversations",
    "contacts",
  ]) {
    await pool.query(`delete from ${t} where organization_id = $1`, [ORG]);
  }
  await pool.query(
    `insert into contacts (id, organization_id, name, phone_number, tags)
     values ($1,$2,'Cliente dos portões','+919876543210',array['cliente'])`,
    [CONTACT, ORG],
  );
  await pool.query(
    `insert into conversations (id, organization_id, contact_id, channel_session_id, status, is_group)
     values ($1,$2,$3,$4,'ai_handling',false)`,
    [CONV, ORG, CONTACT, SESSION],
  );
  await publicar({});
});

afterAll(async () => {
  await pool.end();
});

/** 14:30 e 23:00 em Kolkata, numa sexta. */
const TARDE = new Date("2026-09-04T09:00:00Z");
const NOITE = new Date("2026-09-04T17:30:00Z");
const central = async () =>
  (
    await pool.query<{ title: string; severity: string }>(
      "select title, severity from agent_inbox_items where organization_id = $1 and kind = 'handoff'",
      [ORG],
    )
  ).rows;
const emergencia = [{ title: "Possible medical emergency: reply to this patient now", severity: "critical" }];

describe("o turno na Índia", () => {
  it("a organização nasce indiana", async () => {
    const { rows } = await pool.query("select country, currency, timezone from organizations where id = $1", [ORG]);
    expect(rows).toEqual([{ country: "IN", currency: "INR", timezone: "Asia/Kolkata" }]);
  });

  it.each(["severe bleeding after procedure", "saans nahi aa rahi", "খুব রক্ত পড়ছে"])(
    "risco de dia (%s): avisa o paciente, alerta a equipe e não chama o modelo",
    async (corpo) => {
      const d = await responder(corpo, { agora: TARDE });
      expect(d.erro).toBeNull();
      expect(atendimentos).toBe(0);
      expect(corpos).toEqual([expect.stringContaining("112")]);
      expect(await passagens()).toEqual(["critical_stage"]);
      expect(await central()).toEqual(emergencia);
    },
  );

  it("risco às 23h: o alerta crítico sai na hora, sem esperar a janela abrir", async () => {
    const d = await responder("khoon nahi ruk raha", { agora: NOITE });
    expect(d.erro).toBeNull();
    expect(atendimentos).toBe(0);
    expect(passos).not.toContain("reagenda");
    expect(await central()).toEqual(emergencia);
  });

  it("pedido de pessoa em hinglish passa a conversa, com o aviso em inglês", async () => {
    await responder("receptionist se baat karao", { agora: TARDE });
    expect(atendimentos).toBe(0);
    expect(await passagens()).toEqual(["requested_human"]);
    expect(corpos).toEqual([expect.stringMatching(/team/)]);
  });

  it("pedido de parar em hinglish cala o robô", async () => {
    await responder("mujhe message mat bhejo", { agora: TARDE });
    expect(atendimentos).toBe(0);
    expect(await passagens()).toEqual(["suspected_optout"]);
  });

  it("pergunta comum é atendida pelo modelo", async () => {
    esperaResposta(await responder("What is the laser hair removal price?", { agora: TARDE }));
    expect(await passagens()).toEqual([]);
  });
});
