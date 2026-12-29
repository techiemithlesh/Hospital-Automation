-- manifest: Instalação na Índia: empresa nova nasce com fuso Asia/Kolkata, moeda INR e país IN; muda só o default das colunas, nenhuma linha existente.
alter table public.organizations
  alter column timezone set default 'Asia/Kolkata',
  alter column currency set default 'INR',
  alter column country set default 'IN';

notify pgrst, 'reload schema';
