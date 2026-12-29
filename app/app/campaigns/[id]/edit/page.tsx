import { tituloDaAba } from "@/lib/i18n/titulo-da-aba";
import type { Metadata } from "next";

import { EditarCampanha } from "./_client";

export const dynamic = "force-dynamic";
export const metadata: Metadata = { title: tituloDaAba("Editar campanha") };

export default async function EditarCampanhaPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  return <EditarCampanha id={id} />;
}
