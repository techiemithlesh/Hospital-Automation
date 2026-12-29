import { tituloDaAba } from "@/lib/i18n/titulo-da-aba";
import { TenantsClient } from "./_client";

export const metadata = { title: tituloDaAba("Tenants — Admin Plataforma") };

export default function AdminTenantsPage() {
  return <TenantsClient />;
}
