import { tituloDaAba } from "@/lib/i18n/titulo-da-aba";
import { UsageClient } from "./_client";

export const metadata = { title: tituloDaAba("Uso & Custo — Admin Plataforma") };

export default function AdminUsagePage() {
  return <UsageClient />;
}
