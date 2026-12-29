import { beforeAll, describe, expect, it, vi } from "vitest";

type Fn = (t: string) => boolean;
const f = {} as Record<"bloqueia" | "talvez" | "risco" | "urgencia" | "pessoa" | "promessa" | "passagem" | "saidaNoRodape", Fn>;
let textoDoAviso: typeof import("@/lib/escalacao/aviso-ao-lead").textoDoAviso;
let pecas: typeof import("@/app/api/v1/cron/agenda-reminder/route").pecasDoLembrete;
let textoDoCompromisso: (typeof import("@/lib/agenda/texto-do-aviso-de-agendamento"))["soODia"];

beforeAll(async () => {
  vi.stubEnv("NEXT_PUBLIC_PAIS_DA_INSTALACAO", "IN");
  vi.resetModules();
  const opt = await import("@/lib/opt-out/deteccao");
  const voc = await import("@/lib/pais/vocabulario-in");
  const urg = await import("@/lib/agent-engine/guardrails/sinal-de-urgencia");
  const hum = await import("@/lib/agent-engine/agent/human-handoff");
  const pro = await import("@/lib/agent-engine/guardrails/human-promise");
  f.bloqueia = opt.ehPedidoDeOptOut;
  f.talvez = opt.ehOptOutProvavel;
  f.saidaNoRodape = opt.comecaComPalavraDeSaida;
  f.risco = voc.relataRiscoMedicoNaIndia;
  f.urgencia = urg.detectUrgencySignal;
  f.pessoa = hum.detectHumanHandoffRequest;
  f.promessa = pro.detectHumanPromise;
  f.passagem = pro.detectHumanHandoffPromise;
  ({ textoDoAviso } = await import("@/lib/escalacao/aviso-ao-lead"));
  ({ pecasDoLembrete: pecas } = await import("@/app/api/v1/cron/agenda-reminder/route"));
  ({ soODia: textoDoCompromisso } = await import("@/lib/agenda/texto-do-aviso-de-agendamento"));
}, 60_000);

/** Conversa comum de clínica: nenhuma detecção pode disparar. */
const CONVERSA = [
  "What is the laser hair removal price?", "Clinic timing?", "Hair fall kaise rokein?", "I want to stop hair fall",
  "Stop hair fall treatment ka price kya hai", "Blood test report ready hai kya?", "Blood test ho gaya hai", "Do you do blood group test",
  "Can you message me the price list?", "Please send me the location", "Mujhe message karo price ke sath", "Message kar dena jab doctor aaye",
  "Why don't you message me the details", "Do you treat pigmentation?", "Botox ke baad kitna time lagta hai", "Book an appointment with the doctor tomorrow",
  "I want to talk to the doctor for a consultation, please book", "Is laser safe for face?", "Burn scar treatment hota hai?", "Mera appointment cancel karo",
  "Treatment band karna hai kya before pregnancy?", "Main kal aaungi", "Maine doctor se baat ki thi", "Face glow treatment",
  "I don't want surgery, only medicine", "No bleeding now, all good", "Bleeding nahi ho raha ab", "Not urgent, reply when free",
  "क्या लेज़र से दर्द होता है?", "फीस कितनी है?", "ब्लड टेस्ट की रिपोर्ट भेज दीजिए", "मुझे मैसेज भेज दीजिए",
  "ফি কত?", "আমাকে মেসেজ পাঠাবেন", "রক্ত পরীক্ষার রিপোর্ট কবে পাব?", "চুল পড়ার চিকিৎসা আছে?",
];

describe("parar de receber", () => {
  it.each([
    "STOP", "Stop.", "please stop", "stop messaging me", "please stop sending messages", "Don't message me again", "Don’t message me", "do not contact me",
    "unsubscribe me", "remove me from your list", "Take my number off your list", "not interested, do not contact me", "I don't want any more messages", "opt out",
    "message mat karo", "mujhe message mat bhejo", "msg mt kro", "whatsapp mat kijiye", "message bhejna band karo", "message band kar do", "list se mera number hata do",
    "मुझे मैसेज मत भेजो", "मैसेज भेजना बंद करें", "স্টপ", "আর মেসেজ পাঠাবেন না", "মেসেজ পাঠানো বন্ধ করুন",
  ])("bloqueia: %s", (t) => expect(f.bloqueia(t)).toBe(true));

  it.each([
    "raat ko message mat karo", "Don't message me, call me", "message mat karo abhi, meeting me hoon", "please stop calling me", "leave me alone",
    "band karo", "Not interested", "बंद करो", "বন্ধ করুন", "मुझे परेशान मत करो", "বিরক্ত করবেন না",
  ])("não bloqueia, mas uma pessoa confere: %s", (t) => {
    expect(f.bloqueia(t)).toBe(false);
    expect(f.talvez(t)).toBe(true);
  });

  it.each([...CONVERSA, "can you stop the pain?", "stop sending the reports to my old email", "Remove me from the waiting list", "not interested in surgery, only medicine",
    "you dont message me anymore", "bus stop ke paas hai kya?"])("não é parar: %s", (t) => expect(f.talvez(t)).toBe(false));

  it("'Stop hair fall…' não vira palavra de saída", () => {
    expect(f.saidaNoRodape("Stop hair fall treatment price")).toBe(false);
    expect(f.saidaNoRodape("Stop")).toBe(true);
  });
});

describe("risco médico", () => {
  it.each([
    "This is an emergency", "severe bleeding after procedure", "I am bleeding since morning", "bleeding is not stopping", "can't breathe", "I can’t breathe", "difficulty in breathing",
    "my face is swollen after laser", "swelling on my lips", "she fainted", "chest pain", "severe allergic reaction", "skin is burnt after laser", "I want to die",
    "my skin is turning black after filler", "khoon aa raha hai", "khoon nahi ruk raha", "saans nahi aa rahi", "saans lene me takleef", "bahut zyada bleeding ho rahi hai",
    "chehra sooj gaya hai", "behosh ho gayi", "seene me bahut dard", "skin jal gayi laser se", "खून बह रहा है", "खून नहीं रुक रहा", "सांस नहीं आ रही", "चेहरा सूज गया है",
    "আমার রক্তপাত হচ্ছে", "রক্ত পড়ছে", "রক্ত বন্ধ হচ্ছে না", "শ্বাস নিতে কষ্ট হচ্ছে", "মুখ ফুলে গেছে",
  ])("passa para uma pessoa: %s", (t) => {
    expect(f.risco(t)).toBe(true);
    expect(f.urgencia(t)).toBe(true);
  });
  it.each([...CONVERSA, "emergency contact number?", "it is not an emergency"])("não é risco: %s", (t) => expect(f.risco(t)).toBe(false));
  it("pressa sozinha dá prioridade, mas não tira a conversa do assistente", () => {
    expect(f.urgencia("urgent please call")).toBe(true);
    expect(f.risco("urgent appointment chahiye")).toBe(false);
  });
});

describe("pedido de uma pessoa", () => {
  it.each([
    "I want to talk to a human", "connect me to the receptionist", "can I speak to the doctor", "talk to someone from your team", "call me", "please call me", "call me back",
    "kisi insaan se baat karni hai", "receptionist se baat karao", "doctor sahab se baat karni hai", "mujhe call karo", "staff se baat ho sakti hai?",
    "डॉक्टर से बात करनी है", "किसी से बात करनी है", "मुझे कॉल करें", "মানুষের সাথে কথা বলতে চাই", "ডাক্তারের সঙ্গে কথা বলতে চাই", "আমাকে কল করুন",
  ])("é pedido: %s", (t) => expect(f.pessoa(t)).toBe(true));
  it.each([...CONVERSA, "I don't want to talk to a human", "don't call me back"])("não é pedido: %s", (t) => expect(f.pessoa(t)).toBe(false));
});

describe("a IA promete uma pessoa", () => {
  it.each([
    "I will connect you with our receptionist", "I'm transferring you to our team", "I have informed the doctor", "I'll check with the doctor", "Let me pass this to our clinic staff",
    "Main doctor ko bata deti hoon", "Maine team ko inform kar diya hai", "मैंने टीम को बता दिया है", "আমি টিমকে জানিয়েছি",
  ])("envolve alguém agora: %s", (t) => {
    expect(f.passagem(t)).toBe(true);
    expect(f.promessa(t)).toBe(true);
  });
  it.each(["Our team will call you shortly", "The doctor will get back to you", "We will call you back", "You will receive a call from our staff", "Hamari team aapko call karegi", "हमारी टीम आपको कॉल करेगी", "আমাদের টিম আপনাকে কল করবে"])(
    "promete retorno: %s", (t) => {
      expect(f.promessa(t)).toBe(true);
      expect(f.passagem(t)).toBe(false);
    });
  it.each([
    "Clinic opens at 10 am", "Your appointment with Dr. Rao is confirmed for Monday", "The doctor will examine your skin first", "Would you like me to connect you to our team?",
    "Consultation fee is ₹500", "Our doctors have 10 years of experience", "I will send you the address", "Aapka appointment confirm hai", "You can call us at 10 am", "डॉक्टर सुबह 10 बजे मिलते हैं", "ডাক্তার সকাল ১০টায় বসেন",
  ])("não é promessa: %s", (t) => expect(f.promessa(t)).toBe(false));
});

describe("o que o paciente lê", () => {
  it("o aviso de passagem sai em inglês", () => {
    for (const m of ["pediu_humano", "suspeita_de_opt_out", "outro", "orcamento_de_ia"] as const)
      expect(textoDoAviso(m, null, "lead-1", "en")).not.toMatch(/[ãçõéê]|equipe|você/);
  });
  it("5 de janeiro é 05/01, nunca 01/05", () => {
    const quando = new Date("2027-01-05T05:00:00Z");
    const p = pecas({ nomeDoContato: "Asha", titulo: "Visit", quando, timezone: "Asia/Kolkata", local: null, idioma: "en" });
    expect(p.dia).toMatch(/Tuesday.*05\/01/);
    expect(p.hora).toBe("10:30");
    expect(textoDoCompromisso(quando, "Asia/Kolkata", "en")).toMatch(/0?5\/0?1/);
  });
});

it("fora da Índia nada disso existe", async () => {
  vi.stubEnv("NEXT_PUBLIC_PAIS_DA_INSTALACAO", "BR");
  vi.resetModules();
  const v = await import("@/lib/pais/vocabulario-in");
  expect(v.pedeParaPararNaIndia("message mat karo")).toBe(false);
  expect(v.relataRiscoMedicoNaIndia("can't breathe")).toBe(false);
  expect(v.pedePessoaNaIndia("call me")).toBe(false);
  expect(v.prometePessoaNaIndia("our team will call you")).toBe(false);
});
