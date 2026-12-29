import { tituloDaAba } from "@/lib/i18n/titulo-da-aba";
import { UserDetailClient } from "./_client";

export const metadata = { title: tituloDaAba("Detalhe de Usuário — Admin Plataforma") };

export default async function AdminUserDetailPage({
  params,
}: {
  params: Promise<{ id: string }>;
}) {
  const { id } = await params;
  return <UserDetailClient id={id} />;
}
