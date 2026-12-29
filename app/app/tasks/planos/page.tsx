import { tituloDaAba } from "@/lib/i18n/titulo-da-aba";
import type { Metadata } from "next";

import { PlanosDeTarefa } from "./_client";

export const dynamic = "force-dynamic";
export const metadata: Metadata = { title: tituloDaAba("Planos de tarefa") };

export default function PaginaDePlanosDeTarefa() {
  return <PlanosDeTarefa />;
}
