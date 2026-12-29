import { tituloDaAba } from "@/lib/i18n/titulo-da-aba";
import { DashboardClient } from "./_client";

export const metadata = { title: tituloDaAba("Dashboard — Admin Plataforma") };

export default function AdminDashboardPage() {
  return <DashboardClient />;
}
