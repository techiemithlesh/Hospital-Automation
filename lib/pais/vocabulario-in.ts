/**
 * O VOCABULÁRIO DA ÍNDIA — inglês, hinglish (hindi em letra latina), hindi e bengali.
 *
 * As detecções determinísticas do produto (parar de receber, urgência, pedido de
 * pessoa, promessa de pessoa) são léxico português e espanhol. Aqui está o par
 * indiano delas. Cada função devolve `false` fora da instalação indiana, então os
 * detectores do upstream as somam com um `||` e o Brasil não muda.
 *
 * As frases de controle vivem em `tests/unit/vocabulario-na-india.test.ts`: ao
 * acrescentar um padrão, teste-o contra a conversa comum de uma clínica.
 */
import { paisDaInstalacao } from "./instalacao";

/** Minúsculas, sem acento latino e sem apóstrofo ("don't" → "dont"), espaços simples. */
function normalizar(texto: string): string {
  return texto
    .toLowerCase()
    .normalize("NFD")
    .replace(/[\u0300-\u036f'’‘`´]/gu, "")
    .replace(/\s+/gu, " ")
    .trim();
}

/**
 * Compila com fronteira de palavra que vale para as três escritas: `\b` não
 * enxerga devanágari nem bengali. O fonte passa por NFD porque o texto passa.
 */
function re(fonte: string): RegExp {
  return new RegExp(`(?<![\\p{L}\\p{M}\\p{N}])(?:${fonte.normalize("NFD")})`, "u");
}
/** Fim de palavra nas três escritas. */
const F = "(?![\\p{L}\\p{M}\\p{N}])";
/** Até `n` palavras quaisquer no meio, sem atravessar pontuação. */
const meio = (n: number, exceto = ""): string =>
  `(?:${exceto === "" ? "" : `(?!(?:${exceto})${F})`}[\\p{L}\\p{M}\\p{N}]+\\s+){0,${n}}`;

const algum = (padroes: readonly RegExp[], texto: string): boolean => padroes.some((p) => p.test(texto));
const naIndia = (): boolean => paisDaInstalacao() === "IN";

// ─── 1. PARAR DE RECEBER ────────────────────────────────────────────────────

const MSG = "(?:messages?|msgs?|mesages?|sms|texts?|whatsapp)";
const PROMO = "(?:messages?|msgs?|sms|texts?|offers?|promotions?|ads?|spam|updates?|notifications?|newsletters?)";
const FAZER = "(?:karo|kro|karna|krna|kariye|kijiye|kijiyega|kare|karen|karein|bhejo|bhejna|bhejiye|bhejiyega|bheje|bhejen|bhejein|bheja karo)";
const FECHAR = "(?:karo|kro|kariye|kijiye|kare|karen|karein|kar do|kardo|kr do|krdo|kar dijiye)";
const MSG_HI = "(?:मैसेज|मेसेज|मैसेज़|संदेश|एसएमएस)";
const MSG_BN = "(?:মেসেজ|ম্যাসেজ|মেসেজগুলো|বার্তা|এসএমএস)";

const PARAR: readonly RegExp[] = [
  re(`(?:stop|quit) (?:sending|texting|messaging|msging|contacting|spamming)${F}(?! (?:me )?(?:the |my |any )?(?:reports?|bills?|invoices?|prescriptions?|medicines?|otp|links?)${F})`),
  re(`(?<!(?:you|u|they|we|he|she|who|doctor|clinic|staff|people) )(?:do not|dont|never) (?:text|message|msg|contact|whatsapp) (?:me|us)(?= ?(?:$|[.,!?;]|again|any ?more|ever|please|pls|plz))`),
  re(`(?<!(?:you|u|they|we|he|she|who|doctor|clinic|staff|people) )(?:do not|dont|never) send (?:me |us )?(?:any |more |anymore |these |such |your |promotional )*${PROMO}${F}`),
  re(`(?:do not|dont) (?:want|wish)(?: to (?:receive|get))? (?:any |more |these |such |your |promotional )*${PROMO}${F}`),
  re(`unsubscribe${F}`),
  re(`opt (?:me )?out${F}`),
  re(`(?:remove|delete|take) (?:me|my (?:number|no|contact|name)) (?:off|from) (?:your |the |this |ur )?(?:mailing |broadcast |contact |marketing |whatsapp )?(?:list|group|database|contacts)${F}`),
  re(`${MSG} ${meio(1)}(?:mat|mt|na) ${FAZER}${F}`),
  re(`${MSG} (?:(?:bhejna|bhejne|karna|krna) )?(?:band|bandh|bnd) ${FECHAR}${F}`),
  re(`(?:list|group) se (?:mera |mere )?(?:(?:number|no|naam) )?(?:hata|hatao|nikal|nikalo|delete|remove)`),
  re(`${MSG_HI} ${meio(1)}(?:मत|न|ना) (?:भेज|कर)`),
  re(`${MSG_HI} (?:(?:भेजना|करना) )?(?:बंद|बन्द) (?:कर|कीजिए|कीजिये)`),
  re(`${MSG_BN} ${meio(1)}(?:পাঠাবেন|পাঠাবে|পাঠিও|পাঠিয়ো|করবেন|করবে|করো|দেবেন|দিবেন|দিও) না${F}`),
  re(`${MSG_BN} (?:(?:পাঠানো|করা|দেওয়া) )?বন্ধ (?:কর|করুন)`),
];

/** A mensagem inteira é a palavra. */
const PALAVRA_SOZINHA = re(`(?:unsub|optout|opt out|stop stop|stop (?:please|pls|plz|now|all)|(?:please|pls|plz) stop|स्टॉप|স্টপ)[\\s.!]*$`);

/** Pede para parar AGORA, à NOITE ou POR AQUI: não é descadastro, uma pessoa lê. */
const RESSALVA = re(
  `(?:before|after|until|till|tonight|night|morning|evening|afternoon|today|tomorrow|(?:other|another|different|this|wrong) (?:number|no)|call (?:me|instead)|email|\\d+ ?(?:am|pm|baje)|raat|subah|shaam|sham|abhi|kal|aaj|dusre|doosre|is number|call kar|phone kar|रात|सुबह|शाम|अभी|दूसरे|কাল|রাতে|সকালে|অন্য)${F}`,
);

const TALVEZ_PARAR: readonly RegExp[] = [
  re(`(?:stop|quit) (?:calling|bothering|disturbing|harassing)${F}`),
  re(`leave me alone${F}`),
  re(`(?:do not|dont) (?:disturb|bother) (?:me|us)${F}`),
  re(`(?:pareshan|paresan|tang|disturb) (?:mat|mt|na) ${FECHAR}`),
  re(`(?:परेशान|तंग) (?:मत|न|ना) कर`),
  re(`বিরক্ত (?:করবেন|করবে|করো) না${F}`),
];
const TALVEZ_SOZINHA = new RegExp(
  `^\\P{L}*(?:${`stop it|not interested|no thanks not interested|(?:please |pls )?(?:band|bandh) ${FECHAR}|बंद करो|बंद करें|बंद कीजिए|বন্ধ করুন|বন্ধ করো`.normalize("NFD")})[^\\p{L}\\p{M}]*$`,
  "u",
);

/** Pedido inequívoco: quem chama grava o bloqueio. */
export function pedeParaPararNaIndia(texto: string): boolean {
  if (!naIndia()) return false;
  const t = normalizar(texto);
  if (new RegExp(`^\\P{L}*${PALAVRA_SOZINHA.source}`, "u").test(t)) return true;
  return algum(PARAR, t) && !RESSALVA.test(t) && !t.includes("?");
}

/** Pedido provável (inclui o inequívoco): o robô cala e uma pessoa confirma. */
export function talvezPecaParaPararNaIndia(texto: string): boolean {
  if (!naIndia()) return false;
  const t = normalizar(texto);
  return pedeParaPararNaIndia(texto) || algum(PARAR, t) || algum(TALVEZ_PARAR, t) || TALVEZ_SOZINHA.test(t);
}

// ─── 2. RISCO MÉDICO E URGÊNCIA ─────────────────────────────────────────────

const NAO = "nahi|nhi|nahin|nai|no|not|नहीं|नही|না";
/** "blood test", "blood report": é exame, não sangramento. */
const EXAME = "tests?|reports?|samples?|groups?|pressure|sugar|bank|work|टेस्ट|रिपोर्ट|जांच|পরীক্ষা|টেস্ট|রিপোর্ট";
const ROSTO = "(?:face|lips?|tongue|throat|eyes?|neck|eyelids?)";
const ROSTO_HG = "(?:chehra|chehre|face|muh|munh|aankh|aankhe|ankh|honth|hoth|gala|jeebh)";

const RISCO_MEDICO: readonly RegExp[] = [
  re(`(?<!(?:no|not|non|not an|not a) )(?:medical )?emergency${F}(?! (?:contact|number|light))`),
  re(`(?:cant|cannot|can not|unable to|not able to|difficulty(?: in)?|trouble|problem(?: in)?|hard to|struggling to) breath(?:e|ing)?${F}`),
  re(`(?:breathless|breathlessness|shortness of breath|choking)${F}`),
  re(`(?:heavy|severe|continuous|continuously|excessive|nonstop|non stop|too much|lot of|lots of) (?:bleeding|blood)${F}(?! (?:${EXAME})${F})`),
  re(`(?<!(?:no|not|without|stopped|any) )bleeding (?:a lot|heavily|badly|not stopping|wont stop|doesnt stop|is not stopping|since|continuously|after|from|started)${F}`),
  re(`(?:am|im|is|are|started|still|keeps?) bleeding${F}`),
  re(`(?:losing blood|vomiting blood|blood (?:is )?coming)${F}`),
  re(`(?<!(?:no|not) )${ROSTO} (?:is |are |has |have |got |getting |became |looks )?(?:very |badly |too |so |all )?(?:swollen|swelling|swelled)${F}`),
  re(`(?:swelling|swollen) (?:on |in |of )?(?:my |the )?${ROSTO}${F}`),
  re(`(?:anaphyla\\p{L}+|(?:severe|serious|bad) (?:allergic|allergy|reaction))`),
  re(`(?:unconscious|fainted|passed out|collapsed|having a seizure|seizures|heart attack|chest pain|overdosed?)${F}`),
  re(`(?:(?:severe|unbearable|extreme|intense) pain|pain is unbearable)${F}`),
  re(`(?:suicid\\p{L}*|kill myself|want to die|end my life)`),
  re(`(?:skin|face) (?:is |got |has )?(?:burnt|burned)${F}|severe burns?${F}(?! (?:scars?|marks?))`),
  re(`skin (?:is |has )?(?:turned|turning) (?:black|blue|white|purple)${F}`),
  re(`(?:lost (?:my )?(?:vision|eyesight)|vision loss|(?:cant|cannot) see (?:from|with) my)${F}`),
  // hinglish
  re(`(?:khoon|khun|blood|bleeding) ${meio(3, `${NAO}|${EXAME}`)}(?:aa|aaa|nikal|nikl|beh|bah|ho) ?(?:raha|rha|rahi|rhi|rahe|rhe)${F}`),
  re(`(?:khoon|khun|blood|bleeding) ${meio(1)}(?:nahi|nhi|nahin) (?:ruk|rukk|band)`),
  re(`(?:saans|sans|saas|breathing) ${meio(2)}(?:nahi|nhi|nahin|takleef|taklif|dikkat|problem|phool|phul|atak)`),
  re(`(?:behosh|chakkar (?:aa|khake|kha ke))`),
  re(`${ROSTO_HG} ${meio(2, NAO)}(?:suj|sooj|sujh|swell)`),
  re(`(?:seene|sine|chhati|chati) (?:me|mein|mai) ${meio(1)}dard${F}`),
  re(`(?:dard ${meio(1)}(?:bardasht|bardaasht|sahan|sehan) |bardasht (?:nahi|nhi) ho)`),
  re(`(?:skin|chehra|face|twacha) ${meio(1, NAO)}jal (?:gaya|gayi|gya|gyi|raha|rahi)${F}`),
  // hindi
  re(`(?:खून|ख़ून|ब्लीडिंग|रक्त) ${meio(3, `${NAO}|${EXAME}`)}(?:आ|बह|निकल|हो) (?:रह)`),
  re(`(?:खून|ख़ून|ब्लीडिंग) ${meio(1)}(?:नहीं|नही) (?:रुक|बंद)`),
  re(`(?:सांस|साँस) ${meio(2)}(?:नहीं|नही|तकलीफ|दिक्कत|परेशानी|फूल)`),
  re(`(?:बेहोश|इमरजेंसी|इमरजेन्सी|आपातकाल|सीने में ${meio(1)}दर्द)`),
  re(`(?:चेहरा|चेहरे|आंख|आँख|होंठ|गला|मुंह|मुँह) ${meio(2, NAO)}सूज`),
  // bengali
  re(`(?:রক্তপাত|রক্তক্ষরণ|ব্লিডিং) ${meio(2, NAO)}(?:হচ্ছে|হয়েছে|শুরু)(?! না)`),
  re(`রক্ত ${meio(2, `${NAO}|${EXAME}`)}(?:পড়ছে|ঝরছে|বের|বেরোচ্ছে|আসছে)`),
  re(`(?:রক্ত|রক্তপাত|ব্লিডিং) ${meio(1)}(?:থামছে|বন্ধ হচ্ছে) না`),
  re(`(?:শ্বাস|নিঃশ্বাস|শ্বাসকষ্ট)(?: ${meio(2)}(?:কষ্ট|পারছি না|সমস্যা)| ?(?:হচ্ছে))`),
  re(`(?:অজ্ঞান|ইমার্জেন্সি|ইমারজেন্সি|বুকে ${meio(1)}(?:ব্যথা|ব্যাথা))`),
  re(`(?:মুখ|চোখ|ঠোঁট|গলা|জিভ) ${meio(1, NAO)}ফুলে`),
];

const SO_URGENTE = re(
  `(?:(?<!(?:not|no|nothing) )urgent(?:ly)?${F}|turant${F}|अर्जेंट|अर्जेन्ट|तुरंत|জরুরি|জরুরী|আর্জেন্ট)`,
);

/** Relato de risco à saúde: passa a conversa para uma pessoa, a qualquer hora. */
export function relataRiscoMedicoNaIndia(texto: string): boolean {
  return naIndia() && algum(RISCO_MEDICO, normalizar(texto));
}

/** Risco médico OU pressa declarada: só prioridade de alerta. */
export function sinalDeUrgenciaNaIndia(texto: string): boolean {
  return naIndia() && (relataRiscoMedicoNaIndia(texto) || SO_URGENTE.test(normalizar(texto)));
}

/** O que o paciente lê quando relata risco. 112 é o número único de emergência da Índia. */
export const AVISO_DE_RISCO_MEDICO_IN =
  "I am alerting our team about this now. If this is a medical emergency, please call 112 or go to the nearest hospital right away. Do not wait for a reply here.";

// ─── 3. PEDIDO DE UMA PESSOA ────────────────────────────────────────────────

const GENTE = "(?:human|real person|person|someone|somebody|agent|executive|representative|receptionist|reception|staff|team|manager|operator|customer care|front desk)";
const MEDICO = "(?:doctors?|dr|doc)";
const GENTE_HG = "(?:insaan|insan|aadmi|admi|kisi|staff|receptionist|reception|manager|executive|agent|team|human|person|madam)";
const FALAR_HG = "(?:baat|bat|baath) (?:karni|karna|krni|krna|karao|karwa\\p{L}*|kara (?:do|dijiye)|karaiye|kar sakt\\p{L}*|kr skt\\p{L}*|ho sakti|karni h)";
const FALAR_HI = "बात (?:करनी|करना|कराओ|कराइए|कराइये|कराएं|करवा|करा|कर सकत|हो सकती)";
const FALAR_BN = "কথা (?:বলতে চাই|বলতে পারি|বলব|বলবো|বলা যাবে|বলিয়ে|বলান)";

const pedidoPor = (en: string, hg: string, hi: string, bn: string): readonly RegExp[] => [
  re(`(?<!(?:dont|not) (?:want|need|wish) to )(?:talk|speak|chat) (?:to|with) ${meio(2)}${en}${F}`),
  re(`(?:connect|transfer) (?:me |us )?(?:to|with) ${meio(2)}${en}${F}`),
  re(`${hg} (?:sahab |saab |ji |member )?se ${meio(2, "nahi|nhi")}${FALAR_HG}`),
  re(`${hi}[\\p{L}\\p{M}]* (?:साहब |जी )?से ${meio(2, "नहीं|नही")}${FALAR_HI}`),
  re(`${bn}[\\p{L}\\p{M}]* (?:সঙ্গে|সাথে) ${meio(2)}${FALAR_BN}`),
];

const PEDE_PESSOA: readonly RegExp[] = [
  ...pedidoPor(GENTE, GENTE_HG, "(?:इंसान|आदमी|किसी|स्टाफ|रिसेप्शन|मैनेजर|टीम|व्यक्ति)", "(?:মানুষ|কারো|কারও|স্টাফ|রিসেপশন|ম্যানেজার|টিম)"),
  re(`(?:need|want|get me) (?:a |an )?(?:real |live )?(?:human|person|agent)${F}`),
  re(`(?:please|pls|plz|kindly|can you|could you|can someone|can somebody) (?:please |pls |plz )?(?:call|phone) me${F}`),
  re(`(?<!(?:dont|not|never) )(?:call|phone) me (?:back|now|please|pls|plz|asap|urgently)${F}`),
  re(`(?:call|phone) (?:back )?(?:karo|kro|kijiye|kariye|karein|karen|kar do|kardo|kr do|krdo|karwao|kar dijiye)${F}`),
  re(`(?:कॉल|फोन|फ़ोन) (?:करो|करें|कीजिए|कीजिये|कर दो|कर दीजिए|करवा)`),
  re(`(?:কল|ফোন) (?:করুন|করো|করেন|দিন)${F}`),
];
const SO_CALL_ME = /^\P{L}*call me\P{L}*$/u;
const PEDE_MEDICO: readonly RegExp[] = pedidoPor(MEDICO, MEDICO, "(?:डॉक्टर|डाक्टर)", "(?:ডাক্তার|ডক্টর)");
/** Falar com o médico PARA consultar é agendamento, e o assistente sabe agendar. */
const AGENDAMENTO = re(`(?:appoint|appoinment|apointment|consult|book|slot|schedule|अपॉइंट|अपॉइन्ट|कंसल्ट|অ্যাপয়েন্ট|এপয়েন্ট|বুক)`);

export function pedePessoaNaIndia(texto: string): boolean {
  if (!naIndia()) return false;
  const t = normalizar(texto);
  if (SO_CALL_ME.test(t) || algum(PEDE_PESSOA, t)) return true;
  return algum(PEDE_MEDICO, t) && !AGENDAMENTO.test(t);
}

// ─── 4. A IA PROMETEU UMA PESSOA ────────────────────────────────────────────

const EQUIPE = "(?:team|staff|doctors?|receptionist|reception|manager|representative|executive|someone|somebody|specialist|coordinator|colleague|supervisor|counsell?or|human|agent|front desk|person)";
const DET = "(?:the |our |a |an |my )?(?:clinic |medical |support |reception |human |real )?";
const VOU = "(?:will|ill|well|im|am|ive|weve|have|going to|let me|just|already|now)";
const EQUIPE_HG = "(?:team|staff|doctor|receptionist|reception|manager|executive|koi)";
const EQUIPE_HI = "(?:टीम|स्टाफ|डॉक्टर|रिसेप्शन|रिसेप्शनिस्ट|मैनेजर)";
const EQUIPE_BN = "(?:টিম|স্টাফ|ডাক্তার|রিসেপশন|ম্যানেজার)";

/** Envolver alguém agora: encaminhar, avisar, consultar. */
const PROMETE_PASSAR: readonly RegExp[] = [
  re(`${VOU} ${meio(2, "not|never|cant|cannot")}(?:connect|transfer|forward|pass|hand|escalat|redirect)\\p{L}* ${meio(5)}(?:to|with) ${DET}${EQUIPE}${F}`),
  re(`${VOU} ${meio(2, "not|never|cant|cannot")}(?:inform|notify|notif|alert|ask|tell|told)\\p{L}* ${DET}${EQUIPE}${F}`),
  re(`${VOU} ${meio(2, "not|never|cant|cannot")}(?:check|confirm|verify|checking|confirming) (?:this |it |that )?with ${DET}${EQUIPE}${F}`),
  re(`${EQUIPE_HG} (?:ko|se) ${meio(3)}(?:bata|bol|inform|forward|connect|transfer|pass|puch|pooch|confirm) ?${meio(1)}(?:deta|deti|diya|dunga|dungi|doonga|doongi|karta|karti|karwa|leta|leti|raha|rahi|rha|rhi|kar)`),
  re(`${EQUIPE_HI}[\\p{L}\\p{M}]* (?:को|से) ${meio(3)}(?:बता|सूचित|कनेक्ट|ट्रांसफर|फॉरवर्ड|जोड़|पूछ|कन्फर्म) ${meio(1)}(?:दिया|देती|देता|दूंगी|दूंगा|रही|रहा|कर|लेती|लेता)`),
  re(`${EQUIPE_BN}[\\p{L}\\p{M}]* ${meio(3)}(?:জানাচ্ছি|জানিয়েছি|জানিয়ে দিচ্ছি|জানিয়ে দিয়েছি|জানাব|জানাবো|সংযোগ কর|ট্রান্সফার কর|কানেক্ট কর)`),
];

/** Alguém vai retornar depois. */
const PROMETE_RETORNO: readonly RegExp[] = [
  re(`${EQUIPE} ${meio(3, "not|never")}(?:will|shall|is going to) ${meio(2, "not|never")}(?:call|contact|reach|get back|get in touch|respond|reply|message|text|connect with|follow up)${F}`),
  re(`(?:we will|well|i will|ill) ${meio(2, "not|never")}(?:call you|contact you|get back to you|reach out to you|revert)${F}`),
  re(`(?:will|shall) (?:get|receive) (?:a )?(?:call|message)(?: back)? from ${DET}${EQUIPE}${F}`),
  re(`${EQUIPE_HG} ${meio(4, "nahi|nhi")}(?:call|phone|contact|message|msg|reply|sampark) ${meio(1, "nahi|nhi")}(?:karegi|karenge|karega|karengi|kregi|krenge|krega)${F}`),
  re(`${EQUIPE_HI}[\\p{L}\\p{M}]* ${meio(4, "नहीं|नही")}(?:कॉल|फोन|फ़ोन|संपर्क|मैसेज) ${meio(1, "नहीं|नही")}(?:करेगी|करेंगे|करेगा|करेंगी)`),
  re(`${EQUIPE_BN}[\\p{L}\\p{M}]* ${meio(4)}(?:কল|ফোন|যোগাযোগ|মেসেজ) (?:করবে|করবেন)(?! না)`),
];

export function prometePassarNaIndia(corpo: string): boolean {
  return naIndia() && algum(PROMETE_PASSAR, normalizar(corpo));
}

export function prometePessoaNaIndia(corpo: string): boolean {
  return naIndia() && (prometePassarNaIndia(corpo) || algum(PROMETE_RETORNO, normalizar(corpo)));
}
