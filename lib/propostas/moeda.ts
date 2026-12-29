// lib/propostas/moeda.ts
import { TAG_PADRAO } from "@/lib/i18n/idiomas";

export function formatarMoeda(cents: number, iso: string): string {
  return (cents / 100).toLocaleString(TAG_PADRAO, { style: "currency", currency: iso });
}

/** The PDF's built-in font has no rupee sign: it would print another character. */
export function moedaNoPdf(cents: number, iso: string): string {
  return formatarMoeda(cents, iso).replace("₹", "Rs. ");
}
