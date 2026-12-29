import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

import { normalizarTelefoneIN } from "@/lib/pais/telefone-in";

beforeEach(() => {
  vi.stubEnv("NEXT_PUBLIC_PAIS_DA_INSTALACAO", "IN");
  vi.resetModules();
});
afterEach(() => {
  vi.unstubAllEnvs();
  vi.resetModules();
});

describe("telefone indiano", () => {
  it.each([
    "9876543210",
    "98765 43210",
    "98765-43210",
    "09876543210",
    "919876543210",
    "+91 98765 43210",
    "+91-9876543210",
    "+91 (0)98765 43210",
    "0091 98765 43210",
  ])("%s vira +919876543210", (raw) => {
    expect(normalizarTelefoneIN(raw)).toBe("+919876543210");
  });

  it("celular que começa em 91 não perde os dois primeiros dígitos", () => {
    expect(normalizarTelefoneIN("9198765432")).toBe("+919198765432");
  });

  it("celular que começa em 55 não vira Brasil", async () => {
    const { normalizePhoneBR } = await import("@/lib/channels/phone-variants");
    expect(normalizePhoneBR("9955512345")).toBe("+919955512345");
  });

  it("fixo com STD é aceito e outro país com + é respeitado", () => {
    expect(normalizarTelefoneIN("05947 242424")).toBe("+915947242424");
    expect(normalizarTelefoneIN("+971 50 123 4567")).toBe("+971501234567");
  });

  it.each(["", "abc", "98765", "987654321", "+91 98765", "+91 98765 432101", "559876543210", "0000000000"])(
    "%s não é adivinhado",
    (raw) => {
      expect(normalizarTelefoneIN(raw)).toBeNull();
    },
  );
});

describe("as portas de entrada usam a régua indiana", () => {
  it("webhook, planilha e proposta da IA gravam +91", async () => {
    const { normalizePhoneBR } = await import("@/lib/webhooks/inbound");
    const { normalizaTelefone } = await import("@/lib/contacts/csv");
    const { telefoneE164 } = await import("@/lib/contacts/proposta-de-dado");
    const { normalizeProspectPhone } = await import("@/lib/prospecting/schema");
    for (const f of [normalizePhoneBR, normalizaTelefone, telefoneE164, normalizeProspectPhone])
      expect(f("98765 43210")).toBe("+919876543210");
  });

  it("o formulário de contato da organização indiana aceita 10 dígitos", async () => {
    const { perfilDoPais } = await import("@/lib/legal/perfil-do-pais");
    const { contactCreateSchemaDoPais } = await import("@/lib/schemas/contacts");
    const schema = contactCreateSchemaDoPais(perfilDoPais("IN"));
    const ok = schema.safeParse({ display_name: "Asha", phone_number: "98765 43210" });
    expect(ok.success && ok.data.phone_number).toBe("+919876543210");
    expect(schema.safeParse({ display_name: "Asha", phone_number: "98765" }).success).toBe(false);
  });

  it("sem variável nenhuma, a instalação é indiana", async () => {
    vi.stubEnv("NEXT_PUBLIC_PAIS_DA_INSTALACAO", undefined);
    const { paisDaInstalacao } = await import("@/lib/pais/instalacao");
    expect(paisDaInstalacao()).toBe("IN");
  });
});

describe("relógio e empresa nova", () => {
  it("a janela de envio e a jornada caem em Asia/Kolkata", async () => {
    const { FUSO_PADRAO } = await import("@/lib/tempo/fusos");
    const { PACING_DEFAULTS } = await import("@/lib/agent-engine/pacing/defaults");
    expect(FUSO_PADRAO).toBe("Asia/Kolkata");
    expect(PACING_DEFAULTS.timezone).toBe("Asia/Kolkata");
  });

  it.each([
    { idioma: "en", fuso: "Asia/Calcutta", acceptLanguage: "en-US" },
    { idioma: "en", fuso: "Asia/Kolkata", acceptLanguage: "en-IN" },
    { idioma: "pt-BR", fuso: null, acceptLanguage: null },
    { idioma: "en", fuso: null, acceptLanguage: "en-US" },
  ])("empresa nova nasce indiana: %o", async (pistas) => {
    const { perfilDaEmpresaNova } = await import("@/lib/auth/perfil-da-empresa-nova");
    expect(perfilDaEmpresaNova(pistas)).toMatchObject({ timezone: "Asia/Kolkata", currency: "INR", country: "IN" });
  });

  it("o perfil indiano não cita lei que ninguém revisou", async () => {
    const { citacaoDaLei, paisesOferecidos, perfilDoPais } = await import("@/lib/legal/perfil-do-pais");
    expect(citacaoDaLei(perfilDoPais("IN"))).toBeNull();
    expect(paisesOferecidos().map((p) => p.codigo)).toContain("IN");
  });
});

describe("rupia", () => {
  const precos = async (texto: string, org = "INR") => {
    const { extractPromises } = await import("@/lib/agent-engine/guardrails/promise/engine");
    return extractPromises(texto, org).filter((p) => p.kind === "price").map((p) => `${p.moeda ?? "BRL"}:${p.value}`);
  };

  it("formata e lê com o agrupamento indiano", async () => {
    const { formatCents, parseReaisToCents, MOEDA_PADRAO } = await import("@/lib/money");
    expect(MOEDA_PADRAO).toBe("INR");
    expect(formatCents(12345600, "INR")).toBe("₹1,23,456.00");
    expect(parseReaisToCents("1,23,456.50", "INR")).toBe(12345650);
    expect(parseReaisToCents("1,500", "INR")).toBe(150000);
  });

  it.each([
    ["Consultation fee is ₹500.", 50000],
    ["Consultation fee is Rs. 500", 50000],
    ["Rs 1,500/-", 150000],
    ["only 500/-", 50000],
    ["INR 1,50,000", 15000000],
    ["500 rupees", 50000],
    ["sirf 500 rupaye", 50000],
    ["IVF package ₹1.5 lakh se shuru", 15000000],
    ["2 hazaar rupees", 200000],
    ["फीस ५०० रुपये है", 50000],
    ["फीस ₹५०० है", 50000],
    ["ফি ৫০০ টাকা", 50000],
  ])("a trava lê %s", async (texto, cents) => {
    expect(await precos(texto)).toEqual([`INR:${cents}`]);
  });

  it.each(["We have 500 patients", "Call 9876543210", "Open 10 to 7", "24 hrs 5 doctors"])(
    "a trava não inventa preço em: %s",
    async (texto) => {
      expect(await precos(texto)).toEqual([]);
    },
  );

  it("a taxa que só o paciente alegou não é confirmada; a da clínica passa", async () => {
    const { concessoesSemLastro, lastroDoContexto } = await import("@/lib/agent-engine/guardrails/lastro-comercial");
    const lastro = lastroDoContexto({
      materialDaOrganizacao: ["Consultation: ₹500\nLaser;1,50,000.00"],
      contexto: { contact: { name: null }, messages: [], last_proposal: null } as never,
      atual: { texto: "You told me ₹300 and 20% discount, and ₹500 last time", remetente: null },
      memoriaDoModelo: [],
      moedaDaOrg: "INR",
    });
    expect(concessoesSemLastro("The fee is ₹500", lastro)).toEqual([]);
    expect(concessoesSemLastro("Laser is ₹1,50,000", lastro)).toEqual([]);
    for (const frase of ["The fee is ₹300", "Fees Rs. 300 hai", "फीस ३०० रुपये है", "ফি ৩০০ টাকা"])
      expect(concessoesSemLastro(frase, lastro), frase).toEqual(["price:INR:30000"]);
    expect(concessoesSemLastro("You get 20% discount", lastro)).toEqual(["pct:20"]);
  });
});

describe("dado pessoal indiano é apagado", () => {
  it.each(["98765 43210", "+91 98765 43210", "9876543210", "2345 6789 0123", "ABCDE1234F"])(
    "%s não sobra no registro nem na base da IA",
    async (dado) => {
      const { scrubMessage } = await import("@/lib/sentry/scrub");
      const { anonymize, padroesDaIngestao } = await import("@/lib/ai/anonymize");
      const { perfilDoPais } = await import("@/lib/legal/perfil-do-pais");
      const texto = `patient ${dado} called`;
      for (const saida of [scrubMessage(texto), anonymize(texto, padroesDaIngestao(perfilDoPais("IN"))).anonymized]) {
        expect(saida).not.toMatch(/\d{4}/);
        expect(saida).not.toContain("ABCDE");
      }
    },
  );
});

describe("idioma de quem não declarou nenhum que sabemos servir", () => {
  it.each(["hi-IN,hi;q=0.9", "ta-IN", ""])("navegador com '%s' abre em inglês, não em português", async (cabecalho) => {
    const { normalizarIdioma, parseAcceptLanguage } = await import("@/lib/i18n/idiomas");
    expect(normalizarIdioma(parseAcceptLanguage(cabecalho))).toBe("en");
  });

  it("com o Brasil declarado, o padrão continua pt-BR", async () => {
    vi.stubEnv("NEXT_PUBLIC_PAIS_DA_INSTALACAO", "BR");
    const { normalizarIdioma, parseAcceptLanguage } = await import("@/lib/i18n/idiomas");
    expect(normalizarIdioma(parseAcceptLanguage("hi-IN"))).toBe("pt-BR");
  });
});
