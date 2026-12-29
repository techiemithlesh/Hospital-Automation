#!/usr/bin/env bash
# Idioma da LINHA DE COMANDO do kit — o idioma em que install.sh/_common.sh
# falam com quem instala. É DISTINTO do idioma que o CRM instalado usa com os
# clientes da empresa (aquele mora em user_metadata.locale/organizations, e
# continua todo em português por padrão, escolhido pela pessoa na tela).
#
# Quem decide o idioma é `perguntar_idioma_cli` (só o install.sh a chama), e ela
# consulta, nesta ordem: DESKCOMM_IDIOMA_CLI no ambiente, a linha guardada no
# .env de uma execução anterior e, por último, a pergunta interativa. Este
# arquivo NÃO lê o ambiente ao ser carregado: `update.sh` e os demais scripts o
# recarregam DEPOIS de `load_env` (que traz DESKCOMM_IDIOMA_CLI do .env), e ler
# lá misturaria mensagens em espanhol de `_common.sh` com as em português do
# próprio script. Sem `perguntar_idioma_cli`, o idioma é pt-BR — o original de
# todo texto deste kit, e o que qualquer instalação existente continua vendo.
IDIOMA_CLI="${IDIOMA_CLI:-pt-BR}"

# Tabela pt-BR → es. A CHAVE é sempre o texto em português, byte a byte — o
# mesmo contrato de lib/i18n/dicionario.ts na aplicação web: a chave nunca
# muda, só o valor por idioma. Mensagem com valor que só existe em tempo de
# execução (nome de arquivo, URL, número, saída de outro comando) usa
# placeholders {1}, {2}… na chave E no valor; quem chama passa os valores como
# argumentos de t(), nunca embutidos na chave. Placeholder por posição, e não
# %s do printf, porque texto de erro real às vezes carrega um % de verdade
# (porcentagem, encoding de URL) — com {N} isso nunca precisa de escape.
# A tabela só é montada em bash >= 4.4. Em 4.2 (CentOS 7) a atribuição composta
# recusa toda chave que começa com "[" ou contém "[…]" ("bad array subscript"):
# a tabela sairia furada e com erros no terminal. Medido com bash:4.2 (falha),
# 4.4, 5.0, 5.1 e 5.2 (carregam); 4.3 não foi testado, e 4.4 é o piso medido.
# Sem tabela, t() devolve a própria chave em português — o comportamento que
# esse bash sempre teve — e perguntar_idioma_cli não oferece o espanhol.
# I18N_BASH_MINIMO (major*100+minor) existe para os testes simularem bash antigo.
_I18N_TABELA=0
if [ $((BASH_VERSINFO[0] * 100 + BASH_VERSINFO[1])) -ge "${I18N_BASH_MINIMO:-404}" ]; then
_I18N_TABELA=1
declare -A _ES=(
  ["Este servidor usa arquitetura '{1}', mas o DeskcommCRM não publica imagens para ela (linux/amd64 e linux/arm64 estão disponíveis)."]="Este servidor usa arquitectura '{1}', pero DeskcommCRM no publica imágenes para ella (linux/amd64 y linux/arm64 están disponibles)."
  ["  Use uma VPS x86_64/amd64 ou ARM64/aarch64. Repetir o download não resolve."]="  Usa una VPS x86_64/amd64 o ARM64/aarch64. Repetir la descarga no soluciona nada."
  ["Este servidor usa arquitetura '{1}', e as imagens publicadas do DeskcommCRM são linux/amd64 e linux/arm64."]="Este servidor usa arquitectura '{1}', y las imágenes publicadas de DeskcommCRM son linux/amd64 y linux/arm64."
  ["  (WAHA trocado para a variante oficial ARM64: {1})"]="  (WAHA cambiado a la variante oficial ARM64: {1})"
  ["  (WAHA atualizado para {1}: a versão anterior tem defeito conhecido no WhatsApp)"]="  (WAHA actualizado a {1}: la versión anterior tiene un defecto conocido con WhatsApp)"
  ["  ⚠ Só uma das duas chaves dos avisos com o app fechado (VAPID_PUBLIC_KEY e VAPID_PRIVATE_KEY) está no .env. Não gerei a outra, para não quebrar o par."]="  ⚠ Solo una de las dos claves de los avisos con la app cerrada (VAPID_PUBLIC_KEY y VAPID_PRIVATE_KEY) está en el .env. No generé la otra, para no romper el par."
  ["  ⚠ Não criei as chaves dos avisos com o app fechado: não consigo escrever no .env. Confira a permissão do arquivo e rode a atualização de novo."]="  ⚠ No creé las claves de los avisos con la app cerrada: no puedo escribir en el .env. Revisa el permiso del archivo y ejecuta la actualización de nuevo."
  ["    Para o kit gerar um par novo, apague as duas linhas e rode: bash hostgator-setup-kit/update.sh"]="    Para que el kit genere un par nuevo, borra las dos líneas y ejecuta: bash hostgator-setup-kit/update.sh"
  ["  ⚠ Não consegui gerar as chaves dos avisos com o app fechado; o resto segue normal. Para tentar de novo: bash hostgator-setup-kit/update.sh"]="  ⚠ No pude generar las claves de los avisos con la app cerrada; lo demás sigue normal. Para intentarlo de nuevo: bash hostgator-setup-kit/update.sh"
  ["✓ app e worker reiniciados para ligar os avisos com o app fechado"]="✓ app y worker reiniciados para activar los avisos con la app cerrada"
  ["⚠ Criei as chaves dos avisos com o app fechado, mas não consegui reiniciar o app e o worker. Os avisos ligam quando eles reiniciarem, o que acontece sozinho na próxima atualização."]="⚠ Creé las claves de los avisos con la app cerrada, pero no pude reiniciar la app y el worker. Los avisos se activan cuando se reinicien, lo que ocurre solo en la próxima actualización."
  ["✓ chaves dos avisos com o app fechado criadas (uma vez só: não troque, trocar desliga os avisos de todo aparelho já inscrito)"]="✓ claves de los avisos con la app cerrada creadas (una sola vez: no las cambies, cambiarlas apaga los avisos de todo dispositivo ya suscrito)"
  ["Como esta instalação JÁ EXISTE, sigo em frente: as imagens da versão alvo serão construídas nesta própria VPS."]="Como esta instalación YA EXISTE, sigo adelante: las imágenes de la versión destino se construirán en esta misma VPS."
  ["Leva de 15 a 25 minutos. Uma instalação NOVA exige x86_64/amd64 ou ARM64/aarch64 com imagens publicadas."]="Tarda de 15 a 25 minutos. Una instalación NUEVA requiere x86_64/amd64 o ARM64/aarch64 con imágenes publicadas."
  ["  (rede '{1}' criada — é por ela que o Traefik alcança o CRM)"]="  (red '{1}' creada: por ella Traefik llega al CRM)"
  ["A rede Docker '{1}' (a do Nginx Proxy Manager) não existe.
Rode 'docker network ls', identifique a rede do seu NPM (Settings > a que o
contêiner dele já está conectado) e ponha PROXY_NETWORK_NAME=<nome> no .env
antes de tentar de novo."]="La red Docker '{1}' (la del Nginx Proxy Manager) no existe.
Ejecuta 'docker network ls', identifica la red de tu NPM (Settings > la red a
la que su contenedor ya está conectado) y pon PROXY_NETWORK_NAME=<nombre> en
el .env antes de volver a intentarlo."
  ["Não consegui criar a rede Docker '{1}'. O Docker respondeu:
  {2}"]="No pude crear la red Docker '{1}'. Docker respondió:
  {2}"
  ["A rede Docker '{1}' não existe.
Rode 'docker network ls', identifique a rede do seu Traefik e ponha
TRAEFIK_NETWORK=<nome> no .env antes de tentar de novo."]="La red Docker '{1}' no existe.
Ejecuta 'docker network ls', identifica la red de tu Traefik y pon
TRAEFIK_NETWORK=<nombre> en el .env antes de volver a intentarlo."
  ["A rede '{1}' tem driver '{2}', e o app precisa
de uma bridge para o Traefik alcançar o contêiner. Se o seu Traefik roda em modo
host (é o caso quando 'docker ps' não mostra porta publicada nele), APAGUE a linha
TRAEFIK_NETWORK do .env: o kit cria e usa a rede '{3}'.
Senão, rode 'docker network ls' e ponha a bridge certa em TRAEFIK_NETWORK no .env.
Se for uma overlay do Swarm, ela precisa ter sido criada com --attachable —
sem isso um contêiner de compose comum não consegue entrar nela."]="La red '{1}' tiene el driver '{2}', y la app necesita
una bridge para que Traefik alcance el contenedor. Si tu Traefik corre en modo
host (es el caso cuando 'docker ps' no muestra un puerto publicado en él), BORRA
la línea TRAEFIK_NETWORK del .env: el kit crea y usa la red '{3}'.
Si no, ejecuta 'docker network ls' y pon la bridge correcta en TRAEFIK_NETWORK en el .env.
Si es una overlay de Swarm, tiene que haberse creado con --attachable —
sin eso un contenedor de compose común no puede entrar en ella."
  ["REVERSE_PROXY=cloudflared não é suportado no modo single-server, porque o Supabase self-hosted depende do Caddy para publicar as APIs (Auth, REST, Storage...). Use o proxy padrão (Caddy) ou o Cloudflare Tunnel apenas com o Supabase na nuvem."]="REVERSE_PROXY=cloudflared no es compatible con el modo single-server, porque el Supabase self-hosted depende de Caddy para publicar las APIs (Auth, REST, Storage...). Usa el proxy por defecto (Caddy), o el Cloudflare Tunnel solo con el Supabase en la nube."
  ["REVERSE_PROXY=cloudflared exige CLOUDFLARE_TUNNEL_TOKEN no .env.
Crie o túnel em Zero Trust > Networks > Tunnels, copie o token para essa linha
e rode de novo. Em Public Hostnames, aponte o seu domínio para http://app:3000."]="REVERSE_PROXY=cloudflared exige CLOUDFLARE_TUNNEL_TOKEN en el .env.
Crea el túnel en Zero Trust > Networks > Tunnels, copia el token a esa línea
y vuelve a ejecutar. En Public Hostnames, apunta tu dominio a http://app:3000."
  ["✓ Cloudflare Tunnel: o Caddy fica desligado e o cloudflared publica por app:3000"]="✓ Cloudflare Tunnel: Caddy queda apagado y cloudflared publica por app:3000"
  ["  (lembre de bloquear /api/v1/webhooks/waha no WAF da Cloudflare — ver docker-compose.cloudflared.yml)"]="  (recuerda bloquear /api/v1/webhooks/waha en el WAF de Cloudflare — ver docker-compose.cloudflared.yml)"
  ["Pausando o sistema para mexer no banco com segurança."]="Pausando el sistema para modificar la base de datos con seguridad."
  ["⛔ PEÇAS DO BANCO NÃO VOLTARAM depois da atualização:"]="⛔ PARTES DE LA BASE DE DATOS NO VOLVIERON después de la actualización:"
  ["   Enquanto elas estiverem paradas, o CRM não consegue ler nem gravar."]="   Mientras estén detenidas, el CRM no puede leer ni escribir."
  ["   Para subir à mão:  docker start {1}"]="   Para levantarlas a mano:  docker start {1}"
  ["⚠ Não consegui reiniciar o auth do Supabase com o limite de tentativas de login."]="⚠ No pude reiniciar el auth de Supabase con el límite de intentos de inicio de sesión."
  ["   O CRM segue PARADO de propósito. Resolva as regras antes de subir."]="   El CRM sigue DETENIDO a propósito. Resuelve las reglas antes de levantarlo."
  ["Modo single-server sem {1}/.env — rode install-single-server.sh."]="Modo single-server sin {1}/.env — ejecuta install-single-server.sh."
  ["Atualizando o Supabase desta VPS ({1} → {2})"]="Actualizando el Supabase de esta VPS ({1} → {2})"
  ["⚠ O Supabase não foi atualizado; segue na versão {1}. A próxima atualização tenta de novo."]="⚠ Supabase no se actualizó; sigue en la versión {1}. La próxima actualización lo vuelve a intentar."
  ["✖ A atualização não terminou: as imagens desta versão chegaram, mas um serviço não subiu."]="✖ La actualización no terminó: las imágenes de esta versión llegaron, pero un servicio no arrancó."
  ["  Não é problema de imagem nem de arquitetura — construir aqui não resolveria."]="  No es un problema de imagen ni de arquitectura — construir aquí no lo resolvería."
  ["  A porta {1} já está ocupada por outro programa deste servidor:"]="  El puerto {1} ya está ocupado por otro programa de este servidor:"
  ["  Libere a porta {1} (ou mude o outro programa para outra porta) e rode a atualização de novo."]="  Libera el puerto {1} (o cambia el otro programa a otro puerto) y ejecuta la actualización de nuevo."
  ["  O motivo está logo acima, na saída do Docker."]="  El motivo está justo arriba, en la salida de Docker."
  ["  A versão anterior volta sozinha no fim desta saída."]="  La versión anterior vuelve sola al final de esta salida."
  ["⚠ As imagens prontas desta versão não servem para esta VPS."]="⚠ Las imágenes listas de esta versión no sirven para esta VPS."
  ["  O motivo mais comum é a arquitetura dela ser diferente da das imagens"]="  El motivo más común es que su arquitectura sea distinta de la de las imágenes"
  ["  publicadas: o registro responde que não tem manifest para a arquitetura"]="  publicadas: el registro responde que no tiene manifest para la arquitectura"
  ["  daqui. Não é problema da sua VPS nem do seu acesso."]="  de aquí. No es un problema de tu VPS ni de tu acceso."
  ["  Vou construir as três imagens aqui, do código desta versão."]="  Voy a construir las tres imágenes aquí, a partir del código de esta versión."
  ["  Leva de 15 a 25 minutos e a tela fica sem novidade nesse tempo —"]="  Toma de 15 a 25 minutos y la pantalla no muestra novedades en ese tiempo —"
  ["  não é travamento, pode deixar rodando."]="  no significa que se colgó, puedes dejarlo corriendo."
  ["✖ A construção das imagens aqui falhou (o erro está logo acima)."]="✖ La construcción de las imágenes aquí falló (el error está justo arriba)."
  ["✖ As imagens foram construídas, mas os serviços não subiram."]="✖ Las imágenes se construyeron, pero los servicios no arrancaron."
  ["Não achei {1}. Rode a partir da pasta do projeto."]="No encontré {1}. Ejecuta esto desde la carpeta del proyecto."
  ["Falta o .env (rode install.sh primeiro)."]="Falta el .env (ejecuta install.sh primero)."
  ["• parte do banco não aplicou (disputa com o app no ar ou conexão instável) — aplicando de novo, é seguro (passada {1} de {2}). O que não aplicou:"]="• parte de la base de datos no se aplicó (disputa con la app activa o conexión inestable) — aplicando de nuevo, es seguro (pasada {1} de {2}). Lo que no se aplicó:"
  ["Usuário não encontrado."]="Usuario no encontrado."
  ["⚠ 'crontab' não encontrado — instale o pacote 'cron' e rode de novo pra ativar as automações."]="⚠ No se encontró 'crontab' — instala el paquete 'cron' y vuelve a ejecutar esto para activar las automatizaciones."
  ["⚠ falta INTERNAL_SECRET/INTERNAL_CRON_SECRET — não ativei o cron das automações."]="⚠ Falta INTERNAL_SECRET/INTERNAL_CRON_SECRET — no activé el cron de las automatizaciones."
  ["⚠ falta NEXT_PUBLIC_APP_URL — não ativei o cron das automações."]="⚠ Falta NEXT_PUBLIC_APP_URL — no activé el cron de las automatizaciones."
  ["⚠ não consegui gravar {1} — não ativei o cron das automações."]="⚠ No pude guardar {1} — no activé el cron de las automatizaciones."
  ["✓ automações ativas (vigia do event-log-drain; quem drena é o contêiner scheduler)"]="✓ Automatizaciones activas (vigía del event-log-drain; quien drena es el contenedor scheduler)"
  ["Higienizando eventos pendentes antigos (1ª ativação do cron)"]="Depurando eventos pendientes antiguos (1.ª activación del cron)"
  ["✓ eventos pendentes com mais de 7 dias marcados como concluídos"]="✓ Eventos pendientes con más de 7 días marcados como concluidos"
  ["⚠ não consegui higienizar eventos antigos — confira manualmente a tabela event_log se necessário."]="⚠ No pude depurar eventos antiguos — revisa manualmente la tabla event_log si hace falta."
  ["⚠ não consegui gerar a senha nova das rotinas — tento de novo na próxima atualização."]="⚠ No pude generar la contraseña nueva de las rutinas — lo intento de nuevo en la próxima actualización."
  ["Trocando a senha interna das rotinas (a antiga ficou no log do sistema)"]="Cambiando la contraseña interna de las rutinas (la anterior quedó en el log del sistema)"
  ["⚠ não consegui reiniciar o app com a senha nova — mantive a antiga e tento de novo na próxima atualização."]="⚠ No pude reiniciar la app con la contraseña nueva — mantuve la anterior y lo intento de nuevo en la próxima actualización."
  ["⚠ o app ainda não respondeu depois da troca — a senha nova já está no .env e segue valendo."]="⚠ La app todavía no respondió después del cambio — la contraseña nueva ya está en el .env y sigue vigente."
  ["✓ senha interna das rotinas trocada — a que ficou gravada no log do sistema não abre mais nada"]="✓ Contraseña interna de las rutinas cambiada — la que quedó grabada en el log del sistema ya no abre nada"
  ["  Recomendado (não obrigatório): apagar os logs antigos, onde a senha velha aparece."]="  Recomendado (no obligatorio): borrar los logs antiguos, donde aparece la contraseña anterior."
  ["  Numa VPS Ubuntu/Debian, como root:"]="  En una VPS Ubuntu/Debian, como root:"
  ["⚠ 'crontab' não encontrado — o botão de atualizar pela tela não vai funcionar."]="⚠ No se encontró 'crontab' — el botón de actualizar desde la pantalla no va a funcionar."
  ["⚠ falta INTERNAL_SECRET — não ativei o agente de atualização."]="⚠ Falta INTERNAL_SECRET — no activé el agente de actualización."
  ["⚠ falta NEXT_PUBLIC_APP_URL — não ativei o agente de atualização."]="⚠ Falta NEXT_PUBLIC_APP_URL — no activé el agente de actualización."
  ["✓ atualização pela tela ativa (agente a cada 5 minutos)"]="✓ Actualización desde la pantalla activa (agente cada 5 minutos)"
  ["✓ chave de cifra dos segredos gerada e gravada no .env"]="✓ Clave de cifrado de los secretos generada y guardada en el .env"
  ["✓ chave de cifra ativa no banco (segredos de webhook são guardados cifrados)"]="✓ Clave de cifrado activa en la base de datos (los secretos de webhook se guardan cifrados)"
  ["⚠ não consegui semear a chave de cifra no banco — segredos de webhook não poderão ser salvos até rodar update.sh de novo."]="⚠ No pude sembrar la clave de cifrado en la base de datos — los secretos de webhook no podrán guardarse hasta volver a ejecutar update.sh."
  ["✓ chave de cifra do CPF gerada e gravada no .env"]="✓ Clave de cifrado del CPF generada y guardada en el .env"
  ["✓ chave de cifra do CPF ativa no banco (contato com CPF é salvo cifrado)"]="✓ Clave de cifrado del CPF activa en la base de datos (el contacto con CPF se guarda cifrado)"
  ["⚠ não consegui semear a chave de cifra do CPF no banco — o contato será salvo sem CPF até rodar update.sh de novo."]="⚠ No pude sembrar la clave de cifrado del CPF en la base de datos — el contacto se guardará sin CPF hasta volver a ejecutar update.sh."

  # ── install.sh: banner() e show_recovery() ──────────────────────────────
  ["  Agentes de IA que atendem no WhatsApp, dentro do seu CRM."]="  Agentes de IA que atienden por WhatsApp, dentro de tu CRM."
  ["  Open-source · roda no seu servidor · os dados são seus."]="  Open-source · corre en tu servidor · los datos son tuyos."
  ["A instalação parou. Nada ficou pela metade sem conserto."]="La instalación se detuvo. Nada quedó a medias sin solución."
  ["Como voltar atrás e recomeçar do zero:"]="Cómo volver atrás y empezar de cero:"
  ["apaga a configuração digitada"]="borra la configuración ingresada"
  ["derruba o que subiu"]="derriba lo que se levantó"
  ["começa de novo"]="empieza de nuevo"
  ["apaga o marcador desta instalação"]="borra el marcador de esta instalación"
  ["⚠ Não consegui gravar o marcador desta instalação (arquivo .deskcomm-instalado). O CRM está no ar; numa arquitetura sem imagens publicadas, a atualização pode pedir uma VPS suportada até o marcador existir."]="⚠ No pude escribir el marcador de esta instalación (archivo .deskcomm-instalado). El CRM está en línea; en una arquitectura sin imágenes publicadas, la actualización puede pedir una VPS compatible hasta que exista el marcador."
  ["Se o schema chegou a ser aplicado e você quer o banco limpo de novo,"]="Si el esquema llegó a aplicarse y quieres la base de datos limpia de nuevo,"
  ["abra o Supabase > SQL Editor e rode (ATENÇÃO: apaga todos os dados):"]="abre Supabase > SQL Editor y ejecuta (ATENCIÓN: borra todos los datos):"

  # ── install.sh: validadores (v_domain, v_email, v_hex, v_locale, v_supabase_url, v_sb_key, v_db_url, v_anthropic, v_openrouter) ──
  ["Digite só o domínio, sem https:// — ex.: crm.suaempresa.com.br"]="Escribe solo el dominio, sin https:// — ej.: crm.tuempresa.com.mx"
  ["Digite só o domínio, sem barra nem caminho — ex.: crm.suaempresa.com.br"]="Escribe solo el dominio, sin barra ni ruta — ej.: crm.tuempresa.com.mx"
  ["Isso não parece um domínio (falta o ponto) — ex.: crm.suaempresa.com.br"]="Esto no parece un dominio (falta el punto) — ej.: crm.tuempresa.com.mx"
  ["E-mail inválido — precisa ter @ e um domínio, ex.: voce@suaempresa.com.br"]="Correo inválido — necesita @ y un dominio, ej.: tu@tuempresa.com.mx"
  ["Use um código de cor como #7a5cd6 — cerquilha e 6 dígitos —, ou Enter para a cor do sistema"]="Usa un código de color como #7a5cd6 — numeral y 6 dígitos —, o Enter para el color del sistema"
  ["Escolha 1 (Português), 2 (Español), 3 (English) ou 4 (Français) — ou Enter para Português"]="Elige 1 (Português), 2 (Español), 3 (English) o 4 (Français) — o Enter para Português"
  ["Cole a URL completa, começando com https:// — ex.: https://abcdefgh.supabase.co"]="Pega la URL completa, empezando con https:// — ej.: https://abcdefgh.supabase.co"
  ["A URL precisa começar com https://. Na nuvem ela fica em Settings > API > Project URL (termina em .supabase.co); num Supabase próprio, é o endereço do seu servidor."]="La URL debe empezar con https://. En la nube está en Settings > API > Project URL (termina en .supabase.co); en un Supabase propio, es la dirección de tu servidor."
  ["O modo single-server exige SUPABASE_INTERNAL_URL com http:// ou https:// para validar o Supabase local."]="El modo single-server requiere SUPABASE_INTERNAL_URL con http:// o https:// para validar el Supabase local."
  ["Não consegui alcançar {1} — confira se o projeto existe, está ativo (projeto pausado não responde) e se o VPS tem internet."]="No pude conectar con {1} — revisa que el proyecto exista, esté activo (un proyecto pausado no responde) y que la VPS tenga internet."
  ["{1} respondeu (HTTP {2}), mas não é o Supabase: o serviço de login dele não atendeu em /auth/v1/verify. Confira o endereço (e a porta, se houver outro painel no servidor)."]="{1} respondió (HTTP {2}), pero no es Supabase: su servicio de login no atendió en /auth/v1/verify. Revisa la dirección (y el puerto, si hay otro panel en el servidor)."
  ["Essa é a chave '{1}', e aqui eu preciso da '{2}'. Em Settings > API elas ficam uma embaixo da outra — confira qual copiou."]="Esa es la clave '{1}', y aquí necesito la '{2}'. En Settings > API están una debajo de la otra — revisa cuál copiaste."
  ["Essa chave é de OUTRO projeto Supabase ({1}), e a URL que você deu é do projeto {2}. Copie as duas do mesmo projeto."]="Esa clave es de OTRO proyecto de Supabase ({1}), y la URL que diste es del proyecto {2}. Copia las dos del mismo proyecto."
  ["Isso não parece uma chave do Supabase (elas começam com 'eyJ' ou 'sb_'). Pegue em Settings > API."]="Esto no parece una clave de Supabase (empiezan con 'eyJ' o 'sb_'). Consíguela en Settings > API."
  ["  ⚠ não consegui checar a chave online (sem resposta do Supabase); sigo com ela."]="  ⚠ no pude comprobar la clave en línea (Supabase no respondió); sigo con ella."
  ["O Supabase recusou essa chave (resposta {1}). Confira se copiou a '{2}' inteira, sem espaço no fim."]="Supabase rechazó esa clave (respuesta {1}). Revisa que hayas copiado la '{2}' completa, sin espacio al final."
  ["Resposta inesperada do Supabase ao testar a chave ({1}). Confira a chave e o projeto."]="Respuesta inesperada de Supabase al probar la clave ({1}). Revisa la clave y el proyecto."
  ["A connection string começa com postgresql:// — copie em Settings > Database > Connection string, modo URI."]="La connection string empieza con postgresql:// — cópiala en Settings > Database > Connection string, modo URI."
  ["Você colou a string com o [YOUR-PASSWORD] no meio — troque isso pela senha do banco (a que você definiu ao criar o projeto)."]="Pegaste la cadena con [YOUR-PASSWORD] en el medio — cambia eso por la contraseña de la base de datos (la que definiste al crear el proyecto)."
  ["Essa é a 'Direct connection' do Supabase — ela só existe em IPv6 e o VPS é IPv4, então nunca conecta."]="Esa es la 'Direct connection' de Supabase — solo existe en IPv6 y la VPS es IPv4, así que nunca conecta."
  ["Volte em Settings > Database e copie a do Session pooler (o host termina em .pooler.supabase.com)."]="Vuelve a Settings > Database y copia la del Session pooler (el host termina en .pooler.supabase.com)."
  ["Essa connection string é do projeto '{1}', mas a URL que você deu é do projeto '{2}'. Precisam ser o mesmo projeto."]="Esa connection string es del proyecto '{1}', pero la URL que diste es del proyecto '{2}'. Tienen que ser el mismo proyecto."
  ["Não consegui conectar no banco. O Postgres respondeu:"]="No pude conectar con la base de datos. Postgres respondió:"
  ["O Postgres recusou o certificado TLS: a cadeia dele não está na trust store desta máquina (SELF_SIGNED_CERT_IN_CHAIN)."]="Postgres rechazó el certificado TLS: su cadena no está en el trust store de esta máquina (SELF_SIGNED_CERT_IN_CHAIN)."
  ["SUPABASE_SSL_ROOT_CERT já está declarada — confira se o arquivo é o prod-ca-2021.crt oficial do Supabase e se o hostname da connection string bate com o certificado."]="SUPABASE_SSL_ROOT_CERT ya está declarada — comprueba que el archivo es el prod-ca-2021.crt oficial de Supabase y que el hostname de la connection string coincide con el certificado."
  ["Declare SUPABASE_SSL_ROOT_CERT no .env, apontando para a CA oficial do Supabase:"]="Declara SUPABASE_SSL_ROOT_CERT en el .env, apuntando a la CA oficial de Supabase:"
  ["Quase sempre é a senha com caractere especial: na URL ela precisa ser codificada."]="Casi siempre es la contraseña con un carácter especial: en la URL debe estar codificada."
  ["Troque  @ por %40   :  por %3A   /  por %2F   ?  por %3F   #  por %23"]="Cambia  @ por %40   :  por %3A   /  por %2F   ?  por %3F   #  por %23"
  ["Senha do banco errada. É a senha do PROJETO (definida ao criá-lo), não a da sua conta Supabase."]="Contraseña de la base de datos incorrecta. Es la contraseña del PROYECTO (definida al crearlo), no la de tu cuenta de Supabase."
  ["Dá pra redefinir em Settings > Database > Reset database password."]="Puedes restablecerla en Settings > Database > Reset database password."
  ["Isso é o problema de IPv6: use a connection string do Session pooler, não a Direct connection."]="Este es el problema de IPv6: usa la connection string del Session pooler, no la Direct connection."
  ["A chave da Anthropic começa com 'sk-ant-'. Pegue em console.anthropic.com > API Keys."]="La clave de Anthropic empieza con 'sk-ant-'. Consíguela en console.anthropic.com > API Keys."
  ["  ⚠ não consegui checar a chave online; sigo com ela."]="  ⚠ no pude comprobar la clave en línea; sigo con ella."
  ["A Anthropic recusou essa chave (401). Confira se está ativa e se copiou inteira."]="Anthropic rechazó esa clave (401). Revisa que esté activa y que la hayas copiado completa."
  ["  ⚠ a Anthropic respondeu {1} ao testar a chave; sigo com ela."]="  ⚠ Anthropic respondió {1} al probar la clave; sigo con ella."
  ["A chave da OpenRouter começa com 'sk-or-'. Pegue em openrouter.ai/keys."]="La clave de OpenRouter empieza con 'sk-or-'. Consíguela en openrouter.ai/keys."
  ["A OpenRouter recusou essa chave (401). Confira se está ativa e se copiou inteira."]="OpenRouter rechazó esa clave (401). Revisa que esté activa y que la hayas copiado completa."
  ["  ⚠ a OpenRouter respondeu {1} ao testar a chave; sigo com ela."]="  ⚠ OpenRouter respondió {1} al probar la clave; sigo con ella."
  ["A chave da OpenAI começa com 'sk-'. Pegue em platform.openai.com > API keys (ou deixe em branco)."]="La clave de OpenAI empieza con 'sk-'. Consíguela en platform.openai.com > API keys (o déjala en blanco)."
  ["A OpenAI recusou essa chave (401). Confira se está ativa e se copiou inteira."]="OpenAI rechazó esa clave (401). Revisa que esté activa y que la hayas copiado completa."
  ["  ⚠ a OpenAI respondeu {1} ao testar a chave; sigo com ela."]="  ⚠ OpenAI respondió {1} al probar la clave; sigo con ella."
  ["Senha muito curta ({1} caracteres). Use pelo menos 8 — é a senha de admin do seu CRM."]="Contraseña muy corta ({1} caracteres). Usa al menos 8 — es la contraseña de admin de tu CRM."

  # ── install.sh: ask_one() — o motor genérico de todas as perguntas ──────
  ["Falta {1} (modo --yes exige .env preenchido)."]="Falta {1} (el modo --yes requiere el .env completo)."
  ["A entrada terminou antes de eu receber {1}. Rode o instalador num terminal interativo."]="La entrada terminó antes de recibir {1}. Ejecuta el instalador en una terminal interactiva."
  ["  Esse campo é obrigatório. (digite 'voltar' para refazer a pergunta anterior)"]="  Este campo es obligatorio. (escribe 'voltar' para rehacer la pregunta anterior)"
  ["  Esse valor parece ter sido colado 2x seguidas (o campo é secreto e não mostra o que você cola). Cole uma vez só."]="  Este valor parece haberse pegado 2 veces seguidas (el campo es secreto y no muestra lo que pegas). Pégalo una sola vez."
  ["  (digite 'voltar' para refazer a pergunta anterior)"]="  (escribe 'voltar' para rehacer la pregunta anterior)"
  ["  ✓ recebido ({1} caracteres)"]="  ✓ recibido ({1} caracteres)"

  # ── install.sh: Fase 1 (Preflight) ───────────────────────────────────────
  ["⚠ Docker não está instalado — é o motor que roda o CRM."]="⚠ Docker no está instalado — es el motor que hace correr al CRM."
  ["  Posso instalar agora? (S/n) "]="  ¿Puedo instalarlo ahora? (S/n) "
  ["  Instalando (get.docker.com — o instalador oficial). Leva 1-2 minutos…"]="  Instalando (get.docker.com — el instalador oficial). Toma 1-2 minutos…"
  ["  Últimas linhas do instalador do Docker:"]="  Últimas líneas del instalador de Docker:"
  ["Não consegui instalar o Docker (log em {1}). Rode 'curl -fsSL https://get.docker.com | sh' e tente de novo."]="No pude instalar Docker (log en {1}). Ejecuta 'curl -fsSL https://get.docker.com | sh' y vuelve a intentarlo."
  ["Docker instalou mas não ficou no PATH. Reabra o terminal e rode de novo."]="Docker se instaló pero no quedó en el PATH. Vuelve a abrir la terminal y ejecuta esto de nuevo."
  ["✓ Docker instalado"]="✓ Docker instalado"
  ["Sem Docker não dá para seguir. Instale com: curl -fsSL https://get.docker.com | sh"]="Sin Docker no se puede continuar. Instálalo con: curl -fsSL https://get.docker.com | sh"
  ["'{1}' não encontrado. Instale antes de continuar."]="No se encontró '{1}'. Instálalo antes de continuar."
  ["'docker compose' (v2) não encontrado."]="No se encontró 'docker compose' (v2)."
  ["O daemon do Docker não está rodando (ou seu usuário não tem permissão)."]="El daemon de Docker no está corriendo (o tu usuario no tiene permiso)."
  ["✓ docker, git, openssl, curl ok"]="✓ docker, git, openssl, curl ok"
  ["⚠ Este servidor tem ~{1}MB de RAM. O CRM sobe, mas fica no limite:"]="⚠ Este servidor tiene ~{1}MB de RAM. El CRM arranca, pero queda al límite:"
  ["  são 7 contêineres e o WhatsApp usa ~150MB por número conectado."]="  son 7 contenedores, y WhatsApp usa ~150MB por número conectado."
  ["  Adicione swap antes de operar — ver docs/runbooks/waha-hostgator.md."]="  Agrega swap antes de operar — consulta docs/runbooks/waha-hostgator.md."
  ["✓ rodando dentro do repositório"]="✓ corriendo dentro del repositorio"
  ["✓ repositório em ./{1}"]="✓ repositorio en ./{1}"
  ["Clonando {1} ..."]="Clonando {1} ..."
  ["Instalação interrompida para não derrubar o CRM que já está no ar nesta VPS."]="Instalación interrumpida para no derribar el CRM que ya está activo en esta VPS."
  ["✓ .env existente carregado"]="✓ .env existente cargado"
  ["✓ retomando: {1} resposta(s) guardadas da tentativa anterior"]="✓ retomando: {1} respuesta(s) guardadas del intento anterior"
  ["  (para responder tudo de novo do zero: rm {1})"]="  (para responder todo de nuevo desde cero: rm {1})"
  ["  (o token do Supabase é de conta e nunca entra no rascunho: ele é perguntado de novo. Enter pula)"]="  (el token de Supabase es de cuenta y nunca entra en el borrador: se vuelve a preguntar. Enter lo salta)"
  ["  (as portas 80/443 já estão com esta instalação — seguindo)"]="  (los puertos 80/443 ya están con esta instalación — continuando)"

  # ── install.sh: detección de proxy (Traefik en modo host, puertos ocupados) ──
  ["imagem"]="imagen"
  ["⚠ As portas {1} estão ocupadas, mas NENHUM contêiner as publica."]="⚠ Los puertos {1} están ocupados, pero NINGÚN contenedor los publica."
  ["  O único Traefik em modo host aqui é '{1}'{2}."]="  El único Traefik en modo host aquí es '{1}'{2}."
  ["  O único Traefik em modo host aqui é '{1}'{2},"]="  El único Traefik en modo host aquí es '{1}'{2},"
  ["  Em modo host o Docker não mostra as portas, então não consigo PROVAR que é ele"]="  En modo host, Docker no muestra los puertos, así que no puedo PROBAR que sea él"
  ["  quem atende o seu domínio — poderia ser um nginx/apache instalado no servidor."]="  quien atiende tu dominio — podría ser un nginx/apache instalado en el servidor."
  ["  Se for ele, o CRM sai publicado por ele e tudo funciona."]="  Si es él, el CRM queda publicado por él y todo funciona."
  ["  Se não for, o site vai subir e não responder — sem erro nenhum na tela."]="  Si no lo es, el sitio va a arrancar y no responderá — sin ningún error en pantalla."
  ["  É o '{1}' que atende o seu site? (s/N) "]="  ¿Es '{1}' quien atiende tu sitio? (s/N) "
  ["Ok, não vou arriscar. Descubra quem está com as portas 80/443 (ex.: 'ss -ltnp | grep :80')
e, se for mesmo um Traefik, ponha REVERSE_PROXY=traefik no .env e rode de novo."]="Ok, no voy a arriesgarme. Descubre quién tiene los puertos 80/443 (ej.: 'ss -ltnp | grep :80')
y, si de verdad es un Traefik, pon REVERSE_PROXY=traefik en el .env y vuelve a ejecutar esto."
  ["✖ As portas {1} estão ocupadas, mas NENHUM contêiner as publica."]="✖ Los puertos {1} están ocupados, pero NINGÚN contenedor los publica."
  ["  e em modo host o Docker não mostra porta — não dá para provar que é ele quem atende."]="  y en modo host Docker no muestra puertos — no se puede probar que sea él quien atiende."
  ["  Publicar o CRM atrás do proxy errado instala 'com sucesso' um site que não responde,"]="  Publicar el CRM detrás del proxy equivocado instala 'con éxito' un sitio que no responde,"
  ["  então em modo --yes eu paro aqui em vez de chutar."]="  así que en modo --yes me detengo aquí en vez de adivinar."
  ["  É esse Traefik mesmo? Ponha no .env e rode de novo:"]="  ¿Es realmente ese Traefik? Ponlo en el .env y vuelve a ejecutar esto:"
  ["  Não é? Confira quem está com as portas: ss -ltnp | grep -E ':80|:443'"]="  ¿No lo es? Revisa quién tiene los puertos: ss -ltnp | grep -E ':80|:443'"
  ["Não consigo identificar com certeza o dono das portas {1} em modo --yes."]="No puedo identificar con certeza quién tiene los puertos {1} en modo --yes."
  ["⚠ Detectei um Traefik já rodando neste VPS (contêiner '{1}', ocupando 80/443)."]="⚠ Detecté un Traefik ya corriendo en esta VPS (contenedor '{1}', ocupando 80/443)."
  ["  Vou publicar o CRM através dele em vez de subir um proxy próprio —"]="  Voy a publicar el CRM a través de él en vez de levantar un proxy propio —"
  ["  desligar o Traefik quebraria o que a sua hospedagem instalou."]="  apagar el Traefik rompería lo que tu hosting instaló."
  ["✖ Já existe um DeskcommCRM NO AR nesta VPS, instalado em {1}."]="✖ Ya existe un DeskcommCRM ACTIVO en esta VPS, instalado en {1}."
  ["  Esta pasta ({1}) é outra cópia do repo. As duas se chamam"]="  Esta carpeta ({1}) es otra copia del repo. Las dos se llaman"
  ["  DeskcommCRM, então o Docker dá às duas o MESMO nome de projeto"]="  DeskcommCRM, así que Docker les da a ambas el MISMO nombre de proyecto"
  ["  ('{1}') — e instalar aqui recriaria os contêineres daquela."]="  ('{1}') — e instalar aquí recrearía los contenedores de aquella."
  ["  Na prática: o CRM que está no ar passaria a rodar com o .env DESTA pasta"]="  En la práctica: el CRM que está activo pasaría a correr con el .env de ESTA carpeta"
  ["  (outro banco, outras chaves), e as conexões de WhatsApp cairiam."]="  (otra base de datos, otras claves), y las conexiones de WhatsApp se caerían."
  ["  Quer atualizar o que já existe? Use aquela pasta:"]="  ¿Quieres actualizar lo que ya existe? Usa aquella carpeta:"
  ["  Quer mesmo uma SEGUNDA instalação nesta VPS? Ela precisa de nome de"]="  ¿De verdad quieres una SEGUNDA instalación en esta VPS? Necesita nombre de"
  ["  projeto e domínio próprios — ponha no .env desta pasta, antes de rodar:"]="  proyecto y dominio propios — ponlos en el .env de esta carpeta, antes de ejecutar:"
  ["Instalação interrompida para não derrubar o DeskcommCRM que está no ar em {1}."]="Instalación interrumpida para no derribar el DeskcommCRM que está activo en {1}."
  ["✖ As portas {1} já estão ocupadas {2}."]="✖ Los puertos {1} ya están ocupados {2}."
  ["✖ A porta {1} já está ocupada {2}."]="✖ El puerto {1} ya está ocupado {2}."
  ["  O CRM precisa dessas duas portas para publicar o site com HTTPS. Subir um"]="  El CRM necesita esos dos puertos para publicar el sitio con HTTPS. Levantar un"
  ["  segundo proxy nelas não funciona: o Docker recusa e a instalação para."]="  segundo proxy en ellos no funciona: Docker lo rechaza y la instalación se detiene."
  ["  Como resolver, na ordem do mais provável:"]="  Cómo resolverlo, en orden de lo más probable:"
  ["  1. Já é outro DeskcommCRM neste servidor? Então use aquele — entre na"]="  1. ¿Ya es otro DeskcommCRM en este servidor? Entonces usa aquel — entra en"
  ["     pasta dele e rode: bash hostgator-setup-kit/update.sh"]="     su carpeta y ejecuta: bash hostgator-setup-kit/update.sh"
  ["  2. Não usa mais o que está ocupando? Desligue e rode este instalador de novo:"]="  2. ¿Ya no usas lo que lo está ocupando? Apágalo y vuelve a ejecutar este instalador:"
  ["       docker stop {1}"]="       docker stop {1}"
  ["  3. Quer manter os dois no ar? Aí o CRM tem de sair por um proxy só, e isso"]="  3. ¿Quieres mantener los dos activos? Entonces el CRM tiene que salir por un solo proxy, y eso"
  ["     é configuração manual — o kit automatiza esse caminho apenas para"]="     es configuración manual — el kit automatiza ese camino solo para"
  ["     Traefik (ponha REVERSE_PROXY=traefik no .env)."]="     Traefik (pon REVERSE_PROXY=traefik en el .env)."
  ["Libere as portas {1} (ou use a instalação que já existe) e rode de novo."]="Libera los puertos {1} (o usa la instalación que ya existe) y vuelve a ejecutar esto."
  ["Libere a porta {1} (ou use a instalação que já existe) e rode de novo."]="Libera el puerto {1} (o usa la instalación que ya existe) y vuelve a ejecutar esto."

  # ── install.sh: Supabase automático + selección de proveedor de IA ─────────
  ["Criando o projeto Supabase automaticamente"]="Creando el proyecto de Supabase automáticamente"
  ["Não consegui criar o projeto Supabase. Crie no painel e rode de novo sem SUPABASE_ACCESS_TOKEN."]="No pude crear el proyecto de Supabase. Créalo en el panel y vuelve a ejecutar esto sin SUPABASE_ACCESS_TOKEN."
  ["O provisionamento não devolveu as 4 credenciais. Crie o projeto no painel e rode de novo sem SUPABASE_ACCESS_TOKEN."]="El aprovisionamiento no devolvió las 4 credenciales. Crea el proyecto en el panel y vuelve a ejecutar esto sin SUPABASE_ACCESS_TOKEN."
  ["✓ Supabase pronto — as 4 credenciais entraram sozinhas"]="✓ Supabase listo — las 4 credenciales se completaron solas"
  ["Qual inteligência artificial vai atender seus clientes?"]="¿Qué inteligencia artificial va a atender a tus clientes?"
  ["[1] OpenRouter  — uma chave, centenas de modelos de vários fabricantes."]="[1] OpenRouter  — una clave, cientos de modelos de varios fabricantes."
  ["O caminho mais simples para experimentar. (openrouter.ai/keys)"]="El camino más simple para experimentar. (openrouter.ai/keys)"
  ["[2] Anthropic   — o Claude. É o que melhor segue instruções longas e usa"]="[2] Anthropic   — Claude. Es el que mejor sigue instrucciones largas y usa"
  ["as ferramentas do CRM. (console.anthropic.com)"]="las herramientas del CRM. (console.anthropic.com)"
  ["[3] OpenAI      — o GPT. (platform.openai.com/api-keys)"]="[3] OpenAI      — GPT. (platform.openai.com/api-keys)"
  ["Dá para trocar depois, e por parte do sistema, em Agente de IA → Provedores."]="Puedes cambiarlo después, y elegir uno distinto para cada parte del sistema, en Agente de IA → Proveedores."
  ["Escolha (Enter = {1}): "]="Elige (Enter = {1}): "
  ["Digite 1, 2 ou 3."]="Escribe 1, 2 o 3."
  ["pelo contêiner '{1}'{2}"]="por el contenedor '{1}'{2}"
  ["por um programa do próprio servidor"]="por un programa del propio servidor"

  # ── install.sh: versión objetivo (canal stable/latest) ──────────────────
  ["⚠ A versão {1} ainda não tem as três imagens publicadas."]="⚠ La versión {1} todavía no tiene las tres imágenes publicadas."
  ["mais recente"]="más reciente"
  ["  Instalando pelo canal 'stable' (a última versão completa)."]="  Instalando por el canal 'stable' (la última versión completa)."
  ["⚠ As imagens do worker e do agendador ainda não estão publicadas."]="⚠ Las imágenes del worker y del agendador todavía no están publicadas."
  ["  Elas serão construídas neste servidor — leva alguns minutos a mais."]="  Se van a construir en este servidor — toma algunos minutos más."
  ["  Rode 'bash hostgator-setup-kit/update.sh' quando a próxima versão sair."]="  Ejecuta 'bash hostgator-setup-kit/update.sh' cuando salga la próxima versión."
  ["⚠ Não consegui descobrir a última versão publicada (rede?)."]="⚠ No pude averiguar la última versión publicada (¿red?)."
  ["  Instalando pelo canal 'latest'. Depois rode: bash hostgator-setup-kit/update.sh"]="  Instalando por el canal 'latest'. Después ejecuta: bash hostgator-setup-kit/update.sh"
  ["✖ Não há release numérica completa para ARM64, ou a WAHA escolhida não oferece ARM64."]="✖ No hay una release numérica completa para ARM64, o la WAHA elegida no ofrece ARM64."
  ["  Confira registry, visibilidade das quatro imagens e WAHA_IMAGE; depois repita."]="  Revisa el registry, la visibilidad de las cuatro imágenes y WAHA_IMAGE; después repite."

  # ── install.sh: FIELDS[] — los prompts de la entrevista, vía field_at() ──
  ["Domínio do CRM (ex: crm.suaempresa.com.br)"]="Dominio del CRM (ej: crm.tuempresa.com.mx)"
  ["Seu e-mail (avisos de SSL)"]="Tu correo (avisos de SSL)"
  ["Imagem Docker do app"]="Imagen Docker de la app"
  ["Supabase Project URL (Settings > API)"]="Supabase Project URL (Settings > API)"
  ["Supabase anon key (Settings > API)"]="Supabase anon key (Settings > API)"
  ["Supabase service_role key (Settings > API)"]="Supabase service_role key (Settings > API)"
  ["Supabase connection string — Session pooler, modo URI (Settings > Database)"]="Supabase connection string — Session pooler, modo URI (Settings > Database)"
  ["Token de acesso do Supabase — configura os links de e-mail (supabase.com/dashboard/account/tokens). NÃO fica salvo. Enter pula"]="Token de acceso de Supabase — configura los enlaces de correo (supabase.com/dashboard/account/tokens). NO se guarda. Enter lo salta"
  ["Chave da OpenRouter — a IA que atende (openrouter.ai/keys; Enter pula: dá para cadastrar depois pela tela, em IA › Credenciais)"]="Clave de OpenRouter — la IA que atiende (openrouter.ai/keys; Enter la salta: puedes registrarla después desde la pantalla, en IA › Credenciales)"
  ["Chave da OpenAI — a IA que atende (platform.openai.com/api-keys; Enter pula: dá para cadastrar depois pela tela, em IA › Credenciais)"]="Clave de OpenAI — la IA que atiende (platform.openai.com/api-keys; Enter la salta: puedes registrarla después desde la pantalla, en IA › Credenciales)"
  ["Chave da Anthropic — a IA que atende (console.anthropic.com; Enter pula: dá para cadastrar depois pela tela, em IA › Credenciais)"]="Clave de Anthropic — la IA que atiende (console.anthropic.com; Enter la salta: puedes registrarla después desde la pantalla, en IA › Credenciales)"
  ["Chave da OpenAI — para ouvir áudios; a base de conhecimento aceita OpenRouter (Enter pula: dá para cadastrar depois pela tela, em IA › Credenciais)"]="Clave de OpenAI — para escuchar audios; la base de conocimiento acepta OpenRouter (Enter la salta: puedes registrarla después desde la pantalla, en IA › Credenciales)"
  ["E-mail do primeiro admin (dono)"]="Correo del primer admin (dueño)"
  ["Senha do primeiro admin (mínimo 8 caracteres)"]="Contraseña del primer admin (mínimo 8 caracteres)"
  ["Nome que aparece na interface (Enter para o padrão)"]="Nombre que aparece en la interfaz (Enter para el predeterminado)"
  ["Idioma do sistema — 1) Português  2) Español  3) English  4) Français (Enter = Português)"]="Idioma del sistema — 1) Português  2) Español  3) English  4) Français (Enter = Português)"
  ["Cor da sua marca em hex, ex.: #7a5cd6 (Enter usa a cor do sistema)"]="Color de tu marca en hex, ej.: #7a5cd6 (Enter usa el color del sistema)"
  ["E-mail de suporte que SEUS clientes veem (Enter pula)"]="Correo de soporte que ven TUS clientes (Enter lo salta)"
  ["Chave da Resend — envia convite e e-mail de LGPD (resend.com/api-keys; Enter pula: dá para configurar depois, em Admin → E-mail)"]="Clave de Resend — envía invitación y correo de LGPD (resend.com/api-keys; Enter la salta: puedes configurarlo después, en Admin → E-mail)"
  ["Remetente dos e-mails, de um domínio verificado na Resend (Enter pula)"]="Remitente de los correos, de un dominio verificado en Resend (Enter lo salta)"

  # ── install.sh: entrevista y pantalla de confirmación ────────────────────
  ["Dica: em qualquer pergunta, digite 'voltar' para refazer a anterior."]="Consejo: en cualquier pregunta, escribe 'voltar' para rehacer la anterior."
  ["A chave da OpenAI é opcional, mas sem ela a IA não ouve áudio nem consulta a base de conhecimento."]="La clave de OpenAI es opcional, pero sin ella la IA no escucha audio ni consulta la base de conocimiento."
  ["  Essa já é a primeira pergunta."]="  Esa ya es la primera pregunta."
  ["Confira antes de eu escrever a configuração:"]="Revisa antes de que escriba la configuración:"
  ["(vazio)"]="(vacío)"
  ["Está tudo certo? (Enter = continuar / número = corrigir): "]="¿Está todo bien? (Enter = continuar / número = corregir): "
  ["Digite o número do item que quer corrigir, ou Enter para continuar."]="Escribe el número del ítem que quieres corregir, o Enter para continuar."
  ["Número fora da lista."]="Número fuera de la lista."
  ["✖ {1} inválido:"]="✖ {1} inválido:"
  ["Corrija o .env e rode de novo."]="Corrige el .env y vuelve a ejecutar esto."
  ["✓ segredos prontos"]="✓ secretos listos"

  # ── install.sh: red del Traefik, telemetría, escritura del .env ─────────
  ["  (o Traefik roda em modo host, então o CRM publica numa rede própria: {1})"]="  (Traefik corre en modo host, así que el CRM publica en una red propia: {1})"
  ["O seu Traefik está em mais de uma rede Docker ({1}) e não sei por qual ele alcança os sites.
Ponha TRAEFIK_NETWORK=<nome> no .env com a rede certa antes de tentar de novo."]="Tu Traefik está en más de una red Docker ({1}) y no sé por cuál llega a los sitios.
Pon TRAEFIK_NETWORK=<nombre> en el .env con la red correcta antes de volver a intentarlo."
  ["Não consegui descobrir a rede Docker do seu Traefik. Rode 'docker network ls',
identifique a rede dele e ponha TRAEFIK_NETWORK=<nome> no .env antes de tentar de novo."]="No pude averiguar la red Docker de tu Traefik. Ejecuta 'docker network ls',
identifica su red y pon TRAEFIK_NETWORK=<nombre> en el .env antes de volver a intentarlo."
  ["  (entrypoints do seu Traefik: {1} para HTTP, {2} para HTTPS)"]="  (entrypoints de tu Traefik: {1} para HTTP, {2} para HTTPS)"
  ["Telemetria de erros (opcional)"]="Telemetría de errores (opcional)"
  ["Podemos receber os relatórios de ERRO desta instalação (stack trace) para"]="Podemos recibir los reportes de ERROR de esta instalación (stack trace) para"
  ["corrigir bugs que afetam todo mundo. CPF, telefone e e-mail são substituídos,"]="corregir errores que afectan a todos. El CPF, teléfono y correo se sustituyen,"
  ["cabeçalhos sensíveis removidos e tokens de webhook/convite redigidos da URL."]="se eliminan los encabezados sensibles y se ocultan los tokens de webhooks e invitaciones en las URL."
  ["Não há rastreamento de desempenho nem gravação contínua da sessão."]="No hay rastreo de rendimiento ni grabación continua de la sesión."
  ["O relatório pode incluir uma gravação dos instantes antes do erro,"]="El informe puede incluir una grabación de los instantes antes del error,"
  ["com texto e mídia mascarados."]="con el texto y el contenido multimedia ocultos."
  ["Você pode mudar depois no .env, a qualquer momento."]="Puedes cambiarlo después en el .env, en cualquier momento."
  ["  Enviar relatórios de erro anonimizados? (s/N) "]="  ¿Enviar reportes de error anonimizados? (s/N) "
  ["✓ Telemetria de erros ligada — obrigado, isso ajuda o projeto."]="✓ Telemetría de errores activada — gracias, esto ayuda al proyecto."
  ["✓ Telemetria desligada — nada será enviado."]="✓ Telemetría desactivada — no se enviará nada."
  # ── install.sh: canal de recados (só informa) ────────────────────────────
  ["Canal de recados (só para informar)"]="Canal de recados (solo para informar)"
  ["Este sistema tem um canal de recados de quem o mantém: avisos sobre o sistema"]="Este sistema tiene un canal de recados de quien lo mantiene: avisos sobre el sistema"
  ["e oportunidades de parceiros (conteúdo comercial). Só quem administra vê."]="y oportunidades de socios (contenido comercial). Solo quien administra los ve."
  ["Quando ativo, ele baixa um arquivo de recados do GitHub (o pedido não leva"]="Cuando está activo, descarga un archivo de recados de GitHub (el pedido no lleva"
  ["nome, conversa, cliente nem a versão) e só começa depois do aviso de estreia"]="nombre, conversación, cliente ni la versión) y solo empieza después del aviso de estreno"
  ["no topo da tela. Para desligar: Configurações › Recados, ou"]="en la parte superior de la pantalla. Para desactivarlo: Configuración › Recados, o"
  ["RECADOS_GERAL=desligado no .env."]="RECADOS_GERAL=desligado en el .env."
  ["Nesta versão o canal ainda não está ativo: não baixa nem mostra nada."]="En esta versión el canal todavía no está activo: no descarga ni muestra nada."
  ["Escrevendo .env"]="Escribiendo .env"
  ["→ preservando {1} variável(is) que você acrescentou à mão"]="→ preservando {1} variable(s) que agregaste a mano"
  ["⚠ APP_IMAGE está pinado por digest."]="⚠ APP_IMAGE está fijado por digest."
  ["  O worker e o scheduler ficam em 'stable' — ajuste WORKER_IMAGE/SCHEDULER_IMAGE"]="  El worker y el scheduler quedan en 'stable' — ajusta WORKER_IMAGE/SCHEDULER_IMAGE"
  ["  no .env se você precisa deles num digest específico também."]="  en el .env si también los necesitas en un digest específico."

  # ── install.sh: escritura del .env (fin) y verificación de DNS ───────────
  ["✓ .env escrito (permissão 600)"]="✓ .env escrito (permiso 600)"
  ["Conferindo DNS de {1}"]="Revisando el DNS de {1}"
  ["✓ {1} → {2} (aponta pra este VPS)"]="✓ {1} → {2} (apunta a esta VPS)"
  ["⚠ {1} resolve para '{2}' e o IP deste VPS é '{3}'."]="⚠ {1} resuelve a '{2}' y el IP de esta VPS es '{3}'."
  ["nada"]="nada"
  ["desconhecido"]="desconocido"
  ["  O SSL (Let's Encrypt) só será emitido quando o A-record apontar pra cá."]="  El SSL (Let's Encrypt) solo se emitirá cuando el registro A apunte hacia aquí."
  ["  No painel do seu domínio, crie um registro A apontando {1}"]="  En el panel de tu dominio, crea un registro A que apunte {1}"
  ["  para {1}. Costuma valer em poucos minutos."]="  hacia {1}. Suele tardar solo unos minutos en aplicarse."
  ["o IP deste servidor"]="el IP de este servidor"
  ["  Enter = conferir de novo"]="  Enter = revisar de nuevo"
  ["  c     = continuar assim mesmo (o site sobe sem cadeado até o DNS valer)"]="  c     = continuar de todas formas (el sitio arranca sin candado hasta que el DNS surta efecto)"
  ["  s     = sair e voltar depois (o que você já respondeu fica guardado)"]="  s     = salir y volver después (lo que ya respondiste queda guardado)"
  ["  Seguindo sem o DNS pronto — lembre de apontar o A-record."]="  Continuando sin el DNS listo — recuerda apuntar el registro A."
  ["Ajuste o A-record de {1} para {2} e rode o instalador de novo."]="Ajusta el registro A de {1} hacia {2} y vuelve a ejecutar el instalador."
  ["✓ {1} → {2} (agora aponta pra este VPS)"]="✓ {1} → {2} (ahora apunta a esta VPS)"
  ["  Ainda não propagou. Dá pra esperar e tentar de novo."]="  Todavía no se propagó. Puedes esperar y volver a intentarlo."
  ["Aplicando o schema no Supabase (baseline.sql)"]="Aplicando el esquema en Supabase (baseline.sql)"

  # ── install.sh: aplicación del baseline.sql ──────────────────────────────
  ["✓ extensões (vector, citext, pg_trgm) habilitadas no public"]="✓ extensiones (vector, citext, pg_trgm) habilitadas en public"
  ["⚠ não consegui habilitar as extensões — o schema pode falhar abaixo."]="⚠ no pude habilitar las extensiones — el esquema puede fallar más abajo."
  ["  Supabase próprio? Criar extensão exige o dono do banco: rode de novo com"]="  ¿Supabase propio? Crear una extensión requiere ser dueño de la base de datos: vuelve a ejecutar esto con"
  ["• schema já existe — re-aplicando em modo update (erros 'já existe' são esperados e ficam no log)"]="• el esquema ya existe — reaplicando en modo actualización (errores 'ya existe' son esperados y quedan en el log)"
  ["✓ schema re-aplicado (apêndice de migrations incluído)"]="✓ esquema reaplicado (apéndice de migrations incluido)"
  ["⚠ Erros no banco que NÃO são os esperados (log completo: {1}):"]="⚠ Errores en la base de datos que NO son los esperados (log completo: {1}):"
  ["✓ schema aplicado (log: {1})"]="✓ esquema aplicado (log: {1})"
  ["baseline falhou num banco NOVO — o schema ficaria incompleto (sem RLS). Log completo: {1}
     Se o erro fala em permissão: o baseline exige o DONO do banco. Num Supabase próprio,
     rode de novo com SUPABASE_DB_ADMIN_URL='postgresql://<dono>:<senha>@<host>:5432/postgres'
     — ela roda só o schema e NÃO é gravada no .env dos contêineres."]="el baseline falló en una base de datos NUEVA — el esquema quedaría incompleto (sin RLS). Log completo: {1}
     Si el error menciona permisos: el baseline requiere ser el DUEÑO de la base de datos. En un Supabase propio,
     vuelve a ejecutar esto con SUPABASE_DB_ADMIN_URL='postgresql://<dueño>:<contraseña>@<host>:5432/postgres'
     — esa cadena solo aplica el esquema y NO se guarda en el .env de los contenedores."
  ["✓ verificação: {1} tabelas no schema public"]="✓ verificación: {1} tablas en el schema public"
  ["⚠ verificação: só {1} tabelas no schema public — confira {2}"]="⚠ verificación: solo {1} tablas en el schema public — revisa {2}"
  ["⚠ supabase/baseline.sql não encontrado — pulei (aplique o schema manualmente)."]="⚠ no se encontró supabase/baseline.sql — lo salté (aplica el esquema manualmente)."

  # ── install.sh: pendencia_dos_emails() — Supabase en la nube ─────────────
  ["FALTA UM PASSO, e ele é no painel do Supabase"]="FALTA UN PASO, y es en el panel de Supabase"
  ["Os e-mails de acesso (esqueci minha senha, confirmação de cadastro e"]="Los correos de acceso (olvidé mi contraseña, confirmación de registro y"
  ["aceite de convite) ainda não levam para este app. Sem este passo,"]="aceptación de invitación) todavía no llevan a esta app. Sin este paso,"
  ["ninguém consegue redefinir a própria senha."]="nadie puede restablecer su propia contraseña."
  ["O que o passo automático encontrou:"]="Lo que encontró el paso automático:"
  ["Em https://supabase.com/dashboard → seu projeto → Authentication →"]="En https://supabase.com/dashboard → tu proyecto → Authentication →"
  ["URL Configuration, preencha:"]="URL Configuration, completa:"
  ["Depois é só salvar — não precisa reiniciar nada aqui."]="Después solo guarda — no hace falta reiniciar nada aquí."
  ["Para o instalador fazer isso sozinho da próxima vez, rode"]="Para que el instalador haga esto solo la próxima vez, ejecuta"
  ["\`bash hostgator-setup-kit/install.sh\` de novo e informe o token de"]="\`bash hostgator-setup-kit/install.sh\` de nuevo e indica el token de"
  ["acesso quando ele perguntar (supabase.com/dashboard/account/tokens)."]="acceso cuando lo pida (supabase.com/dashboard/account/tokens)."

  # ── install.sh: pendencia_dos_emails_proprio() — Supabase self-hosted ───
  ["FALTA UM PASSO, no SEU Supabase"]="FALTA UN PASO, en TU Supabase"
  ["Os e-mails de acesso (confirmar cadastro e redefinir senha) ainda saem no"]="Los correos de acceso (confirmar registro y restablecer contraseña) todavía salen con la"
  ["modelo padrão do GoTrue. O link desse modelo NÃO fecha a sessão quando o"]="plantilla predeterminada de GoTrue. El enlace de esa plantilla NO cierra la sesión cuando el"
  ["clique vem do webmail — a conta é confirmada e a pessoa entra sem"]="clic viene del webmail — la cuenta se confirma y la persona entra sin"
  ["organização e sem menu."]="organización y sin menú."
  ["Como o seu Supabase é próprio, não há painel na nuvem nem API para isto:"]="Como tu Supabase es propio, no hay panel en la nube ni API para esto:"
  ["a configuração é por variável de ambiente do serviço \`auth\` (GoTrue)."]="la configuración es por variable de entorno del servicio \`auth\` (GoTrue)."
  ["Acrescente ao compose DELE — não a este:"]="Agrégalo al compose DE ÉL — no a este:"
  ["Tem de ser URL http(s)."]="Tiene que ser una URL http(s)."
  ["O GoTrue cola no fim do SITE_URL tudo o que não"]="GoTrue pega al final del SITE_URL todo lo que no"
  ["começa com \`http\` e busca por HTTP — um caminho de arquivo faz o cliente"]="empiece con \`http\` y lo busca por HTTP — una ruta de archivo hace que el cliente"
  ["receber a tela de login dentro do e-mail."]="reciba la pantalla de inicio de sesión dentro del correo."
  ["Depois reinicie só o auth do seu Supabase e confira aqui com:"]="Después reinicia solo el auth de tu Supabase y revísalo aquí con:"

  # ── install.sh: pendencia_da_ia() ────────────────────────────────────────
  ["A IA ainda não atende — falta cadastrar a chave"]="La IA todavía no atiende — falta registrar la clave"
  ["Você deixou a chave de IA para depois, e o CRM está no ar sem ela. O que"]="Dejaste la clave de IA para después, y el CRM está activo sin ella. Lo que"
  ["ainda não funciona é o agente: ele responde quando uma credencial existir."]="todavía no funciona es el agente: responderá en cuanto exista una credencial."
  ["Quando tiver a chave da {1}, cadastre em:"]="Cuando tengas la clave de {1}, regístrala en:"
  ["A chave fica CIFRADA no banco — não precisa mexer no .env nem reiniciar nada."]="La clave queda CIFRADA en la base de datos — no hace falta tocar el .env ni reiniciar nada."

  # ── install.sh: pendencia_do_email() ─────────────────────────────────────
  ["O envio de e-mail ainda não funciona"]="El envío de correo todavía no funciona"
  ["Você deixou a chave da Resend para depois e não preencheu um SMTP. O CRM"]="Dejaste la clave de Resend para después y no completaste un SMTP. El CRM"
  ["está no ar; o que não sai é o convite para a equipe e o e-mail com o PDF"]="está activo; lo que no sale es la invitación para el equipo y el correo con el PDF"
  ["de LGPD."]="de LGPD."
  ["Para ligar, cadastre em Admin → E-mail o servidor SMTP próprio ou o"]="Para activarlo, registra en Admin → E-mail el servidor SMTP propio o el"
  ["serviço externo (Resend). O que a tela salva fica CIFRADO no banco e"]="servicio externo (Resend). Lo que la pantalla guarda queda CIFRADO en la base de datos y"
  ["prevalece sobre o .env."]="prevalece sobre el .env."
  ["No SEU Supabase, os e-mails de acesso (senha, cadastro) também saem pelo"]="En TU Supabase, los correos de acceso (contraseña, registro) también salen por el"
  ["SMTP do CRM. Depois de salvar na tela, rode:"]="SMTP del CRM. Después de guardar en la pantalla, ejecuta:"

  # ── install.sh: creación del admin, arranque de la stack, healthcheck ───
  ["✓ dono criado e promovido a super-admin"]="✓ dueño creado y promovido a super-admin"
  ["Não consegui promover o admin. Confira a service_role key, a URL e a connection string do Supabase.
     Este passo lê auth.users e escreve em public: num Supabase próprio ele precisa do dono do
     banco — declare SUPABASE_DB_ADMIN_URL e rode de novo."]="No pude promover al admin. Revisa la service_role key, la URL y la connection string de Supabase.
     Este paso lee auth.users y escribe en public: en un Supabase propio necesita ser el dueño de la
     base de datos — declara SUPABASE_DB_ADMIN_URL y vuelve a ejecutar esto."
  ["Colocando o CRM no ar"]="Poniendo el CRM en línea"
  ["Puxando a imagem e subindo os serviços"]="Descargando la imagen y levantando los servicios"
  ["⚠ Não consegui puxar todas as imagens do registro."]="⚠ No pude descargar todas las imágenes del registro."
  ["  Sigo assim mesmo: o que faltar é construído aqui (mais lento, mesmo resultado)."]="  Continúo de todas formas: lo que falte se construye aquí (más lento, mismo resultado)."
  ["Não coloquei o CRM no ar: {1} A construção local segue fechada por padrão, e numa instalação não há versão anterior para onde voltar. Para construir as imagens aqui DE PROPÓSITO (mais lento, exige memória): {2}"]="No pude poner el CRM en línea: {1} La construcción local sigue cerrada por defecto, y en una instalación no hay versión anterior a la que volver. Para construir las imágenes AQUÍ A PROPÓSITO (más lento, requiere memoria): {2}"
  ["a construção local foi desligada por você mesmo nesta execução (DESKCOMM_BUILD_LOCAL={1}), e o portão obedece — tire a variável ou troque o valor por 1 para construir de propósito."]="la construcción local la desactivaste tú mismo en esta ejecución (DESKCOMM_BUILD_LOCAL={1}), y el portón obedece — quita la variable o cambia el valor a 1 para construir a propósito."
  ["o plugin buildx do Docker não está instalado nesta VPS, e é com ele que confiro se a versão {1} está publicada — sem ele a sonda falha nas quatro imagens e o veredito sai como 'registro fora', o diagnóstico errado para uma VPS cuja rede está boa. Instale o pacote {2} e rode este install.sh de novo."]="el plugin buildx de Docker no está instalado en esta VPS, y con él verifico si la versión {1} está publicada — sin él la sonda falla en las cuatro imágenes y el veredicto sale como 'registro fuera', el diagnóstico equivocado para una VPS cuya red funciona bien. Instala el paquete {2} y ejecuta este install.sh de nuevo."
  ["o registro de imagens não respondeu para a versão {1} (DNS/rede, ou a tag ainda sem nenhuma imagem publicada — de fora os dois se parecem, e o kit não adivinha pelo texto do erro). Sem resposta do registro a construção aqui gastaria a memória desta VPS à toa, que é o defeito da #1955. Rode este install.sh de novo em alguns minutos."]="el registro de imágenes no respondió para la versión {1} (DNS/red, o la tag todavía sin ninguna imagen publicada — desde afuera los dos se parecen, y el kit no adivina por el texto del error). Sin respuesta del registro la construcción aquí gastaría la memoria de esta VPS sin motivo, que es el defecto de la #1955. Ejecuta este install.sh de nuevo en unos minutos."
  ["Não coloquei o CRM no ar: nem as imagens prontas desta versão nem a construção aqui funcionaram. O erro está logo acima; para reproduzir só a construção: {1}"]="No pude poner el CRM en línea: ni las imágenes listas de esta versión ni la construcción local funcionaron. El error está justo arriba; para reproducir solo la construcción: {1}"
  ["✓ containers no ar"]="✓ contenedores en línea"
  ["  (as três imagens desta versão foram construídas aqui nesta VPS: as prontas"]="  (las tres imágenes de esta versión se construyeron aquí en esta VPS: las ya"
  ["   não servem para a arquitetura dela. É mais lento e não precisa de nada manual.)"]="   listas no sirven para su arquitectura. Es más lento y no requiere nada manual.)"
  ["Aguardando o app ficar saudável"]="Esperando a que la app esté saludable"
  ["✓ app no ar e saudável"]="✓ app en línea y saludable"
  ["⚠ os contêineres subiram, mas o app não respondeu que está saudável."]="⚠ los contenedores arrancaron, pero la app no respondió que está saludable."
  ["  última resposta: {1}"]="  última respuesta: {1}"
  ["Semeando o catálogo de modelos de IA"]="Sembrando el catálogo de modelos de IA"
  ["✓ catálogo de modelos semeado"]="✓ catálogo de modelos sembrado"
  ["⚠ não consegui semear o catálogo de modelos agora; o agendador tenta de novo às 04:15 UTC."]="⚠ no pude sembrar el catálogo de modelos ahora; el agendador lo vuelve a intentar a las 04:15 UTC."
  ["  detalhe: {1}"]="  detalle: {1}"
  ["Ativando as automações"]="Activando las automatizaciones"

  # ── install.sh: pantalla "quase lá" (app no respondió saludable todavía) ─
  ["Quase lá — falta o app responder"]="Ya casi — falta que la app responda"
  ["A configuração está salva e os contêineres estão no ar. Você NÃO precisa"]="La configuración está guardada y los contenedores están en línea. NO necesitas"
  ["refazer nada — falta o app dizer que está saudável."]="rehacer nada — falta que la app diga que está saludable."
  ["O motivo mais comum é uma chave faltando ou errada no .env. O log diz qual:"]="El motivo más común es una clave faltante o incorrecta en el .env. El log dice cuál:"
  ["procure por: [env] Falha de validação"]="busca: [env] Falha de validação"
  ["Diagnóstico completo dos serviços:"]="Diagnóstico completo de los servicios:"
  ["Depois de corrigir o .env, é só subir de novo (nada é perdido):"]="Después de corregir el .env, solo levántalo de nuevo (no se pierde nada):"
  ["Travou? Leve o log para a comunidade — tem gente que já passou por isso:"]="¿Se atascó? Lleva el log a la comunidad — hay gente que ya pasó por esto:"
  # variante "quase lá" sem certificado: o app no confió en el HTTPS de su propio dominio
  ["Quase lá — falta o cadeado (HTTPS) do seu domínio"]="Ya casi — falta el candado (HTTPS) de tu dominio"
  ["refazer nada — o certificado de {1} ainda não saiu."]="rehacer nada — el certificado de {1} todavía no salió."
  ["Isso leva alguns minutos depois que o domínio aponta para esta VPS."]="Eso tarda algunos minutos después de que el dominio apunta a esta VPS."
  ["Espere alguns minutos e confira (o certo é responder 307):"]="Espera algunos minutos y verifica (lo correcto es que responda 307):"
  ["Quando der 307, rode de novo o mesmo comando de instalação: ele confere"]="Cuando dé 307, vuelve a ejecutar el mismo comando de instalación: revisa"
  ["o que falta e termina, sem apagar nada."]="lo que falta y termina, sin borrar nada."

  # ── install.sh: telemetria_no_banner() ───────────────────────────────────
  ["  Telemetria: DESLIGADA — nenhum relatório de erro sai desta instalação."]="  Telemetría: DESACTIVADA — ningún reporte de error sale de esta instalación."
  ["  Para ligar, ponha SENTRY_DSN=comunidade (ou o seu DSN) no .env e rode: {1}"]="  Para activarla, pon SENTRY_DSN=comunidade (o tu DSN) en el .env y ejecuta: {1}"
  ["  Telemetria: LIGADA — só relatórios de erro anonimizados vão ao Sentry do"]="  Telemetría: ACTIVADA — solo reportes de error anonimizados van al Sentry del"
  ["  projeto. Para desligar, ponha SENTRY_DSN='off' no .env e rode: {1}"]="  proyecto. Para desactivarla, pon SENTRY_DSN='off' en el .env y ejecuta: {1}"

  # ── install.sh: mensaje final "Instalación concluida" (DONE) ────────────
  ["Instalação concluída!"]="¡Instalación completada!"
  ["Acesse:"]="Entra en:"
  ["(o SSL leva ~1min pra emitir no primeiro acesso)"]="(el SSL tarda ~1min en emitirse en el primer acceso)"
  ["Faça login com:"]="Inicia sesión con:"
  ["e-mail:"]="correo:"
  ["senha:"]="contraseña:"
  ["(a que você definiu)"]="(la que definiste)"
  ["(a que você definiu ou a de OWNER_PASSWORD no .env da pasta do CRM)"]="(la que definiste o la de OWNER_PASSWORD en el .env de la carpeta del CRM)"
  ["Conecte o WhatsApp (2º passo do onboarding):"]="Conecta WhatsApp (2.º paso de la configuración inicial):"
  ["Deixe o WhatsApp JÁ ABERTO em Configurações → Aparelhos conectados"]="Deja WhatsApp YA ABIERTO en Configuración → Dispositivos vinculados"
  ["antes de abrir a tela — o QR code vale só uns minutos. Se expirar,"]="antes de abrir la pantalla — el código QR dura solo unos minutos. Si expira,"
  ["o próprio CRM tem o botão \"Gerar novo QR Code\"."]="el propio CRM tiene el botón \"Generar nuevo código QR\"."
  ["A verificação em duas etapas é OPCIONAL: quem quiser liga em"]="La verificación en dos pasos es OPCIONAL: quien quiera la activa en"
  ["Configurações → Segurança (guarde os códigos de recuperação)."]="Configuración → Seguridad (guarda los códigos de recuperación)."
  ["Perdeu o celular?"]="¿Perdiste el celular?"
  ["A comunidade"]="La comunidad"
  ["É gratuita: dúvidas, o que outras pessoas montaram e quem roda este CRM:"]="Es gratuita: dudas, lo que otras personas armaron y quien corre este CRM:"
  ["Comunidade paga do criador do projeto: {1}"]="Comunidad de pago del creador del proyecto: {1}"
  ["Comandos úteis:"]="Comandos útiles:"
  ["ver logs:"]="ver logs:"
  ["reiniciar:"]="reiniciar:"
  ["atualizar:"]="actualizar:"
  ["backup:"]="backup:"
  ["trocar config:"]="cambiar config:"
  ["(mostra tudo o que você respondeu e deixa corrigir por número)"]="(muestra todo lo que respondiste y permite corregir por número)"
  ["recomeçar:"]="empezar de nuevo:"
  ["(derruba tudo; depois rode o install.sh de novo)"]="(derriba todo; después vuelve a ejecutar install.sh)"
  # pedido_de_estrela (_common.sh), dentro do mesmo banner
  ["Uma ajuda de 10 segundos"]="Una ayuda de 10 segundos"
  ["O DeskcommCRM é gratuito e aberto. Quando o CRM abrir aí, deixe uma"]="DeskcommCRM es gratuito y abierto. Cuando el CRM abra, deja una"
  ["estrela no GitHub: abra o link abaixo, entre na sua conta (criar é"]="estrella en GitHub: abre el enlace de abajo, entra en tu cuenta (crearla"
  ["grátis) e clique em ☆ Star, no topo da página."]="es gratis) y haz clic en ☆ Star, arriba de la página."
  ["A estrela faz o projeto aparecer para mais gente. Não muda nada na"]="La estrella hace que el proyecto aparezca para más gente. No cambia"
  ["sua instalação e não custa nada."]="nada en tu instalación y no cuesta nada."

  # ── install.sh: títulos de step() restantes ──────────────────────────────
  ["Verificando dependências"]="Verificando dependencias"
  ["Localizando o projeto"]="Localizando el proyecto"
  ["Configuração"]="Configuración"
  ["Gerando segredos"]="Generando secretos"
  ["Criando o primeiro admin ({1})"]="Creando el primer admin ({1})"
  ["Fase"]="Fase"
  ["Preparando o servidor"]="Preparando el servidor"
  ["Suas informações"]="Tu información"
  ["Banco de dados e domínio"]="Base de datos y dominio"
  ["conferindo"]="verificando"
  ["desconhecida"]="desconocida"
  ["anterior"]="anterior"
  ["Conferindo a rota pública do Supabase no Traefik"]="Verificando la ruta pública de Supabase en Traefik"
  ["✓ a rota pública /auth/v1/* chega ao GoTrue do Supabase (o Traefik está publicando as APIs)"]="✓ la ruta pública /auth/v1/* llega a GoTrue de Supabase (Traefik está publicando las APIs)"
  ["Não sei sondar a rota pública do Supabase sem a URL do domínio e a anon key. Confira NEXT_PUBLIC_SUPABASE_URL e NEXT_PUBLIC_SUPABASE_ANON_KEY no .env."]="No sé sondear la ruta pública de Supabase sin la URL del dominio y la anon key. Revisa NEXT_PUBLIC_SUPABASE_URL y NEXT_PUBLIC_SUPABASE_ANON_KEY en el .env."
  ["A rota pública do Supabase não pegou no Traefik: {1} devolveu {2}, e quem respondeu foi o CRM, não o GoTrue do Supabase. As etiquetas de /auth/v1/* não chegaram ao Envoy (issue #2099) — sem elas a instalação termina verde e o login só falha no primeiro acesso. Confira REVERSE_PROXY=traefik no .env e as etiquetas de hostgator-setup-kit/supabase-single-server.override.yml, e rode a instalação de novo."]="La ruta pública de Supabase no quedó publicada en Traefik: {1} devolvió {2}, y quien respondió fue el CRM, no GoTrue de Supabase. Las etiquetas de /auth/v1/* no llegaron al Envoy (issue #2099) — sin ellas la instalación termina en verde y el login solo falla en el primer acceso. Revisa REVERSE_PROXY=traefik en el .env y las etiquetas de hostgator-setup-kit/supabase-single-server.override.yml, y ejecuta la instalación de nuevo."
  ["Não consegui provar a rota pública do Supabase: {1} devolveu {2}, e o esperado era 200 do GoTrue. A instalação segue, porque isso costuma ser o domínio ainda sem certificado/DNS. Se o login falhar, pode ser a rota do Supabase no Traefik que não pegou (issue #2099): confira REVERSE_PROXY=traefik no .env, o cadeado de {3} e as etiquetas de hostgator-setup-kit/supabase-single-server.override.yml."]="No pude probar la ruta pública de Supabase: {1} devolvió {2}, y lo esperado era 200 de GoTrue. La instalación sigue, porque esto suele ser el dominio todavía sin certificado/DNS. Si el login falla, puede ser la ruta de Supabase en Traefik que no quedó publicada (issue #2099): revisa REVERSE_PROXY=traefik en el .env, el candado de {3} y las etiquetas de hostgator-setup-kit/supabase-single-server.override.yml."
  ["  ⚠ Não converti o consentimento de telemetria: não consigo escrever no .env. Confira a permissão do arquivo e rode a atualização de novo."]="  ⚠ No convertí el consentimiento de telemetría: no puedo escribir en el .env. Revisa el permiso del archivo y ejecuta la actualización de nuevo."
  ["  ⚠ Não converti o consentimento de telemetria no .env; a telemetria segue como estava. Para converter à mão: SENTRY_DSN=comunidade."]="  ⚠ No convertí el consentimiento de telemetría en el .env; la telemetría sigue como estaba. Para convertir a mano: SENTRY_DSN=comunidade."
  ["✓ consentimento de telemetria preservado: o .env passou de SENTRY_DSN vazio para SENTRY_DSN=comunidade (vazio agora significa desligado; vale no próximo reinício do app)"]="✓ consentimiento de telemetría conservado: el .env pasó de SENTRY_DSN vacío a SENTRY_DSN=comunidade (vacío ahora significa desactivado; se aplica en el próximo reinicio de la app)"
  ["⚠ O download das imagens da versão {1} falhou na primeira tentativa."]="⚠ La descarga de las imágenes de la versión {1} falló en el primer intento."
  ["  Queda passageira de rede é comum: vou tentar UMA vez mais (o CRM segue no ar)."]="  Una caída pasajera de red es común: voy a intentarlo UNA vez más (el CRM sigue en línea)."
  ["✓ O download passou na segunda tentativa — nada será construído aqui por causa dele."]="✓ La descarga funcionó en el segundo intento — no se construirá nada aquí por ella."
  ["⚠ Não consegui baixar todas as imagens da versão {1} (nem na segunda tentativa)."]="⚠ No pude descargar todas las imágenes de la versión {1} (ni en el segundo intento)."
  ["  A do app veio; o que faltar é construído aqui (mais lento, mesmo resultado)."]="  La de la app llegó; lo que falte se construye aquí (más lento, mismo resultado)."
  ["  A construção leva a versão e a revisão junto (#5196): não é imagem anônima."]="  La construcción lleva la versión y la revisión (#5196): no es una imagen anónima."
  ["⚠ Não consegui baixar a imagem do APP na versão {1} (nem na segunda tentativa)."]="⚠ No pude descargar la imagen de la APP en la versión {1} (ni en el segundo intento)."
  ["  Causas comuns: a versão ainda está publicando, ou o pacote está privado no GHCR."]="  Causas comunes: la versión todavía se está publicando, o el paquete es privado en GHCR."
)

# English table (same keys as _ES).
declare -A _EN=(
  ["começa com \`http\` e busca por HTTP — um caminho de arquivo faz o cliente"]="starts with \`http\` and is fetched over HTTP: a file path makes the client"
  ["a configuração é por variável de ambiente do serviço \`auth\` (GoTrue)."]="this is set through an environment variable of the \`auth\` service (GoTrue)."
  ["o próprio CRM tem o botão \"Gerar novo QR Code\"."]="the CRM itself has a \"Generate new QR Code\" button."
  ["\`bash hostgator-setup-kit/install.sh\` de novo e informe o token de"]="\`bash hostgator-setup-kit/install.sh\` again and enter the access"
  ["anterior"]="previous"
  ["Este servidor usa arquitetura '{1}', mas o DeskcommCRM não publica imagens para ela (linux/amd64 e linux/arm64 estão disponíveis)."]="This server uses the '{1}' architecture, but Medbandhu does not publish images for it (linux/amd64 and linux/arm64 are available)."
  ["  Use uma VPS x86_64/amd64 ou ARM64/aarch64. Repetir o download não resolve."]="  Use an x86_64/amd64 or ARM64/aarch64 VPS. Downloading again will not help."
  ["nada"]="nothing"
  ["Este servidor usa arquitetura '{1}', e as imagens publicadas do DeskcommCRM são linux/amd64 e linux/arm64."]="This server uses the '{1}' architecture, and the published Medbandhu images are linux/amd64 and linux/arm64."
  ["  (WAHA trocado para a variante oficial ARM64: {1})"]="  (WAHA switched to the official ARM64 variant: {1})"
  ["  (WAHA atualizado para {1}: a versão anterior tem defeito conhecido no WhatsApp)"]="  (WAHA updated to {1}: the previous version has a known WhatsApp defect)"
  ["  ⚠ Só uma das duas chaves dos avisos com o app fechado (VAPID_PUBLIC_KEY e VAPID_PRIVATE_KEY) está no .env. Não gerei a outra, para não quebrar o par."]="  ⚠ Only one of the two keys for notifications with the app closed (VAPID_PUBLIC_KEY and VAPID_PRIVATE_KEY) is in .env. I did not generate the other one, so the pair is not broken."
  ["  ⚠ Não criei as chaves dos avisos com o app fechado: não consigo escrever no .env. Confira a permissão do arquivo e rode a atualização de novo."]="  ⚠ I did not create the keys for notifications with the app closed: I cannot write to .env. Check the file permission and run the update again."
  ["    Para o kit gerar um par novo, apague as duas linhas e rode: bash hostgator-setup-kit/update.sh"]="    To have the kit generate a new pair, delete both lines and run: bash hostgator-setup-kit/update.sh"
  ["  ⚠ Não consegui gerar as chaves dos avisos com o app fechado; o resto segue normal. Para tentar de novo: bash hostgator-setup-kit/update.sh"]="  ⚠ I could not generate the keys for notifications with the app closed; everything else continues normally. To try again: bash hostgator-setup-kit/update.sh"
  ["✓ app e worker reiniciados para ligar os avisos com o app fechado"]="✓ app and worker restarted to turn on notifications with the app closed"
  ["⚠ Criei as chaves dos avisos com o app fechado, mas não consegui reiniciar o app e o worker. Os avisos ligam quando eles reiniciarem, o que acontece sozinho na próxima atualização."]="⚠ I created the keys for notifications with the app closed, but could not restart the app and the worker. Notifications turn on when they restart, which happens by itself on the next update."
  ["✓ chaves dos avisos com o app fechado criadas (uma vez só: não troque, trocar desliga os avisos de todo aparelho já inscrito)"]="✓ keys for notifications with the app closed created (once only: do not change them, or notifications stop on every device already subscribed)"
  ["Como esta instalação JÁ EXISTE, sigo em frente: as imagens da versão alvo serão construídas nesta própria VPS."]="Since this installation ALREADY EXISTS, I will continue: the images of the target version will be built on this VPS."
  ["Leva de 15 a 25 minutos. Uma instalação NOVA exige x86_64/amd64 ou ARM64/aarch64 com imagens publicadas."]="It takes 15 to 25 minutes. A NEW installation needs x86_64/amd64 or ARM64/aarch64 with published images."
  ["  (rede '{1}' criada — é por ela que o Traefik alcança o CRM)"]="  (network '{1}' created: Traefik reaches the CRM through it)"
  ["A rede Docker '{1}' (a do Nginx Proxy Manager) não existe.
Rode 'docker network ls', identifique a rede do seu NPM (Settings > a que o
contêiner dele já está conectado) e ponha PROXY_NETWORK_NAME=<nome> no .env
antes de tentar de novo."]="The Docker network '{1}' (the Nginx Proxy Manager one) does not exist.
Run 'docker network ls', find your NPM network (Settings > the one its
container is already connected to) and set PROXY_NETWORK_NAME=<name> in .env
before trying again."
  ["Não consegui criar a rede Docker '{1}'. O Docker respondeu:
  {2}"]="I could not create the Docker network '{1}'. Docker answered:
  {2}"
  ["A rede Docker '{1}' não existe.
Rode 'docker network ls', identifique a rede do seu Traefik e ponha
TRAEFIK_NETWORK=<nome> no .env antes de tentar de novo."]="The Docker network '{1}' does not exist.
Run 'docker network ls', find your Traefik network and set
TRAEFIK_NETWORK=<name> in .env before trying again."
  ["A rede '{1}' tem driver '{2}', e o app precisa
de uma bridge para o Traefik alcançar o contêiner. Se o seu Traefik roda em modo
host (é o caso quando 'docker ps' não mostra porta publicada nele), APAGUE a linha
TRAEFIK_NETWORK do .env: o kit cria e usa a rede '{3}'.
Senão, rode 'docker network ls' e ponha a bridge certa em TRAEFIK_NETWORK no .env.
Se for uma overlay do Swarm, ela precisa ter sido criada com --attachable —
sem isso um contêiner de compose comum não consegue entrar nela."]="The network '{1}' has the driver '{2}', and the app needs
a bridge so Traefik can reach the container. If your Traefik runs in host
mode (that is the case when 'docker ps' shows no published port for it), DELETE the
TRAEFIK_NETWORK line from .env: the kit creates and uses the network '{3}'.
Otherwise, run 'docker network ls' and set the right bridge in TRAEFIK_NETWORK in .env.
If it is a Swarm overlay, it must have been created with --attachable:
without that, a regular compose container cannot join it."
  ["REVERSE_PROXY=cloudflared não é suportado no modo single-server, porque o Supabase self-hosted depende do Caddy para publicar as APIs (Auth, REST, Storage...). Use o proxy padrão (Caddy) ou o Cloudflare Tunnel apenas com o Supabase na nuvem."]="REVERSE_PROXY=cloudflared is not supported in single-server mode, because self-hosted Supabase depends on Caddy to publish its APIs (Auth, REST, Storage...). Use the default proxy (Caddy), or Cloudflare Tunnel only with cloud Supabase."
  ["REVERSE_PROXY=cloudflared exige CLOUDFLARE_TUNNEL_TOKEN no .env.
Crie o túnel em Zero Trust > Networks > Tunnels, copie o token para essa linha
e rode de novo. Em Public Hostnames, aponte o seu domínio para http://app:3000."]="REVERSE_PROXY=cloudflared requires CLOUDFLARE_TUNNEL_TOKEN in .env.
Create the tunnel in Zero Trust > Networks > Tunnels, copy the token to that line
and run again. In Public Hostnames, point your domain to http://app:3000."
  ["✓ Cloudflare Tunnel: o Caddy fica desligado e o cloudflared publica por app:3000"]="✓ Cloudflare Tunnel: Caddy stays off and cloudflared publishes through app:3000"
  ["  (lembre de bloquear /api/v1/webhooks/waha no WAF da Cloudflare — ver docker-compose.cloudflared.yml)"]="  (remember to block /api/v1/webhooks/waha in the Cloudflare WAF: see docker-compose.cloudflared.yml)"
  ["Pausando o sistema para mexer no banco com segurança."]="Pausing the system to change the database safely."
  ["⛔ PEÇAS DO BANCO NÃO VOLTARAM depois da atualização:"]="⛔ DATABASE PARTS DID NOT COME BACK after the update:"
  ["   Enquanto elas estiverem paradas, o CRM não consegue ler nem gravar."]="   While they are stopped, the CRM cannot read or save anything."
  ["   Para subir à mão:  docker start {1}"]="   To start them by hand:  docker start {1}"
  ["⚠ Não consegui reiniciar o auth do Supabase com o limite de tentativas de login."]="⚠ I could not restart Supabase auth with the login attempt limit."
  ["   O CRM segue PARADO de propósito. Resolva as regras antes de subir."]="   The CRM stays STOPPED on purpose. Fix the rules before starting it."
  ["Modo single-server sem {1}/.env — rode install-single-server.sh."]="Single-server mode without {1}/.env: run install-single-server.sh."
  ["Atualizando o Supabase desta VPS ({1} → {2})"]="Updating Supabase on this VPS ({1} → {2})"
  ["⚠ O Supabase não foi atualizado; segue na versão {1}. A próxima atualização tenta de novo."]="⚠ Supabase was not updated; it stays on version {1}. The next update will try again."
  ["✖ A atualização não terminou: as imagens desta versão chegaram, mas um serviço não subiu."]="✖ The update did not finish: the images for this version arrived, but a service did not start."
  ["  Não é problema de imagem nem de arquitetura — construir aqui não resolveria."]="  This is not an image or architecture problem: building here would not fix it."
  ["imagem"]="image"
  ["  A porta {1} já está ocupada por outro programa deste servidor:"]="  Port {1} is already used by another program on this server:"
  ["  Libere a porta {1} (ou mude o outro programa para outra porta) e rode a atualização de novo."]="  Free port {1} (or move the other program to another port) and run the update again."
  ["  O motivo está logo acima, na saída do Docker."]="  The reason is just above, in the Docker output."
  ["  A versão anterior volta sozinha no fim desta saída."]="  The previous version comes back by itself at the end of this output."
  ["⚠ As imagens prontas desta versão não servem para esta VPS."]="⚠ The ready-made images for this version do not work on this VPS."
  ["  O motivo mais comum é a arquitetura dela ser diferente da das imagens"]="  The most common reason is that its architecture differs from the published"
  ["  publicadas: o registro responde que não tem manifest para a arquitetura"]="  images: the registry answers that it has no manifest for this"
  ["  daqui. Não é problema da sua VPS nem do seu acesso."]="  architecture. It is not a problem with your VPS or your access."
  ["  Vou construir as três imagens aqui, do código desta versão."]="  I will build the three images here, from the code of this version."
  ["  Leva de 15 a 25 minutos e a tela fica sem novidade nesse tempo —"]="  It takes 15 to 25 minutes and the screen shows nothing new meanwhile:"
  ["  não é travamento, pode deixar rodando."]="  it is not frozen, you can leave it running."
  ["✖ A construção das imagens aqui falhou (o erro está logo acima)."]="✖ Building the images here failed (the error is just above)."
  ["✖ As imagens foram construídas, mas os serviços não subiram."]="✖ The images were built, but the services did not start."
  ["Não achei {1}. Rode a partir da pasta do projeto."]="I could not find {1}. Run this from the project folder."
  ["Falta o .env (rode install.sh primeiro)."]=".env is missing (run install.sh first)."
  ["• parte do banco não aplicou (disputa com o app no ar ou conexão instável) — aplicando de novo, é seguro (passada {1} de {2}). O que não aplicou:"]="• part of the database did not apply (conflict with the running app or an unstable connection): applying again, this is safe (pass {1} of {2}). What did not apply:"
  ["Usuário não encontrado."]="User not found."
  ["⚠ 'crontab' não encontrado — instale o pacote 'cron' e rode de novo pra ativar as automações."]="⚠ 'crontab' not found: install the 'cron' package and run again to turn on automations."
  ["⚠ falta INTERNAL_SECRET/INTERNAL_CRON_SECRET — não ativei o cron das automações."]="⚠ INTERNAL_SECRET/INTERNAL_CRON_SECRET is missing: I did not turn on the automations cron."
  ["⚠ falta NEXT_PUBLIC_APP_URL — não ativei o cron das automações."]="⚠ NEXT_PUBLIC_APP_URL is missing: I did not turn on the automations cron."
  ["⚠ não consegui gravar {1} — não ativei o cron das automações."]="⚠ I could not write {1}: I did not turn on the automations cron."
  ["✓ automações ativas (vigia do event-log-drain; quem drena é o contêiner scheduler)"]="✓ automations on (event-log-drain watchdog; the scheduler container does the draining)"
  ["Higienizando eventos pendentes antigos (1ª ativação do cron)"]="Cleaning up old pending events (first time the cron is turned on)"
  ["✓ eventos pendentes com mais de 7 dias marcados como concluídos"]="✓ pending events older than 7 days marked as done"
  ["⚠ não consegui higienizar eventos antigos — confira manualmente a tabela event_log se necessário."]="⚠ I could not clean up old events: check the event_log table by hand if needed."
  ["⚠ não consegui gerar a senha nova das rotinas — tento de novo na próxima atualização."]="⚠ I could not generate the new password for the routines: I will try again on the next update."
  ["Trocando a senha interna das rotinas (a antiga ficou no log do sistema)"]="Changing the internal password of the routines (the old one was left in the system log)"
  ["⚠ não consegui reiniciar o app com a senha nova — mantive a antiga e tento de novo na próxima atualização."]="⚠ I could not restart the app with the new password: I kept the old one and will try again on the next update."
  ["⚠ o app ainda não respondeu depois da troca — a senha nova já está no .env e segue valendo."]="⚠ the app has not answered yet after the change: the new password is already in .env and is in force."
  ["✓ senha interna das rotinas trocada — a que ficou gravada no log do sistema não abre mais nada"]="✓ internal password of the routines changed: the one left in the system log no longer opens anything"
  ["  Recomendado (não obrigatório): apagar os logs antigos, onde a senha velha aparece."]="  Recommended (not required): delete the old logs, where the old password appears."
  ["  Numa VPS Ubuntu/Debian, como root:"]="  On an Ubuntu/Debian VPS, as root:"
  ["⚠ 'crontab' não encontrado — o botão de atualizar pela tela não vai funcionar."]="⚠ 'crontab' not found: the on-screen update button will not work."
  ["⚠ falta INTERNAL_SECRET — não ativei o agente de atualização."]="⚠ INTERNAL_SECRET is missing: I did not turn on the update agent."
  ["⚠ falta NEXT_PUBLIC_APP_URL — não ativei o agente de atualização."]="⚠ NEXT_PUBLIC_APP_URL is missing: I did not turn on the update agent."
  ["✓ atualização pela tela ativa (agente a cada 5 minutos)"]="✓ on-screen updates on (the agent checks every 5 minutes)"
  ["✓ chave de cifra dos segredos gerada e gravada no .env"]="✓ secrets encryption key generated and saved to .env"
  ["✓ chave de cifra ativa no banco (segredos de webhook são guardados cifrados)"]="✓ encryption key active in the database (webhook secrets are stored encrypted)"
  ["⚠ não consegui semear a chave de cifra no banco — segredos de webhook não poderão ser salvos até rodar update.sh de novo."]="⚠ I could not put the encryption key in the database: webhook secrets cannot be saved until you run update.sh again."
  ["✓ chave de cifra do CPF gerada e gravada no .env"]="✓ CPF encryption key generated and saved to .env"
  ["✓ chave de cifra do CPF ativa no banco (contato com CPF é salvo cifrado)"]="✓ CPF encryption key active in the database (contacts with a CPF are saved encrypted)"
  ["⚠ não consegui semear a chave de cifra do CPF no banco — o contato será salvo sem CPF até rodar update.sh de novo."]="⚠ I could not put the CPF encryption key in the database: contacts will be saved without a CPF until you run update.sh again."
  ["  Agentes de IA que atendem no WhatsApp, dentro do seu CRM."]="  AI agents that answer on WhatsApp, inside your own CRM."
  ["  Open-source · roda no seu servidor · os dados são seus."]="  Open source · runs on your server · the data is yours."
  ["A instalação parou. Nada ficou pela metade sem conserto."]="The installation stopped. Nothing was left half-done beyond repair."
  ["Como voltar atrás e recomeçar do zero:"]="How to go back and start from zero:"
  ["apaga a configuração digitada"]="deletes the settings you typed"
  ["derruba o que subiu"]="shuts down what was started"
  ["começa de novo"]="starts again"
  ["apaga o marcador desta instalação"]="deletes the marker of this installation"
  ["⚠ Não consegui gravar o marcador desta instalação (arquivo .deskcomm-instalado). O CRM está no ar; numa arquitetura sem imagens publicadas, a atualização pode pedir uma VPS suportada até o marcador existir."]="⚠ I could not write the marker of this installation (file .deskcomm-instalado). The CRM is running; on an architecture without published images, the update may ask for a supported VPS until the marker exists."
  ["Se o schema chegou a ser aplicado e você quer o banco limpo de novo,"]="If the schema was already applied and you want a clean database again,"
  ["abra o Supabase > SQL Editor e rode (ATENÇÃO: apaga todos os dados):"]="open Supabase > SQL Editor and run (WARNING: deletes all data):"
  ["Digite só o domínio, sem https:// — ex.: crm.suaempresa.com.br"]="Type only the domain, without https://. Example: crm.yourclinic.com"
  ["Digite só o domínio, sem barra nem caminho — ex.: crm.suaempresa.com.br"]="Type only the domain, without a slash or path. Example: crm.yourclinic.com"
  ["Isso não parece um domínio (falta o ponto) — ex.: crm.suaempresa.com.br"]="That does not look like a domain (the dot is missing). Example: crm.yourclinic.com"
  ["E-mail inválido — precisa ter @ e um domínio, ex.: voce@suaempresa.com.br"]="Invalid email: it needs an @ and a domain. Example: you@yourclinic.com"
  ["Use um código de cor como #7a5cd6 — cerquilha e 6 dígitos —, ou Enter para a cor do sistema"]="Use a color code such as #7a5cd6 (hash and 6 digits), or Enter for the system color"
  ["Escolha 1 (Português), 2 (Español), 3 (English) ou 4 (Français) — ou Enter para Português"]="Choose 1 (Português), 2 (Español), 3 (English) or 4 (Français), or press Enter for the default"
  ["Cole a URL completa, começando com https:// — ex.: https://abcdefgh.supabase.co"]="Paste the full URL, starting with https://. Example: https://abcdefgh.supabase.co"
  ["A URL precisa começar com https://. Na nuvem ela fica em Settings > API > Project URL (termina em .supabase.co); num Supabase próprio, é o endereço do seu servidor."]="The URL must start with https://. In the cloud it is in Settings > API > Project URL (it ends in .supabase.co); on your own Supabase, it is your server address."
  ["O modo single-server exige SUPABASE_INTERNAL_URL com http:// ou https:// para validar o Supabase local."]="Single-server mode requires SUPABASE_INTERNAL_URL with http:// or https:// to check the local Supabase."
  ["Não consegui alcançar {1} — confira se o projeto existe, está ativo (projeto pausado não responde) e se o VPS tem internet."]="I could not reach {1}: check that the project exists, is active (a paused project does not answer) and that the VPS has internet."
  ["{1} respondeu (HTTP {2}), mas não é o Supabase: o serviço de login dele não atendeu em /auth/v1/verify. Confira o endereço (e a porta, se houver outro painel no servidor)."]="{1} answered (HTTP {2}), but it is not Supabase: its login service did not answer at /auth/v1/verify. Check the address (and the port, if there is another panel on the server)."
  ["Essa é a chave '{1}', e aqui eu preciso da '{2}'. Em Settings > API elas ficam uma embaixo da outra — confira qual copiou."]="That is the '{1}' key, and here I need the '{2}' one. In Settings > API they are one below the other: check which one you copied."
  ["Essa chave é de OUTRO projeto Supabase ({1}), e a URL que você deu é do projeto {2}. Copie as duas do mesmo projeto."]="That key is from ANOTHER Supabase project ({1}), and the URL you gave is from project {2}. Copy both from the same project."
  ["Isso não parece uma chave do Supabase (elas começam com 'eyJ' ou 'sb_'). Pegue em Settings > API."]="That does not look like a Supabase key (they start with 'eyJ' or 'sb_'). Get it in Settings > API."
  ["  ⚠ não consegui checar a chave online (sem resposta do Supabase); sigo com ela."]="  ⚠ I could not check the key online (no answer from Supabase); I will continue with it."
  ["O Supabase recusou essa chave (resposta {1}). Confira se copiou a '{2}' inteira, sem espaço no fim."]="Supabase rejected that key (answer {1}). Check that you copied the whole '{2}' key, with no space at the end."
  ["Resposta inesperada do Supabase ao testar a chave ({1}). Confira a chave e o projeto."]="Unexpected answer from Supabase while testing the key ({1}). Check the key and the project."
  ["A connection string começa com postgresql:// — copie em Settings > Database > Connection string, modo URI."]="The connection string starts with postgresql://. Copy it from Settings > Database > Connection string, URI mode."
  ["Você colou a string com o [YOUR-PASSWORD] no meio — troque isso pela senha do banco (a que você definiu ao criar o projeto)."]="You pasted the string with [YOUR-PASSWORD] still in it: replace that with the database password (the one you set when creating the project)."
  ["Essa é a 'Direct connection' do Supabase — ela só existe em IPv6 e o VPS é IPv4, então nunca conecta."]="That is the Supabase 'Direct connection': it only exists on IPv6 and the VPS is IPv4, so it never connects."
  ["Volte em Settings > Database e copie a do Session pooler (o host termina em .pooler.supabase.com)."]="Go back to Settings > Database and copy the Session pooler one (the host ends in .pooler.supabase.com)."
  ["Essa connection string é do projeto '{1}', mas a URL que você deu é do projeto '{2}'. Precisam ser o mesmo projeto."]="That connection string is from project '{1}', but the URL you gave is from project '{2}'. They must be the same project."
  ["Não consegui conectar no banco. O Postgres respondeu:"]="I could not connect to the database. Postgres answered:"
  ["O Postgres recusou o certificado TLS: a cadeia dele não está na trust store desta máquina (SELF_SIGNED_CERT_IN_CHAIN)."]="The Postgres TLS certificate was rejected: its chain is not in this machine's trust store (SELF_SIGNED_CERT_IN_CHAIN)."
  ["SUPABASE_SSL_ROOT_CERT já está declarada — confira se o arquivo é o prod-ca-2021.crt oficial do Supabase e se o hostname da connection string bate com o certificado."]="SUPABASE_SSL_ROOT_CERT is already set: check that the file is the official Supabase prod-ca-2021.crt and that the connection string hostname matches the certificate."
  ["Declare SUPABASE_SSL_ROOT_CERT no .env, apontando para a CA oficial do Supabase:"]="Set SUPABASE_SSL_ROOT_CERT in .env, pointing to the official Supabase CA:"
  ["Quase sempre é a senha com caractere especial: na URL ela precisa ser codificada."]="It is almost always a password with a special character: in a URL it must be encoded."
  ["Troque  @ por %40   :  por %3A   /  por %2F   ?  por %3F   #  por %23"]="Replace  @ with %40   :  with %3A   /  with %2F   ?  with %3F   #  with %23"
  ["Senha do banco errada. É a senha do PROJETO (definida ao criá-lo), não a da sua conta Supabase."]="Wrong database password. It is the PROJECT password (set when creating it), not your Supabase account password."
  ["Dá pra redefinir em Settings > Database > Reset database password."]="You can reset it in Settings > Database > Reset database password."
  ["Isso é o problema de IPv6: use a connection string do Session pooler, não a Direct connection."]="This is the IPv6 problem: use the Session pooler connection string, not the Direct connection."
  ["A chave da Anthropic começa com 'sk-ant-'. Pegue em console.anthropic.com > API Keys."]="The Anthropic key starts with 'sk-ant-'. Get it at console.anthropic.com > API Keys."
  ["  ⚠ não consegui checar a chave online; sigo com ela."]="  ⚠ I could not check the key online; I will continue with it."
  ["A Anthropic recusou essa chave (401). Confira se está ativa e se copiou inteira."]="Anthropic rejected that key (401). Check that it is active and that you copied all of it."
  ["  ⚠ a Anthropic respondeu {1} ao testar a chave; sigo com ela."]="  ⚠ Anthropic answered {1} while testing the key; I will continue with it."
  ["A chave da OpenRouter começa com 'sk-or-'. Pegue em openrouter.ai/keys."]="The OpenRouter key starts with 'sk-or-'. Get it at openrouter.ai/keys."
  ["A OpenRouter recusou essa chave (401). Confira se está ativa e se copiou inteira."]="OpenRouter rejected that key (401). Check that it is active and that you copied all of it."
  ["  ⚠ a OpenRouter respondeu {1} ao testar a chave; sigo com ela."]="  ⚠ OpenRouter answered {1} while testing the key; I will continue with it."
  ["A chave da OpenAI começa com 'sk-'. Pegue em platform.openai.com > API keys (ou deixe em branco)."]="The OpenAI key starts with 'sk-'. Get it at platform.openai.com > API keys (or leave it blank)."
  ["A OpenAI recusou essa chave (401). Confira se está ativa e se copiou inteira."]="OpenAI rejected that key (401). Check that it is active and that you copied all of it."
  ["  ⚠ a OpenAI respondeu {1} ao testar a chave; sigo com ela."]="  ⚠ OpenAI answered {1} while testing the key; I will continue with it."
  ["Senha muito curta ({1} caracteres). Use pelo menos 8 — é a senha de admin do seu CRM."]="Password too short ({1} characters). Use at least 8: this is the admin password of your CRM."
  ["Falta {1} (modo --yes exige .env preenchido)."]="{1} is missing (--yes mode needs a filled-in .env)."
  ["A entrada terminou antes de eu receber {1}. Rode o instalador num terminal interativo."]="The input ended before I received {1}. Run the installer in an interactive terminal."
  ["  Esse campo é obrigatório. (digite 'voltar' para refazer a pergunta anterior)"]="  This field is required. (type 'back' to redo the previous question)"
  ["  Esse valor parece ter sido colado 2x seguidas (o campo é secreto e não mostra o que você cola). Cole uma vez só."]="  This value seems to have been pasted twice in a row (the field is secret and does not show what you paste). Paste it once."
  ["  (digite 'voltar' para refazer a pergunta anterior)"]="  (type 'back' to redo the previous question)"
  ["  ✓ recebido ({1} caracteres)"]="  ✓ received ({1} characters)"
  ["Fase"]="Step"
  ["⚠ Docker não está instalado — é o motor que roda o CRM."]="⚠ Docker is not installed: it is the engine that runs the CRM."
  ["  Posso instalar agora? (S/n) "]="  Can I install it now? (Y/n) "
  ["  Instalando (get.docker.com — o instalador oficial). Leva 1-2 minutos…"]="  Installing (get.docker.com, the official installer). It takes 1-2 minutes…"
  ["  Últimas linhas do instalador do Docker:"]="  Last lines of the Docker installer:"
  ["Não consegui instalar o Docker (log em {1}). Rode 'curl -fsSL https://get.docker.com | sh' e tente de novo."]="I could not install Docker (log in {1}). Run 'curl -fsSL https://get.docker.com | sh' and try again."
  ["Docker instalou mas não ficou no PATH. Reabra o terminal e rode de novo."]="Docker was installed but is not in the PATH. Reopen the terminal and run again."
  ["✓ Docker instalado"]="✓ Docker installed"
  ["Sem Docker não dá para seguir. Instale com: curl -fsSL https://get.docker.com | sh"]="I cannot continue without Docker. Install it with: curl -fsSL https://get.docker.com | sh"
  ["'{1}' não encontrado. Instale antes de continuar."]="'{1}' not found. Install it before continuing."
  ["'docker compose' (v2) não encontrado."]="'docker compose' (v2) not found."
  ["O daemon do Docker não está rodando (ou seu usuário não tem permissão)."]="The Docker daemon is not running (or your user does not have permission)."
  ["✓ docker, git, openssl, curl ok"]="✓ docker, git, openssl, curl ok"
  ["⚠ Este servidor tem ~{1}MB de RAM. O CRM sobe, mas fica no limite:"]="⚠ This server has ~{1}MB of RAM. The CRM starts, but at the limit:"
  ["  são 7 contêineres e o WhatsApp usa ~150MB por número conectado."]="  there are 7 containers and WhatsApp uses ~150MB per connected number."
  ["  Adicione swap antes de operar — ver docs/runbooks/waha-hostgator.md."]="  Add swap before going live: see docs/runbooks/waha-hostgator.md."
  ["✓ rodando dentro do repositório"]="✓ running inside the repository"
  ["✓ repositório em ./{1}"]="✓ repository in ./{1}"
  ["Clonando {1} ..."]="Cloning {1} ..."
  ["Instalação interrompida para não derrubar o CRM que já está no ar nesta VPS."]="Installation stopped so it does not bring down the CRM already running on this VPS."
  ["✓ .env existente carregado"]="✓ existing .env loaded"
  ["✓ retomando: {1} resposta(s) guardadas da tentativa anterior"]="✓ resuming: {1} answer(s) saved from the previous attempt"
  ["  (para responder tudo de novo do zero: rm {1})"]="  (to answer everything again from zero: rm {1})"
  ["  (o token do Supabase é de conta e nunca entra no rascunho: ele é perguntado de novo. Enter pula)"]="  (the Supabase token belongs to your account and is never saved in the draft: it is asked again. Enter skips it)"
  ["  (as portas 80/443 já estão com esta instalação — seguindo)"]="  (ports 80/443 already belong to this installation: continuing)"
  ["⚠ As portas {1} estão ocupadas, mas NENHUM contêiner as publica."]="⚠ Ports {1} are in use, but NO container publishes them."
  ["  O único Traefik em modo host aqui é '{1}'{2}."]="  The only Traefik in host mode here is '{1}'{2}."
  ["  O único Traefik em modo host aqui é '{1}'{2},"]="  The only Traefik in host mode here is '{1}'{2},"
  ["  Em modo host o Docker não mostra as portas, então não consigo PROVAR que é ele"]="  In host mode Docker does not show the ports, so I cannot PROVE that it is the one"
  ["  quem atende o seu domínio — poderia ser um nginx/apache instalado no servidor."]="  serving your domain: it could be an nginx/apache installed on the server."
  ["  Se for ele, o CRM sai publicado por ele e tudo funciona."]="  If it is, the CRM is published through it and everything works."
  ["  Se não for, o site vai subir e não responder — sem erro nenhum na tela."]="  If it is not, the site will start and not answer, with no error on screen."
  ["  É o '{1}' que atende o seu site? (s/N) "]="  Is '{1}' the one serving your site? (y/N) "
  ["Ok, não vou arriscar. Descubra quem está com as portas 80/443 (ex.: 'ss -ltnp | grep :80')
e, se for mesmo um Traefik, ponha REVERSE_PROXY=traefik no .env e rode de novo."]="Ok, I will not risk it. Find out what uses ports 80/443 (e.g. 'ss -ltnp | grep :80')
and, if it really is a Traefik, set REVERSE_PROXY=traefik in .env and run again."
  ["✖ As portas {1} estão ocupadas, mas NENHUM contêiner as publica."]="✖ Ports {1} are in use, but NO container publishes them."
  ["  e em modo host o Docker não mostra porta — não dá para provar que é ele quem atende."]="  and in host mode Docker shows no port, so I cannot prove it is the one answering."
  ["  Publicar o CRM atrás do proxy errado instala 'com sucesso' um site que não responde,"]="  Publishing the CRM behind the wrong proxy 'successfully' installs a site that does not answer,"
  ["  então em modo --yes eu paro aqui em vez de chutar."]="  so in --yes mode I stop here instead of guessing."
  ["  É esse Traefik mesmo? Ponha no .env e rode de novo:"]="  Is it really that Traefik? Set this in .env and run again:"
  ["  Não é? Confira quem está com as portas: ss -ltnp | grep -E ':80|:443'"]="  It is not? Check what uses the ports: ss -ltnp | grep -E ':80|:443'"
  ["Não consigo identificar com certeza o dono das portas {1} em modo --yes."]="I cannot tell for sure what owns ports {1} in --yes mode."
  ["⚠ Detectei um Traefik já rodando neste VPS (contêiner '{1}', ocupando 80/443)."]="⚠ I found a Traefik already running on this VPS (container '{1}', using 80/443)."
  ["  Vou publicar o CRM através dele em vez de subir um proxy próprio —"]="  I will publish the CRM through it instead of starting a separate proxy:"
  ["  desligar o Traefik quebraria o que a sua hospedagem instalou."]="  turning Traefik off would break what your hosting installed."
  ["✖ Já existe um DeskcommCRM NO AR nesta VPS, instalado em {1}."]="✖ Medbandhu is already RUNNING on this VPS, installed in {1}."
  ["  Esta pasta ({1}) é outra cópia do repo. As duas se chamam"]="  This folder ({1}) is another copy of the repo. Both are called"
  ["  DeskcommCRM, então o Docker dá às duas o MESMO nome de projeto"]="  Medbandhu, so Docker gives both the SAME project name"
  ["  ('{1}') — e instalar aqui recriaria os contêineres daquela."]="  ('{1}'), and installing here would recreate the other one's containers."
  ["  Na prática: o CRM que está no ar passaria a rodar com o .env DESTA pasta"]="  In practice: the running CRM would start using the .env of THIS folder"
  ["  (outro banco, outras chaves), e as conexões de WhatsApp cairiam."]="  (another database, other keys), and the WhatsApp connections would drop."
  ["  Quer atualizar o que já existe? Use aquela pasta:"]="  Want to update the existing one? Use that folder:"
  ["  Quer mesmo uma SEGUNDA instalação nesta VPS? Ela precisa de nome de"]="  Really want a SECOND installation on this VPS? It needs its own project"
  ["  projeto e domínio próprios — ponha no .env desta pasta, antes de rodar:"]="  name and domain: set these in this folder's .env before running:"
  ["Instalação interrompida para não derrubar o DeskcommCRM que está no ar em {1}."]="Installation stopped so it does not bring down the Medbandhu running in {1}."
  ["✖ As portas {1} já estão ocupadas {2}."]="✖ Ports {1} are already in use {2}."
  ["✖ A porta {1} já está ocupada {2}."]="✖ Port {1} is already in use {2}."
  ["  O CRM precisa dessas duas portas para publicar o site com HTTPS. Subir um"]="  The CRM needs these two ports to publish the site with HTTPS. Starting a"
  ["  segundo proxy nelas não funciona: o Docker recusa e a instalação para."]="  second proxy on them does not work: Docker refuses and the installation stops."
  ["  Como resolver, na ordem do mais provável:"]="  How to fix it, most likely first:"
  ["  1. Já é outro DeskcommCRM neste servidor? Então use aquele — entre na"]="  1. Is it another Medbandhu installation on this server? Then use that one: go to"
  ["     pasta dele e rode: bash hostgator-setup-kit/update.sh"]="     its folder and run: bash hostgator-setup-kit/update.sh"
  ["  2. Não usa mais o que está ocupando? Desligue e rode este instalador de novo:"]="  2. No longer use what is on those ports? Stop it and run this installer again:"
  ["       docker stop {1}"]="       docker stop {1}"
  ["  3. Quer manter os dois no ar? Aí o CRM tem de sair por um proxy só, e isso"]="  3. Want to keep both running? Then the CRM must go through a single proxy, and that"
  ["     é configuração manual — o kit automatiza esse caminho apenas para"]="     is manual setup: the kit only automates it for"
  ["     Traefik (ponha REVERSE_PROXY=traefik no .env)."]="     Traefik (set REVERSE_PROXY=traefik in .env)."
  ["Libere as portas {1} (ou use a instalação que já existe) e rode de novo."]="Free ports {1} (or use the existing installation) and run again."
  ["Libere a porta {1} (ou use a instalação que já existe) e rode de novo."]="Free port {1} (or use the existing installation) and run again."
  ["Criando o projeto Supabase automaticamente"]="Creating the Supabase project automatically"
  ["Não consegui criar o projeto Supabase. Crie no painel e rode de novo sem SUPABASE_ACCESS_TOKEN."]="I could not create the Supabase project. Create it in the dashboard and run again without SUPABASE_ACCESS_TOKEN."
  ["O provisionamento não devolveu as 4 credenciais. Crie o projeto no painel e rode de novo sem SUPABASE_ACCESS_TOKEN."]="The setup did not return the 4 credentials. Create the project in the dashboard and run again without SUPABASE_ACCESS_TOKEN."
  ["✓ Supabase pronto — as 4 credenciais entraram sozinhas"]="✓ Supabase ready: the 4 credentials were filled in automatically"
  ["Qual inteligência artificial vai atender seus clientes?"]="Which AI will answer your customers?"
  ["[1] OpenRouter  — uma chave, centenas de modelos de vários fabricantes."]="[1] OpenRouter  - one key, hundreds of models from many companies."
  ["O caminho mais simples para experimentar. (openrouter.ai/keys)"]="The simplest way to try things out. (openrouter.ai/keys)"
  ["[2] Anthropic   — o Claude. É o que melhor segue instruções longas e usa"]="[2] Anthropic   - Claude. The best at following long instructions and using"
  ["as ferramentas do CRM. (console.anthropic.com)"]="the CRM tools. (console.anthropic.com)"
  ["[3] OpenAI      — o GPT. (platform.openai.com/api-keys)"]="[3] OpenAI      - GPT. (platform.openai.com/api-keys)"
  ["Dá para trocar depois, e por parte do sistema, em Agente de IA → Provedores."]="You can change it later, per part of the system, in AI agent → Providers."
  ["Escolha (Enter = {1}): "]="Choose (Enter = {1}): "
  ["Digite 1, 2 ou 3."]="Type 1, 2 or 3."
  ["pelo contêiner '{1}'{2}"]="by the container '{1}'{2}"
  ["por um programa do próprio servidor"]="by a program on the server itself"
  ["⚠ A versão {1} ainda não tem as três imagens publicadas."]="⚠ Version {1} does not have all three images published yet."
  ["mais recente"]="latest"
  ["  Instalando pelo canal 'stable' (a última versão completa)."]="  Installing from the 'stable' channel (the last complete version)."
  ["⚠ As imagens do worker e do agendador ainda não estão publicadas."]="⚠ The worker and scheduler images are not published yet."
  ["  Elas serão construídas neste servidor — leva alguns minutos a mais."]="  They will be built on this server: it takes a few more minutes."
  ["  Rode 'bash hostgator-setup-kit/update.sh' quando a próxima versão sair."]="  Run 'bash hostgator-setup-kit/update.sh' when the next version is out."
  ["⚠ Não consegui descobrir a última versão publicada (rede?)."]="⚠ I could not find the latest published version (network?)."
  ["  Instalando pelo canal 'latest'. Depois rode: bash hostgator-setup-kit/update.sh"]="  Installing from the 'latest' channel. Later, run: bash hostgator-setup-kit/update.sh"
  ["✖ Não há release numérica completa para ARM64, ou a WAHA escolhida não oferece ARM64."]="✖ There is no complete numbered release for ARM64, or the chosen WAHA does not support ARM64."
  ["  Confira registry, visibilidade das quatro imagens e WAHA_IMAGE; depois repita."]="  Check the registry, the visibility of the four images and WAHA_IMAGE; then try again."
  ["Domínio do CRM (ex: crm.suaempresa.com.br)"]="CRM domain (e.g. crm.yourclinic.com)"
  ["Seu e-mail (avisos de SSL)"]="Your email (SSL notices)"
  ["Imagem Docker do app"]="Docker image of the app"
  ["Supabase Project URL (Settings > API)"]="Supabase Project URL (Settings > API)"
  ["Supabase anon key (Settings > API)"]="Supabase anon key (Settings > API)"
  ["Supabase service_role key (Settings > API)"]="Supabase service_role key (Settings > API)"
  ["Supabase connection string — Session pooler, modo URI (Settings > Database)"]="Supabase connection string: Session pooler, URI mode (Settings > Database)"
  ["Token de acesso do Supabase — configura os links de e-mail (supabase.com/dashboard/account/tokens). NÃO fica salvo. Enter pula"]="Supabase access token: sets up the email links (supabase.com/dashboard/account/tokens). It is NOT saved. Enter skips"
  ["Chave da OpenRouter — a IA que atende (openrouter.ai/keys; Enter pula: dá para cadastrar depois pela tela, em IA › Credenciais)"]="OpenRouter key: the AI that answers (openrouter.ai/keys; Enter skips: you can add it later on screen, in AI › Credentials)"
  ["Chave da OpenAI — a IA que atende (platform.openai.com/api-keys; Enter pula: dá para cadastrar depois pela tela, em IA › Credenciais)"]="OpenAI key: the AI that answers (platform.openai.com/api-keys; Enter skips: you can add it later on screen, in AI › Credentials)"
  ["Chave da Anthropic — a IA que atende (console.anthropic.com; Enter pula: dá para cadastrar depois pela tela, em IA › Credenciais)"]="Anthropic key: the AI that answers (console.anthropic.com; Enter skips: you can add it later on screen, in AI › Credentials)"
  ["Chave da OpenAI — para ouvir áudios; a base de conhecimento aceita OpenRouter (Enter pula: dá para cadastrar depois pela tela, em IA › Credenciais)"]="OpenAI key: to understand voice messages; the knowledge base also accepts OpenRouter (Enter skips: you can add it later on screen, in AI › Credentials)"
  ["E-mail do primeiro admin (dono)"]="Email of the first admin (owner)"
  ["Senha do primeiro admin (mínimo 8 caracteres)"]="Password of the first admin (at least 8 characters)"
  ["Nome que aparece na interface (Enter para o padrão)"]="Name shown in the interface (Enter for the default)"
  ["Idioma do sistema — 1) Português  2) Español  3) English  4) Français (Enter = Português)"]="System language: 1) Português  2) Español  3) English  4) Français (Enter = default)"
  ["Cor da sua marca em hex, ex.: #7a5cd6 (Enter usa a cor do sistema)"]="Your brand color in hex, e.g. #7a5cd6 (Enter uses the system color)"
  ["E-mail de suporte que SEUS clientes veem (Enter pula)"]="Support email that YOUR customers see (Enter skips)"
  ["Chave da Resend — envia convite e e-mail de LGPD (resend.com/api-keys; Enter pula: dá para configurar depois, em Admin → E-mail)"]="Resend key: sends invites and privacy emails (resend.com/api-keys; Enter skips: you can set it later, in Admin → Email)"
  ["Remetente dos e-mails, de um domínio verificado na Resend (Enter pula)"]="Email sender, from a domain verified in Resend (Enter skips)"
  ["Dica: em qualquer pergunta, digite 'voltar' para refazer a anterior."]="Tip: at any question, type 'back' to redo the previous one."
  ["A chave da OpenAI é opcional, mas sem ela a IA não ouve áudio nem consulta a base de conhecimento."]="The OpenAI key is optional, but without it the AI cannot listen to audio or use the knowledge base."
  ["  Essa já é a primeira pergunta."]="  This is already the first question."
  ["Confira antes de eu escrever a configuração:"]="Check this before I write the configuration:"
  ["(vazio)"]="(empty)"
  ["Está tudo certo? (Enter = continuar / número = corrigir): "]="Is everything right? (Enter = continue / number = fix it): "
  ["Digite o número do item que quer corrigir, ou Enter para continuar."]="Type the number of the item you want to fix, or Enter to continue."
  ["Número fora da lista."]="That number is not on the list."
  ["✖ {1} inválido:"]="✖ {1} is invalid:"
  ["Corrija o .env e rode de novo."]="Fix .env and run again."
  ["✓ segredos prontos"]="✓ secrets ready"
  ["  (o Traefik roda em modo host, então o CRM publica numa rede própria: {1})"]="  (Traefik runs in host mode, so the CRM publishes on its own network: {1})"
  ["O seu Traefik está em mais de uma rede Docker ({1}) e não sei por qual ele alcança os sites.
Ponha TRAEFIK_NETWORK=<nome> no .env com a rede certa antes de tentar de novo."]="Your Traefik is on more than one Docker network ({1}) and I do not know which one it uses to reach the sites.
Set TRAEFIK_NETWORK=<name> in .env with the right network before trying again."
  ["Não consegui descobrir a rede Docker do seu Traefik. Rode 'docker network ls',
identifique a rede dele e ponha TRAEFIK_NETWORK=<nome> no .env antes de tentar de novo."]="I could not find your Traefik's Docker network. Run 'docker network ls',
find its network and set TRAEFIK_NETWORK=<name> in .env before trying again."
  ["  (entrypoints do seu Traefik: {1} para HTTP, {2} para HTTPS)"]="  (your Traefik entrypoints: {1} for HTTP, {2} for HTTPS)"
  ["Telemetria de erros (opcional)"]="Error reports (optional)"
  ["Podemos receber os relatórios de ERRO desta instalação (stack trace) para"]="We can receive ERROR reports from this installation (stack traces) to"
  ["corrigir bugs que afetam todo mundo. CPF, telefone e e-mail são substituídos,"]="fix bugs that affect everyone. CPF, phone and email are replaced,"
  ["cabeçalhos sensíveis removidos e tokens de webhook/convite redigidos da URL."]="sensitive headers removed and webhook/invite tokens hidden from the URL."
  ["Não há rastreamento de desempenho nem gravação contínua da sessão."]="There is no performance tracking and no continuous session recording."
  ["O relatório pode incluir uma gravação dos instantes antes do erro,"]="The report may include a recording of the moments before the error,"
  ["com texto e mídia mascarados."]="with text and media masked."
  ["Você pode mudar depois no .env, a qualquer momento."]="You can change this later in .env, at any time."
  ["  Enviar relatórios de erro anonimizados? (s/N) "]="  Send anonymized error reports? (y/N) "
  ["✓ Telemetria de erros ligada — obrigado, isso ajuda o projeto."]="✓ Error reports on. Thank you, this helps the project."
  ["✓ Telemetria desligada — nada será enviado."]="✓ Error reports off: nothing will be sent."
  ["Canal de recados (só para informar)"]="Notices channel (for your information)"
  ["Este sistema tem um canal de recados de quem o mantém: avisos sobre o sistema"]="This system has a notices channel from its maintainers: notices about the system"
  ["e oportunidades de parceiros (conteúdo comercial). Só quem administra vê."]="and partner offers (commercial content). Only administrators see it."
  ["Quando ativo, ele baixa um arquivo de recados do GitHub (o pedido não leva"]="When active, it downloads a notices file from GitHub (the request carries no"
  ["nome, conversa, cliente nem a versão) e só começa depois do aviso de estreia"]="name, conversation, customer or version) and only starts after a first notice"
  ["no topo da tela. Para desligar: Configurações › Recados, ou"]="at the top of the screen. To turn it off: Settings › Notices, or"
  ["RECADOS_GERAL=desligado no .env."]="RECADOS_GERAL=desligado in .env."
  ["Nesta versão o canal ainda não está ativo: não baixa nem mostra nada."]="In this version the channel is not active yet: it downloads and shows nothing."
  ["Escrevendo .env"]="Writing .env"
  ["→ preservando {1} variável(is) que você acrescentou à mão"]="→ keeping {1} variable(s) you added by hand"
  ["⚠ APP_IMAGE está pinado por digest."]="⚠ APP_IMAGE is pinned by digest."
  ["  O worker e o scheduler ficam em 'stable' — ajuste WORKER_IMAGE/SCHEDULER_IMAGE"]="  The worker and scheduler stay on 'stable': adjust WORKER_IMAGE/SCHEDULER_IMAGE"
  ["  no .env se você precisa deles num digest específico também."]="  in .env if you need them on a specific digest too."
  ["✓ .env escrito (permissão 600)"]="✓ .env written (permission 600)"
  ["Conferindo DNS de {1}"]="Checking the DNS of {1}"
  ["✓ {1} → {2} (aponta pra este VPS)"]="✓ {1} → {2} (points to this VPS)"
  ["⚠ {1} resolve para '{2}' e o IP deste VPS é '{3}'."]="⚠ {1} resolves to '{2}' and the IP of this VPS is '{3}'."
  ["desconhecido"]="unknown"
  ["  O SSL (Let's Encrypt) só será emitido quando o A-record apontar pra cá."]="  SSL (Let's Encrypt) is only issued when the A record points here."
  ["  No painel do seu domínio, crie um registro A apontando {1}"]="  In your domain's panel, create an A record pointing {1}"
  ["  para {1}. Costuma valer em poucos minutos."]="  to {1}. It usually takes effect within a few minutes."
  ["o IP deste servidor"]="this server's IP"
  ["  Enter = conferir de novo"]="  Enter = check again"
  ["  c     = continuar assim mesmo (o site sobe sem cadeado até o DNS valer)"]="  c     = continue anyway (the site starts without the padlock until DNS works)"
  ["  s     = sair e voltar depois (o que você já respondeu fica guardado)"]="  s     = stop and come back later (your answers so far are saved)"
  ["  Seguindo sem o DNS pronto — lembre de apontar o A-record."]="  Continuing without DNS ready: remember to point the A record."
  ["Ajuste o A-record de {1} para {2} e rode o instalador de novo."]="Point the A record of {1} to {2} and run the installer again."
  ["✓ {1} → {2} (agora aponta pra este VPS)"]="✓ {1} → {2} (now points to this VPS)"
  ["  Ainda não propagou. Dá pra esperar e tentar de novo."]="  It has not spread yet. You can wait and try again."
  ["Aplicando o schema no Supabase (baseline.sql)"]="Applying the schema to Supabase (baseline.sql)"
  ["✓ extensões (vector, citext, pg_trgm) habilitadas no public"]="✓ extensions (vector, citext, pg_trgm) enabled in public"
  ["⚠ não consegui habilitar as extensões — o schema pode falhar abaixo."]="⚠ I could not enable the extensions: the schema may fail below."
  ["  Supabase próprio? Criar extensão exige o dono do banco: rode de novo com"]="  Your own Supabase? Creating extensions needs the database owner: run again with"
  ["• schema já existe — re-aplicando em modo update (erros 'já existe' são esperados e ficam no log)"]="• schema already exists: applying again in update mode ('already exists' errors are expected and stay in the log)"
  ["✓ schema re-aplicado (apêndice de migrations incluído)"]="✓ schema applied again (migrations appendix included)"
  ["⚠ Erros no banco que NÃO são os esperados (log completo: {1}):"]="⚠ Database errors that are NOT the expected ones (full log: {1}):"
  ["✓ schema aplicado (log: {1})"]="✓ schema applied (log: {1})"
  ["baseline falhou num banco NOVO — o schema ficaria incompleto (sem RLS). Log completo: {1}
     Se o erro fala em permissão: o baseline exige o DONO do banco. Num Supabase próprio,
     rode de novo com SUPABASE_DB_ADMIN_URL='postgresql://<dono>:<senha>@<host>:5432/postgres'
     — ela roda só o schema e NÃO é gravada no .env dos contêineres."]="baseline failed on a NEW database: the schema would be incomplete (without RLS). Full log: {1}
     If the error mentions permission: the baseline needs the database OWNER. On your own Supabase,
     run again with SUPABASE_DB_ADMIN_URL='postgresql://<owner>:<password>@<host>:5432/postgres'
     (it only runs the schema and is NOT saved in the containers' .env)."
  ["✓ verificação: {1} tabelas no schema public"]="✓ check: {1} tables in the public schema"
  ["⚠ verificação: só {1} tabelas no schema public — confira {2}"]="⚠ check: only {1} tables in the public schema: see {2}"
  ["⚠ supabase/baseline.sql não encontrado — pulei (aplique o schema manualmente)."]="⚠ supabase/baseline.sql not found: skipped (apply the schema by hand)."
  ["FALTA UM PASSO, e ele é no painel do Supabase"]="ONE STEP IS MISSING, in the Supabase dashboard"
  ["Os e-mails de acesso (esqueci minha senha, confirmação de cadastro e"]="The access emails (forgot my password, sign-up confirmation and"
  ["aceite de convite) ainda não levam para este app. Sem este passo,"]="invite acceptance) do not lead to this app yet. Without this step,"
  ["ninguém consegue redefinir a própria senha."]="nobody can reset their own password."
  ["O que o passo automático encontrou:"]="What the automatic step found:"
  ["Em https://supabase.com/dashboard → seu projeto → Authentication →"]="At https://supabase.com/dashboard → your project → Authentication →"
  ["URL Configuration, preencha:"]="URL Configuration, fill in:"
  ["Depois é só salvar — não precisa reiniciar nada aqui."]="Then just save: nothing needs restarting here."
  ["Para o instalador fazer isso sozinho da próxima vez, rode"]="For the installer to do this by itself next time, run"
  ["acesso quando ele perguntar (supabase.com/dashboard/account/tokens)."]="token when it asks (supabase.com/dashboard/account/tokens)."
  ["FALTA UM PASSO, no SEU Supabase"]="ONE STEP IS MISSING, in YOUR Supabase"
  ["Os e-mails de acesso (confirmar cadastro e redefinir senha) ainda saem no"]="The access emails (confirm sign-up and reset password) still use the"
  ["modelo padrão do GoTrue. O link desse modelo NÃO fecha a sessão quando o"]="default GoTrue template. The link in that template does NOT sign the person in when"
  ["clique vem do webmail — a conta é confirmada e a pessoa entra sem"]="clicked from webmail: the account is confirmed and the person enters without"
  ["organização e sem menu."]="an organization and without a menu."
  ["Como o seu Supabase é próprio, não há painel na nuvem nem API para isto:"]="Since this is your own Supabase, there is no cloud dashboard or API for this:"
  ["Acrescente ao compose DELE — não a este:"]="Add this to ITS compose file, not to this one:"
  ["Tem de ser URL http(s)."]="It must be an http(s) URL."
  ["O GoTrue cola no fim do SITE_URL tudo o que não"]="GoTrue appends to SITE_URL anything that does not"
  ["receber a tela de login dentro do e-mail."]="receive the login screen inside the email."
  ["Depois reinicie só o auth do seu Supabase e confira aqui com:"]="Then restart only your Supabase auth and check here with:"
  ["A IA ainda não atende — falta cadastrar a chave"]="The AI does not answer yet: the key is missing"
  ["Você deixou a chave de IA para depois, e o CRM está no ar sem ela. O que"]="You left the AI key for later, and the CRM is running without it. What does"
  ["ainda não funciona é o agente: ele responde quando uma credencial existir."]="not work yet is the agent: it answers once a credential exists."
  ["Quando tiver a chave da {1}, cadastre em:"]="When you have the {1} key, add it at:"
  ["A chave fica CIFRADA no banco — não precisa mexer no .env nem reiniciar nada."]="The key is stored ENCRYPTED in the database: no need to edit .env or restart anything."
  ["O envio de e-mail ainda não funciona"]="Sending email does not work yet"
  ["Você deixou a chave da Resend para depois e não preencheu um SMTP. O CRM"]="You left the Resend key for later and did not fill in SMTP. The CRM"
  ["está no ar; o que não sai é o convite para a equipe e o e-mail com o PDF"]="is running; what is not sent is the team invite and the email with the"
  ["de LGPD."]="privacy PDF."
  ["Para ligar, cadastre em Admin → E-mail o servidor SMTP próprio ou o"]="To turn it on, add your own SMTP server or the external service"
  ["serviço externo (Resend). O que a tela salva fica CIFRADO no banco e"]="(Resend) in Admin → Email. What you save on screen is stored ENCRYPTED in the"
  ["prevalece sobre o .env."]="database and overrides .env."
  ["No SEU Supabase, os e-mails de acesso (senha, cadastro) também saem pelo"]="On YOUR Supabase, the access emails (password, sign-up) also go through the"
  ["SMTP do CRM. Depois de salvar na tela, rode:"]="CRM's SMTP. After saving on screen, run:"
  ["✓ dono criado e promovido a super-admin"]="✓ owner created and promoted to super admin"
  ["Não consegui promover o admin. Confira a service_role key, a URL e a connection string do Supabase.
     Este passo lê auth.users e escreve em public: num Supabase próprio ele precisa do dono do
     banco — declare SUPABASE_DB_ADMIN_URL e rode de novo."]="I could not promote the admin. Check the Supabase service_role key, URL and connection string.
     This step reads auth.users and writes to public: on your own Supabase it needs the database
     owner. Set SUPABASE_DB_ADMIN_URL and run again."
  ["Colocando o CRM no ar"]="Starting the CRM"
  ["Puxando a imagem e subindo os serviços"]="Downloading the image and starting the services"
  ["⚠ Não consegui puxar todas as imagens do registro."]="⚠ I could not download every image from the registry."
  ["  Sigo assim mesmo: o que faltar é construído aqui (mais lento, mesmo resultado)."]="  I will continue anyway: what is missing is built here (slower, same result)."
  ["Não coloquei o CRM no ar: {1} A construção local segue fechada por padrão, e numa instalação não há versão anterior para onde voltar. Para construir as imagens aqui DE PROPÓSITO (mais lento, exige memória): {2}"]="I did not start the CRM: {1} Building locally is off by default, and a new installation has no previous version to go back to. To build the images here ON PURPOSE (slower, needs memory): {2}"
  ["a construção local foi desligada por você mesmo nesta execução (DESKCOMM_BUILD_LOCAL={1}), e o portão obedece — tire a variável ou troque o valor por 1 para construir de propósito."]="you turned off local building yourself for this run (DESKCOMM_BUILD_LOCAL={1}), and that is respected: remove the variable or set it to 1 to build on purpose."
  ["o plugin buildx do Docker não está instalado nesta VPS, e é com ele que confiro se a versão {1} está publicada — sem ele a sonda falha nas quatro imagens e o veredito sai como 'registro fora', o diagnóstico errado para uma VPS cuja rede está boa. Instale o pacote {2} e rode este install.sh de novo."]="the Docker buildx plugin is not installed on this VPS, and I use it to check whether version {1} is published. Without it the check fails for all four images and looks like 'registry down', the wrong diagnosis for a VPS with a working network. Install the {2} package and run this install.sh again."
  ["o registro de imagens não respondeu para a versão {1} (DNS/rede, ou a tag ainda sem nenhuma imagem publicada — de fora os dois se parecem, e o kit não adivinha pelo texto do erro). Sem resposta do registro a construção aqui gastaria a memória desta VPS à toa, que é o defeito da #1955. Rode este install.sh de novo em alguns minutos."]="the image registry did not answer for version {1} (DNS/network, or no image published for this tag yet: from outside both look the same, and the kit does not guess from the error text). Without an answer, building here would waste this VPS's memory, which is defect #1955. Run this install.sh again in a few minutes."
  ["Não coloquei o CRM no ar: nem as imagens prontas desta versão nem a construção aqui funcionaram. O erro está logo acima; para reproduzir só a construção: {1}"]="I did not start the CRM: neither the ready-made images for this version nor building here worked. The error is just above; to repeat only the build: {1}"
  ["✓ containers no ar"]="✓ containers running"
  ["  (as três imagens desta versão foram construídas aqui nesta VPS: as prontas"]="  (the three images for this version were built on this VPS: the ready-made ones"
  ["   não servem para a arquitetura dela. É mais lento e não precisa de nada manual.)"]="   do not fit its architecture. It is slower and needs nothing manual.)"
  ["Aguardando o app ficar saudável"]="Waiting for the app to become healthy"
  ["✓ app no ar e saudável"]="✓ app running and healthy"
  ["⚠ os contêineres subiram, mas o app não respondeu que está saudável."]="⚠ the containers started, but the app did not report that it is healthy."
  ["  última resposta: {1}"]="  last answer: {1}"
  ["Semeando o catálogo de modelos de IA"]="Loading the AI model catalog"
  ["✓ catálogo de modelos semeado"]="✓ model catalog loaded"
  ["⚠ não consegui semear o catálogo de modelos agora; o agendador tenta de novo às 04:15 UTC."]="⚠ I could not load the model catalog now; the scheduler tries again at 04:15 UTC."
  ["  detalhe: {1}"]="  detail: {1}"
  ["Ativando as automações"]="Turning on automations"
  ["Quase lá — falta o app responder"]="Almost there: the app still has to answer"
  ["A configuração está salva e os contêineres estão no ar. Você NÃO precisa"]="The configuration is saved and the containers are running. You do NOT need to"
  ["refazer nada — falta o app dizer que está saudável."]="redo anything: the app still has to report that it is healthy."
  ["O motivo mais comum é uma chave faltando ou errada no .env. O log diz qual:"]="The most common reason is a missing or wrong key in .env. The log says which:"
  ["procure por: [env] Falha de validação"]="look for: [env] Falha de validação"
  ["Diagnóstico completo dos serviços:"]="Full diagnosis of the services:"
  ["Depois de corrigir o .env, é só subir de novo (nada é perdido):"]="After fixing .env, just start it again (nothing is lost):"
  ["Travou? Leve o log para a comunidade — tem gente que já passou por isso:"]="Stuck? Take the log to the community: others have been through this:"
  ["Quase lá — falta o cadeado (HTTPS) do seu domínio"]="Almost there: your domain's padlock (HTTPS) is missing"
  ["refazer nada — o certificado de {1} ainda não saiu."]="redo anything: the certificate for {1} has not been issued yet."
  ["Isso leva alguns minutos depois que o domínio aponta para esta VPS."]="It takes a few minutes after the domain points to this VPS."
  ["Espere alguns minutos e confira (o certo é responder 307):"]="Wait a few minutes and check (the right answer is 307):"
  ["Quando der 307, rode de novo o mesmo comando de instalação: ele confere"]="When it returns 307, run the same installation command again: it checks"
  ["o que falta e termina, sem apagar nada."]="what is missing and finishes, without deleting anything."
  ["  Telemetria: DESLIGADA — nenhum relatório de erro sai desta instalação."]="  Error reports: OFF. No error report leaves this installation."
  ["  Para ligar, ponha SENTRY_DSN=comunidade (ou o seu DSN) no .env e rode: {1}"]="  To turn them on, set SENTRY_DSN=comunidade (or your own DSN) in .env and run: {1}"
  ["  Telemetria: LIGADA — só relatórios de erro anonimizados vão ao Sentry do"]="  Error reports: ON. Only anonymized error reports go to the project's"
  ["  projeto. Para desligar, ponha SENTRY_DSN='off' no .env e rode: {1}"]="  Sentry. To turn them off, set SENTRY_DSN='off' in .env and run: {1}"
  ["Instalação concluída!"]="Installation complete!"
  ["Acesse:"]="Open:"
  ["(o SSL leva ~1min pra emitir no primeiro acesso)"]="(SSL takes ~1 min to be issued on the first visit)"
  ["Faça login com:"]="Log in with:"
  ["e-mail:"]="email:"
  ["senha:"]="password:"
  ["(a que você definiu)"]="(the one you set)"
  ["(a que você definiu ou a de OWNER_PASSWORD no .env da pasta do CRM)"]="(the one you set, or OWNER_PASSWORD in the .env of the CRM folder)"
  ["Conecte o WhatsApp (2º passo do onboarding):"]="Connect WhatsApp (2nd onboarding step):"
  ["Deixe o WhatsApp JÁ ABERTO em Configurações → Aparelhos conectados"]="Have WhatsApp ALREADY OPEN at Settings → Linked devices"
  ["antes de abrir a tela — o QR code vale só uns minutos. Se expirar,"]="before opening the screen: the QR code lasts only a few minutes. If it expires,"
  ["A verificação em duas etapas é OPCIONAL: quem quiser liga em"]="Two-step verification is OPTIONAL: turn it on in"
  ["Configurações → Segurança (guarde os códigos de recuperação)."]="Settings → Security (keep the recovery codes safe)."
  ["Perdeu o celular?"]="Lost your phone?"
  ["A comunidade"]="The community"
  ["É gratuita: dúvidas, o que outras pessoas montaram e quem roda este CRM:"]="It is free: questions, what others have built and people who run this CRM:"
  ["Comunidade paga do criador do projeto: {1}"]="Paid community of the project's creator: {1}"
  ["Comandos úteis:"]="Useful commands:"
  ["ver logs:"]="see logs:"
  ["reiniciar:"]="restart:"
  ["atualizar:"]="update:"
  ["backup:"]="backup:"
  ["trocar config:"]="change settings:"
  ["(mostra tudo o que você respondeu e deixa corrigir por número)"]="(shows everything you answered and lets you fix it by number)"
  ["recomeçar:"]="start over:"
  ["(derruba tudo; depois rode o install.sh de novo)"]="(shuts everything down; then run install.sh again)"
  ["Uma ajuda de 10 segundos"]="A 10-second favor"
  ["O DeskcommCRM é gratuito e aberto. Quando o CRM abrir aí, deixe uma"]="The original project, DeskcommCRM, is free and open. When the CRM opens, leave a"
  ["estrela no GitHub: abra o link abaixo, entre na sua conta (criar é"]="star on GitHub: open the link below, sign in (an account is"
  ["grátis) e clique em ☆ Star, no topo da página."]="free) and click ☆ Star at the top of the page."
  ["A estrela faz o projeto aparecer para mais gente. Não muda nada na"]="The star helps more people find the project. It changes nothing in"
  ["sua instalação e não custa nada."]="your installation and costs nothing."
  ["Verificando dependências"]="Checking requirements"
  ["Localizando o projeto"]="Finding the project"
  ["Configuração"]="Configuration"
  ["Gerando segredos"]="Generating secrets"
  ["Criando o primeiro admin ({1})"]="Creating the first admin ({1})"
  ["Preparando o servidor"]="Preparing the server"
  ["Suas informações"]="Your information"
  ["Banco de dados e domínio"]="Database and domain"
  ["conferindo"]="checking"
  ["desconhecida"]="unknown"
  ["Conferindo a rota pública do Supabase no Traefik"]="Checking the public Supabase route in Traefik"
  ["✓ a rota pública /auth/v1/* chega ao GoTrue do Supabase (o Traefik está publicando as APIs)"]="✓ the public route /auth/v1/* reaches Supabase GoTrue (Traefik is publishing the APIs)"
  ["Não sei sondar a rota pública do Supabase sem a URL do domínio e a anon key. Confira NEXT_PUBLIC_SUPABASE_URL e NEXT_PUBLIC_SUPABASE_ANON_KEY no .env."]="I cannot check the public Supabase route without the domain URL and the anon key. Check NEXT_PUBLIC_SUPABASE_URL and NEXT_PUBLIC_SUPABASE_ANON_KEY in .env."
  ["A rota pública do Supabase não pegou no Traefik: {1} devolveu {2}, e quem respondeu foi o CRM, não o GoTrue do Supabase. As etiquetas de /auth/v1/* não chegaram ao Envoy (issue #2099) — sem elas a instalação termina verde e o login só falha no primeiro acesso. Confira REVERSE_PROXY=traefik no .env e as etiquetas de hostgator-setup-kit/supabase-single-server.override.yml, e rode a instalação de novo."]="The public Supabase route did not work in Traefik: {1} returned {2}, and the CRM answered, not Supabase GoTrue. The /auth/v1/* labels did not reach Envoy (issue #2099): without them the installation looks fine and login only fails on first access. Check REVERSE_PROXY=traefik in .env and the labels in hostgator-setup-kit/supabase-single-server.override.yml, then run the installation again."
  ["Não consegui provar a rota pública do Supabase: {1} devolveu {2}, e o esperado era 200 do GoTrue. A instalação segue, porque isso costuma ser o domínio ainda sem certificado/DNS. Se o login falhar, pode ser a rota do Supabase no Traefik que não pegou (issue #2099): confira REVERSE_PROXY=traefik no .env, o cadeado de {3} e as etiquetas de hostgator-setup-kit/supabase-single-server.override.yml."]="I could not prove the public Supabase route: {1} returned {2}, and 200 from GoTrue was expected. The installation continues, because this is usually a domain still without a certificate/DNS. If login fails, the Supabase route in Traefik may be missing (issue #2099): check REVERSE_PROXY=traefik in .env, the padlock of {3} and the labels in hostgator-setup-kit/supabase-single-server.override.yml."
  ["  ⚠ Não converti o consentimento de telemetria: não consigo escrever no .env. Confira a permissão do arquivo e rode a atualização de novo."]="  ⚠ I did not convert the error report consent: I cannot write to .env. Check the file permission and run the update again."
  ["  ⚠ Não converti o consentimento de telemetria no .env; a telemetria segue como estava. Para converter à mão: SENTRY_DSN=comunidade."]="  ⚠ I did not convert the error report consent in .env; error reports stay as they were. To convert by hand: SENTRY_DSN=comunidade."
  ["✓ consentimento de telemetria preservado: o .env passou de SENTRY_DSN vazio para SENTRY_DSN=comunidade (vazio agora significa desligado; vale no próximo reinício do app)"]="✓ error report consent kept: .env changed from an empty SENTRY_DSN to SENTRY_DSN=comunidade (empty now means off; takes effect the next time the app restarts)"
  ["⚠ O download das imagens da versão {1} falhou na primeira tentativa."]="⚠ Downloading the images for version {1} failed on the first try."
  ["  Queda passageira de rede é comum: vou tentar UMA vez mais (o CRM segue no ar)."]="  Short network drops are common: I will try ONCE more (the CRM keeps running)."
  ["✓ O download passou na segunda tentativa — nada será construído aqui por causa dele."]="✓ The download worked on the second try: nothing will be built here because of it."
  ["⚠ Não consegui baixar todas as imagens da versão {1} (nem na segunda tentativa)."]="⚠ I could not download every image for version {1} (not even on the second try)."
  ["  A do app veio; o que faltar é construído aqui (mais lento, mesmo resultado)."]="  The app image arrived; what is missing is built here (slower, same result)."
  ["  A construção leva a versão e a revisão junto (#5196): não é imagem anônima."]="  The build carries the version and revision (#5196): it is not an anonymous image."
  ["⚠ Não consegui baixar a imagem do APP na versão {1} (nem na segunda tentativa)."]="⚠ I could not download the APP image for version {1} (not even on the second try)."
  ["  Causas comuns: a versão ainda está publicando, ou o pacote está privado no GHCR."]="  Common causes: the version is still being published, or the package is private on GHCR."
)
fi

# Default language when nobody chose one: English, except on a Brazil install.
_i18n_idioma_padrao() {
  if [ "${NEXT_PUBLIC_PAIS_DA_INSTALACAO:-IN}" = "BR" ]; then printf 'pt-BR'; else printf 'en'; fi
}

# t <texto-modelo-em-pt-BR> [valor-de-{1}] [valor-de-{2}]…
# Devolve o texto pronto: em es quando IDIOMA_CLI=es E existe tradução na
# tabela; em pt-BR em qualquer outro caso — padrão do kit, e também a rede de
# segurança de uma mensagem nova ainda sem entrada na tabela (nunca uma tela
# em branco por falta de tradução).
#
# Os {N} são trocados em DUAS passadas: primeiro viram um marcador que texto
# nenhum contém, depois recebem o argumento. Numa passada só, um argumento que
# trouxesse "{2}" dentro (um caminho, uma URL, uma saída de comando) seria
# trocado de novo pelo segundo argumento.
# As atribuições abaixo NÃO levam aspas externas de propósito: em bash 4.2 as aspas
# internas do padrão e da substituição viram literais quando a expansão inteira está
# entre aspas (saía `("1")` em vez de `(x)`); numa atribuição não há separação de
# palavras, então as aspas externas nada protegiam. Chave vazia devolve vazio — em es,
# `_ES[""]` aborta o script com "bad array subscript".
t() {
  local chave="${1-}"; shift || true
  local texto="$chave" idioma="$IDIOMA_CLI"
  # update.sh, backup.sh and the others never call perguntar_idioma_cli: English saved in .env is honoured here.
  if [ "$idioma" = "pt-BR" ] && [ "${DESKCOMM_IDIOMA_CLI:-}" = "en" ]; then idioma=en; fi
  if [ -n "$chave" ] && [ "$idioma" = "en" ] && [ "$_I18N_TABELA" = "1" ] && [ "${_EN[$chave]+isset}" = "isset" ]; then
    texto="${_EN[$chave]}"
  elif [ -n "$chave" ] && [ "$idioma" = "es" ] && [ "$_I18N_TABELA" = "1" ] && [ "${_ES[$chave]+isset}" = "isset" ]; then
    texto="${_ES[$chave]}"
  fi
  local i arg n=$#
  for ((i = 1; i <= n; i++)); do
    texto=${texto//"{$i}"/$'\x01'"$i"$'\x02'}
  done
  i=1
  for arg in "$@"; do
    texto=${texto//$'\x01'"$i"$'\x02'/"$arg"}
    i=$((i + 1))
  done
  printf '%s' "$texto"
}

# Lê DESKCOMM_IDIOMA_CLI de um .env SEM executá-lo (nunca `source`): só a linha
# exata da chave e só os dois valores válidos. Devolve 1 se não achar.
_i18n_idioma_do_env() {
  local arq="$1" linha val
  [ -f "$arq" ] || return 1
  # A ÚLTIMA ocorrência vence (é o que `load_env` faz) e um fim de linha CRLF não
  # invalida o valor.
  linha="$(grep -E '^DESKCOMM_IDIOMA_CLI=' "$arq" 2>/dev/null | tail -n 1)" || return 1
  [ -n "$linha" ] || return 1
  val="${linha#DESKCOMM_IDIOMA_CLI=}"; val="${val%$'\r'}"
  val="${val#\"}"; val="${val%\"}"; val="${val#\'}"; val="${val%\'}"
  case "$val" in
    pt-BR | es | en) printf '%s' "$val" ;;
    *) return 1 ;;
  esac
}

# Em bash sem a tabela (< 4.4) o espanhol não existe. Avisa, em português e em
# espanhol e no stderr, só a quem o pediu (variável ou .env) ou a quem seria
# perguntado; quem não pediu nada segue em português sem ruído novo.
_i18n_avisar_bash_antigo() {
  local pediu=0
  [ "${DESKCOMM_IDIOMA_CLI:-}" = "es" ] && pediu=1
  [ "$(_i18n_idioma_do_env ./.env || _i18n_idioma_do_env "${REPO_DIR:-deskcommcrm}/.env" || true)" = "es" ] && pediu=1
  if [ "${NONINTERACTIVE:-0}" != "1" ] && [ -t 0 ]; then pediu=1; fi
  [ "$pediu" = "1" ] || return 0
  printf '%s\n' "Aviso: bash ${BASH_VERSION%%[( ]*} — o espanhol exige bash 4.4 ou superior; a instalação segue em português." >&2
  printf '%s\n' "Aviso: el español requiere bash 4.4 o superior; la instalación seguirá en portugués." >&2
}

# Decide o idioma da CLI — o primeiro passo do install.sh, antes de qualquer
# outra saída, para o resto da instalação já nascer no idioma escolhido.
# Ordem, e a primeira que responder vence:
#   1. DESKCOMM_IDIOMA_CLI (pt-BR ou es) no ambiente — escolha explícita, também
#      para quem roda com --yes ou fora de terminal;
#   2. a linha guardada no .env de uma execução anterior (o da pasta atual ou o
#      de $REPO_DIR): a instalação NÃO pergunta de novo, e uma reexecução com
#      --yes mantém o idioma escolhido em vez de sobrescrevê-lo com pt-BR;
#   3. a pergunta, só se interativo (com --yes ou sem terminal, fica em pt-BR).
perguntar_idioma_cli() {
  local salvo=""
  if [ "$_I18N_TABELA" != "1" ]; then
    _i18n_avisar_bash_antigo
    IDIOMA_CLI=pt-BR
    return 0
  fi
  case "${DESKCOMM_IDIOMA_CLI:-}" in
    pt-BR | es | en) IDIOMA_CLI="$DESKCOMM_IDIOMA_CLI"; return 0 ;;
  esac
  salvo="$(_i18n_idioma_do_env ./.env || _i18n_idioma_do_env "${REPO_DIR:-deskcommcrm}/.env" || true)"
  if [ -n "$salvo" ]; then
    IDIOMA_CLI="$salvo"; export DESKCOMM_IDIOMA_CLI="$salvo"; return 0
  fi
  IDIOMA_CLI="$(_i18n_idioma_padrao)"
  [ "${NONINTERACTIVE:-0}" = "1" ] && return 0
  [ -t 0 ] || return 0
  local resp
  printf '%s\n' "Installation language / Idioma da instalação / Idioma de la instalación:"
  printf '%s\n' "  1) Português"
  printf '%s\n' "  2) Español"
  printf '%s\n' "  3) English"
  printf '%s' "1, 2, 3 (Enter = $IDIOMA_CLI): "
  read -r resp || resp=""
  case "$resp" in
    2 | es | Es | ES | español | Español) IDIOMA_CLI=es ;;
    3 | en | En | EN | english | English) IDIOMA_CLI=en ;;
    1 | pt | pt-BR) IDIOMA_CLI=pt-BR ;;
    *) ;;
  esac
  export DESKCOMM_IDIOMA_CLI="$IDIOMA_CLI"
}
