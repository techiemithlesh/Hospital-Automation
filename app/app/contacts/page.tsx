import { tituloDaAba } from "@/lib/i18n/titulo-da-aba";
import type { Metadata } from "next";
import { ContactsListClient } from "./_client";

export const dynamic = "force-dynamic";
export const metadata: Metadata = { title: tituloDaAba("Contatos") };

export default function ContactsPage() {
  return <ContactsListClient />;
}
