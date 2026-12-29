import { tituloDaAba } from "@/lib/i18n/titulo-da-aba";
import { LgpdRequestAdminDetail } from "./_client";

export const metadata = {
  title: tituloDaAba("Solicitação LGPD — Admin"),
};

export default async function AdminLgpdRequestPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  return <LgpdRequestAdminDetail id={id} />;
}
