import { tituloDaAba } from "@/lib/i18n/titulo-da-aba";
import { UsersClient } from "./_client";

export const metadata = { title: tituloDaAba("Usuários — Admin Plataforma") };

export default function AdminUsersPage() {
  return <UsersClient />;
}
