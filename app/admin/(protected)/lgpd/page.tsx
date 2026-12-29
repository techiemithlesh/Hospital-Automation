import { tituloDaAba } from "@/lib/i18n/titulo-da-aba";
import { LgpdAdminClient } from "./_client";

export const metadata = {
  title: tituloDaAba("LGPD — Admin"),
};

export default function AdminLgpdPage() {
  return <LgpdAdminClient />;
}
