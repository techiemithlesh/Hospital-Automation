/**
 * The form field names that carry the person's NAME and PHONE, shared by every door a
 * form lead comes through (Meta Lead Ads, generic webhook, Elementor).
 *
 * The list is closed on purpose: a form can also ask for "guardian's phone", and
 * guessing by prefix would save the wrong number as the patient's. Whatever isn't
 * here stays visible among the form's answers.
 */
export function chaveDeFormulario(bruto: string): string {
  return bruto
    .normalize("NFD")
    // Latin accents only. Hindi and Bengali vowel signs are part of the word.
    .replace(/[\u0300-\u036f]/g, "")
    .normalize("NFC")
    .trim()
    .toLowerCase()
    .replace(/[^\p{L}\p{M}\p{N}]+/gu, "_")
    .replace(/^_+|_+$/g, "");
}

const chaves = (nomes: string[]): readonly string[] => nomes.map(chaveDeFormulario);

export const NOMES_NA_INDIA = chaves([
  "your name",
  "your full name",
  "patient name",
  "patient's name",
  "patient full name",
  "name of patient",
  "what is your name",
  "what's your name",
  "नाम",
  "पूरा नाम",
  "आपका नाम",
  "आपका पूरा नाम",
  "मरीज का नाम",
  "मरीज़ का नाम",
  "নাম",
  "আপনার নাম",
  "রোগীর নাম",
]);

export const TELEFONES_NA_INDIA = chaves([
  "whatsapp number",
  "whatsapp no",
  "whatsapp mobile number",
  "mobile number",
  "mobile no",
  "mobile",
  "mobile phone",
  "contact number",
  "contact no",
  "phone no",
  "cell number",
  "your phone number",
  "your whatsapp number",
  "your mobile number",
  "your contact number",
  "patient phone number",
  "patient mobile number",
  "what is your phone number",
  "what is your whatsapp number",
  "what is your mobile number",
  "फोन",
  "फोन नंबर",
  "फ़ोन नंबर",
  "मोबाइल",
  "मोबाइल नंबर",
  "मोबाइल नम्बर",
  "व्हाट्सएप नंबर",
  "व्हाट्सऐप नंबर",
  "व्हाट्सप्प नंबर",
  "संपर्क नंबर",
  "आपका फोन नंबर",
  "आपका मोबाइल नंबर",
  "आपका व्हाट्सएप नंबर",
  "ফোন নম্বর",
  "মোবাইল নম্বর",
  "হোয়াটসঅ্যাপ নম্বর",
]);
