import { tituloDaAba } from "@/lib/i18n/titulo-da-aba";
import { IncidentsClient } from "./_client";

export const metadata = { title: tituloDaAba("Incidentes — Admin Plataforma") };

export default function AdminIncidentsPage() {
  return <IncidentsClient />;
}
