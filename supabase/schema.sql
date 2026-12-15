-- =====================================================================
-- Controle de RH escolar — estrutura do banco (Supabase / PostgreSQL)
-- Rode este arquivo inteiro no SQL Editor do seu projeto Supabase.
-- Ele NÃO contém dados de servidores: esses vão no arquivo separado
-- dados-iniciais.sql, que não fica no repositório público.
-- =====================================================================

-- 1. Quem pode usar o sistema ---------------------------------------
-- Só e-mails desta lista conseguem criar conta e ver os dados.
-- papel: 'leitura' (só vê), 'editor' (vê e altera), 'admin' (tudo + gerencia acessos)
create table if not exists public.autorizados (
  email      text primary key check (email = lower(email)),
  nome       text not null default '',
  papel      text not null default 'leitura' check (papel in ('leitura','editor','admin')),
  criado_em  timestamptz not null default now()
);

-- 2. Servidores -----------------------------------------------------
create table if not exists public.servidores (
  id              text primary key default ('srv-' || replace(gen_random_uuid()::text,'-','')),
  unidade         text not null default '',
  codigo_sec      text not null default '',
  situacao        text not null default 'ATIVO',
  matricula       text not null default '',
  nome            text not null,
  carga_horaria   text not null default '40h',
  modalidade      text not null default 'ESTATUTÁRIO',
  funcao          text not null default '',
  formacao        text not null default '',
  obs             text not null default '',
  inicio_lotacao  date,
  inicio_contrato date,
  fim_contrato    date,
  licenca         text not null default 'NÃO',
  licenca_inicio  date,
  licenca_fim     date,
  atualizado_em   timestamptz not null default now(),
  atualizado_por  text not null default ''
);

-- 3. Histórico de alterações ------------------------------------------
create table if not exists public.historico (
  id        bigint generated always as identity primary key,
  quando    timestamptz not null default now(),
  quem      text not null default '',
  acao      text not null,
  servidor  text not null default '',
  nome      text not null default '',
  antes     jsonb,
  depois    jsonb
);

-- 4. Funções auxiliares ------------------------------------------------
create or replace function public.meu_papel() returns text
language sql stable security definer set search_path = public as $$
  select papel from public.autorizados where email = lower(auth.jwt() ->> 'email')
$$;

create or replace function public.carimbar() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.atualizado_em := now();
  new.atualizado_por := coalesce(lower(auth.jwt() ->> 'email'), '');
  return new;
end $$;

create or replace function public.registrar_historico() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.historico (quem, acao, servidor, nome, antes, depois)
  values (
    coalesce(lower(auth.jwt() ->> 'email'), 'sistema'),
    case tg_op when 'INSERT' then 'cadastro' when 'UPDATE' then 'edição' else 'exclusão' end,
    coalesce(new.id, old.id),
    coalesce(new.nome, old.nome),
    case when tg_op <> 'INSERT' then to_jsonb(old) end,
    case when tg_op <> 'DELETE' then to_jsonb(new) end
  );
  return coalesce(new, old);
end $$;

drop trigger if exists servidores_carimbo on public.servidores;
create trigger servidores_carimbo before insert or update on public.servidores
  for each row execute function public.carimbar();

drop trigger if exists servidores_historico on public.servidores;
create trigger servidores_historico after insert or update or delete on public.servidores
  for each row execute function public.registrar_historico();

-- Bloqueia a criação de contas com e-mail fora da lista de autorizados
create or replace function public.so_autorizados() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from public.autorizados where email = lower(new.email)) then
    raise exception 'E-mail não autorizado. Peça acesso ao administrador do RH.';
  end if;
  return new;
end $$;

drop trigger if exists so_autorizados on auth.users;
create trigger so_autorizados before insert on auth.users
  for each row execute function public.so_autorizados();

-- 5. Regras de acesso (Row Level Security) -----------------------------
alter table public.autorizados enable row level security;
alter table public.servidores  enable row level security;
alter table public.historico   enable row level security;

drop policy if exists "ler servidores" on public.servidores;
create policy "ler servidores" on public.servidores for select to authenticated
  using (public.meu_papel() is not null);

drop policy if exists "incluir servidores" on public.servidores;
create policy "incluir servidores" on public.servidores for insert to authenticated
  with check (public.meu_papel() in ('editor','admin'));

drop policy if exists "alterar servidores" on public.servidores;
create policy "alterar servidores" on public.servidores for update to authenticated
  using (public.meu_papel() in ('editor','admin'))
  with check (public.meu_papel() in ('editor','admin'));

drop policy if exists "excluir servidores" on public.servidores;
create policy "excluir servidores" on public.servidores for delete to authenticated
  using (public.meu_papel() in ('editor','admin'));

drop policy if exists "ver historico" on public.historico;
create policy "ver historico" on public.historico for select to authenticated
  using (public.meu_papel() in ('editor','admin'));

drop policy if exists "ver autorizados" on public.autorizados;
create policy "ver autorizados" on public.autorizados for select to authenticated
  using (email = lower(auth.jwt() ->> 'email') or public.meu_papel() = 'admin');

drop policy if exists "gerenciar autorizados" on public.autorizados;
create policy "gerenciar autorizados" on public.autorizados for all to authenticated
  using (public.meu_papel() = 'admin')
  with check (public.meu_papel() = 'admin');

-- Ninguém sem login acessa nada
revoke all on public.servidores, public.historico, public.autorizados from anon;

-- Usuários logados podem chegar às tabelas; o que cada um vê ou altera
-- é decidido pelas regras (policies) acima. Projetos novos do Supabase
-- não concedem isso automaticamente.
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.servidores  to authenticated;
grant select, insert, update, delete on public.autorizados to authenticated;
grant select                         on public.historico   to authenticated;
grant execute on function public.meu_papel() to authenticated;

-- 6. Primeiro administrador ----------------------------------------------
-- TROQUE o e-mail abaixo pelo seu antes de rodar.
insert into public.autorizados (email, nome, papel)
values (lower('SEU_EMAIL_AQUI@exemplo.com'), 'Administrador', 'admin')
on conflict (email) do update set papel = 'admin';
