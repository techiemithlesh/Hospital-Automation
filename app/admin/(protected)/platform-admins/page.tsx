import { tituloDaAba } from "@/lib/i18n/titulo-da-aba";
import { PlatformAdminsClient } from "./_client";

export const metadata = { title: tituloDaAba("Platform Admins — Admin Plataforma") };

export default function AdminPlatformAdminsPage() {
  return <PlatformAdminsClient />;
}
