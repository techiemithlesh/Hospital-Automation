/**
 * Text the product itself writes into the database or sends to a patient has no reader
 * whose language could be looked up: it goes out in the installation's language.
 */
import { traduzir } from "./dicionario";
import { IDIOMA_PADRAO } from "./idiomas";

export function naLinguaDaInstalacao(texto: string): string {
  return traduzir(texto, IDIOMA_PADRAO);
}

/** The same object with only the named text fields translated, at any depth. */
export function camposNaLinguaDaInstalacao<T>(valor: T, campos: ReadonlySet<string>): T {
  if (Array.isArray(valor)) return valor.map((v) => camposNaLinguaDaInstalacao(v, campos)) as T;
  if (valor === null || typeof valor !== "object") return valor;
  return Object.fromEntries(
    Object.entries(valor).map(([chave, v]) => [
      chave,
      typeof v === "string" && campos.has(chave) ? naLinguaDaInstalacao(v) : camposNaLinguaDaInstalacao(v, campos),
    ]),
  ) as T;
}
