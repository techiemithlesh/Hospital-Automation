/**
 * Telefone indiano → E.164 (`+919876543210`), ou `null` quando não dá para saber.
 *
 * Aceita o que se escreve na Índia: 10 dígitos, `0` de tronco na frente,
 * `91`/`0091`/`+91` com ou sem separador, e `+91 (0)98…`. Celular começa em 6–9;
 * fixo é DDD (STD) + número e também soma 10 dígitos, então a régua é não
 * começar em zero. Número com `+` de OUTRO país é respeitado como está.
 * Truncado devolve `null`: completar por palpite seria escrever para outra pessoa.
 */
const NACIONAL_IN = /^[1-9]\d{9}$/;

export function normalizarTelefoneIN(raw: unknown): string | null {
  if (typeof raw !== "string" || !raw.trim()) return null;
  let digitos = raw.replace(/\D/g, "");
  let internacional = raw.trim().startsWith("+");
  if (!internacional && digitos.startsWith("00")) {
    digitos = digitos.slice(2);
    internacional = true;
  }

  if (internacional && !digitos.startsWith("91")) {
    return /^[1-9]\d{7,14}$/.test(digitos) ? `+${digitos}` : null;
  }

  let nacional = digitos;
  if (internacional || digitos.length === 12 || digitos.length === 13) {
    if (!digitos.startsWith("91")) return null;
    nacional = digitos.slice(2);
  }
  if (nacional.length === 11 && nacional.startsWith("0")) nacional = nacional.slice(1);
  return NACIONAL_IN.test(nacional) ? `+91${nacional}` : null;
}
