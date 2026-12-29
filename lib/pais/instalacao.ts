/**
 * O país desta INSTALAÇÃO: a Índia, salvo quando o ambiente declara o Brasil.
 *
 * O produto original assume o Brasil onde não há organização à mão (planilha,
 * webhook de formulário, busca): telefone sem DDI ganhava `+55`, e o relógio
 * caía em São Paulo. Aqui o padrão é a Índia e não exige configuração, porque
 * esquecer uma variável mandaria a mensagem do paciente para outro número.
 *
 * `NEXT_PUBLIC_PAIS_DA_INSTALACAO=BR` devolve o comportamento original. É o que
 * `vitest.config.ts` declara, para a suíte do upstream continuar valendo.
 * O nome é `NEXT_PUBLIC_` porque telas do navegador também normalizam telefone.
 *
 * Isto NÃO substitui `organizations.country`: onde a organização é conhecida,
 * quem decide é o perfil dela (`lib/legal/perfil-do-pais.ts`).
 */
export type PaisDaInstalacao = "IN" | "BR";

export function paisDaInstalacao(): PaisDaInstalacao {
  return process.env.NEXT_PUBLIC_PAIS_DA_INSTALACAO === "BR" ? "BR" : "IN";
}
