import { chavesDoCatalogo, entradaDoCatalogo } from "./catalogos";
import type { Idioma } from "./idiomas";

/**
 * Translates a finished sentence that carries values inside it.
 *
 * The server writes messages such as `Janela de 500 dias: o relatório cobre no
 * máximo 366.`; by the time they reach the screen the numbers are already in the
 * text, so an exact catalog lookup never finds them. Catalog keys that contain
 * `{}` are read as patterns: each `{}` captures a value, and the captured values
 * go into the translation in the same order.
 *
 * Short keys (`{} dias`) are left out on purpose: they would match almost any
 * text, including what a person typed.
 */
const LETRAS_MINIMAS = 12;
const TETO_DA_MEMORIA = 2_000;

type Padrao = { regex: RegExp; traducao: string; letras: number };

const padroes = new Map<Idioma, readonly Padrao[]>();
const memoria = new Map<string, string | null>();

function escapar(texto: string): string {
  return texto.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

function padroesDo(idioma: Idioma): readonly Padrao[] {
  const prontos = padroes.get(idioma);
  if (prontos) return prontos;
  const chaves = chavesDoCatalogo(idioma);
  // The catalog may still be on its way in the browser: do not freeze an empty list.
  if (!chaves) return [];
  const lista: Padrao[] = [];
  for (const chave of chaves) {
    if (!chave.includes("{}")) continue;
    const letras = (chave.match(/\p{L}/gu) ?? []).length;
    if (letras < LETRAS_MINIMAS) continue;
    const traducao = entradaDoCatalogo(idioma, chave);
    if (!traducao) continue;
    lista.push({
      regex: new RegExp(`^${chave.split("{}").map(escapar).join("([\\s\\S]*?)")}$`),
      traducao,
      letras,
    });
  }
  // The most specific sentence wins over the most generic one.
  lista.sort((a, b) => b.letras - a.letras);
  padroes.set(idioma, lista);
  return lista;
}

export function traduzirComValores(texto: string, idioma: Idioma): string | undefined {
  const chave = `${idioma}\u0000${texto}`;
  const lembrado = memoria.get(chave);
  if (lembrado !== undefined) return lembrado ?? undefined;
  const lista = padroesDo(idioma);
  if (lista.length === 0) return undefined;

  let resultado: string | null = null;
  for (const { regex, traducao } of lista) {
    const achado = regex.exec(texto);
    if (!achado) continue;
    let i = 0;
    resultado = traducao.replace(/\{\}/g, () => {
      const valor = achado[++i] ?? "";
      return entradaDoCatalogo(idioma, valor) ?? valor;
    });
    break;
  }
  if (memoria.size >= TETO_DA_MEMORIA) memoria.clear();
  memoria.set(chave, resultado);
  return resultado ?? undefined;
}
