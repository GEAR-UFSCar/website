-- =============================================================================
-- GEAR — horas declaradas pelo próprio membro, para o relatório de extensão
-- Rodar no SQL Editor, DEPOIS de 047_licoes.sql. Pode rodar mais de uma vez.
-- Não apaga nem muda dado.
--
-- Até a 047, hora só existia de dois jeitos, e os dois pela mão de quem tem
-- cargo: a chamada de um evento e o lançamento avulso (033). O trabalho que
-- mais acontece na GEAR — montar o robô, programar, estudar, cumprir a tarefa
-- do sprint — não tinha onde ser registrado. Sem isso o relatório da atividade
-- de extensão sai com as reuniões e nada mais.
--
--   1. `horas_declaradas`: o membro registra data, horas, categoria e o que fez
--      (e, se quiser, a tarefa). Nasce Pendente e não conta no total.
--   2. Quem tem cargo aprova ou recusa, nunca as próprias, pela função
--      revisar_horas() (em lote). Recusar exige motivo. Aprovada fica congelada.
--   3. Enquanto Pendente, o dono corrige ou apaga. Status só muda pela função.
--   4. `horas_lancadas` ganha categoria, para o relatório separar por tipo.
--
-- Códigos novos: GE023 data fora da janela, GE024 recusar sem motivo,
-- GE025 registro que já foi revisado, GE026 mais de 16 h no mesmo dia.
-- =============================================================================

-- 1. CATEGORIAS -----------------------------------------------------------------
-- Uma lista só, usada nas duas tabelas e espelhada em lib/horas.ts (CATEGORIAS_HORA).
-- "Reuniões e eventos" é a categoria da chamada (033), que não passa por aqui.
create or replace function public.categoria_de_hora_valida(c text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select c in ('Desenvolvimento', 'Estudo e formação', 'Reuniões e eventos',
               'Extensão e divulgação', 'Competição', 'Gestão', 'Outro');
$$;

-- 2. TABELA ---------------------------------------------------------------------
create table if not exists public.horas_declaradas (
  id           uuid primary key default gen_random_uuid(),
  usuario_id   uuid not null default auth.uid() references public.perfis (id) on delete cascade,
  data         date not null,
  horas        numeric(4,2) not null check (horas > 0 and horas <= 12),
  categoria    text not null check (public.categoria_de_hora_valida(categoria)),
  atividade    text not null check (char_length(btrim(atividade)) between 3 and 300),
  frente       text check (frente is null or frente in ('Competição', 'Pesquisa', 'Projetos')),
  tarefa_id    uuid references public.sprint_tarefas (id) on delete set null,
  status       text not null default 'Pendente' check (status in ('Pendente', 'Aprovada', 'Recusada')),
  revisado_por uuid references public.perfis (id) on delete set null,
  revisado_em  timestamptz,
  motivo       text check (motivo is null or char_length(motivo) <= 500),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);
create index if not exists horas_declaradas_usuario_idx on public.horas_declaradas (usuario_id, data);
create index if not exists horas_declaradas_pendentes_idx on public.horas_declaradas (status) where status = 'Pendente';
alter table public.horas_declaradas enable row level security;

-- 3. QUEM LÊ E QUEM ESCREVE -----------------------------------------------------
drop policy if exists "horas_declaradas: dono ou cargo lê" on public.horas_declaradas;
create policy "horas_declaradas: dono ou cargo lê" on public.horas_declaradas
  for select to authenticated using (usuario_id = (select auth.uid()) or public.tem_cargo());

drop policy if exists "horas_declaradas: membro registra as próprias" on public.horas_declaradas;
create policy "horas_declaradas: membro registra as próprias" on public.horas_declaradas
  for insert to authenticated with check (public.e_membro() and usuario_id = (select auth.uid()));

-- Corrigir é do dono e só enquanto Pendente; o gatilho guarda o resto.
drop policy if exists "horas_declaradas: dono corrige pendente" on public.horas_declaradas;
create policy "horas_declaradas: dono corrige pendente" on public.horas_declaradas
  for update to authenticated
  using (usuario_id = (select auth.uid()) and status = 'Pendente')
  with check (usuario_id = (select auth.uid()) and public.e_membro());

drop policy if exists "horas_declaradas: apagar" on public.horas_declaradas;
create policy "horas_declaradas: apagar" on public.horas_declaradas
  for delete to authenticated
  using ((usuario_id = (select auth.uid()) and status = 'Pendente') or public.e_diretoria());

-- 4. GATILHO: o que a política não consegue dizer --------------------------------
-- Vale para INSERT e UPDATE. Sem sessão (SQL Editor) passa direto.
create or replace function public.guardar_horas_declaradas()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    return new;
  end if;

  -- a revisão só acontece por revisar_horas(), que liga esta marca
  if current_setting('gear.fluxo_horas', true) = 'on' then
    new.updated_at := now();
    return new;
  end if;

  if tg_op = 'UPDATE' and old.status <> 'Pendente' then
    raise exception 'Este registro já foi revisado e não muda mais.' using errcode = 'GE025';
  end if;

  -- ninguém se autoaprova: status e revisão nascem e ficam limpos
  new.status       := 'Pendente';
  new.revisado_por := null;
  new.revisado_em  := null;
  new.motivo       := null;
  if tg_op = 'UPDATE' then
    new.usuario_id := old.usuario_id;
    new.created_at := old.created_at;
  else
    new.created_at := now();
  end if;
  new.updated_at := now();

  -- sem data no futuro, e registro com até 90 dias: o relatório depende de a
  -- hora ser lembrada perto de quando aconteceu
  if new.data > (now() at time zone 'America/Sao_Paulo')::date
     or new.data < (now() at time zone 'America/Sao_Paulo')::date - 90 then
    raise exception 'A data precisa estar entre hoje e 90 dias atrás.' using errcode = 'GE023';
  end if;

  new.atividade := btrim(new.atividade);

  -- teto do dia somado, não só do registro: 12 h é o limite de UM registro,
  -- e sem isto três registros de 12 h no mesmo dia passariam. Recusada não conta.
  if (select coalesce(sum(h.horas), 0) from public.horas_declaradas h
       where h.usuario_id = new.usuario_id and h.data = new.data
         and h.status <> 'Recusada' and h.id <> new.id) + new.horas > 16 then
    raise exception 'Com este registro o dia passa de 16 h. Confira as horas desse dia.' using errcode = 'GE026';
  end if;

  -- trilha em branco herda a do perfil
  if new.frente is null then
    select p.frente into new.frente from public.perfis p
     where p.id = new.usuario_id and p.frente in ('Competição', 'Pesquisa', 'Projetos');
  end if;

  return new;
end;
$$;
revoke execute on function public.guardar_horas_declaradas() from public, anon, authenticated;

drop trigger if exists guardar_horas_declaradas on public.horas_declaradas;
create trigger guardar_horas_declaradas before insert or update on public.horas_declaradas
  for each row execute function public.guardar_horas_declaradas();

-- 5. REVISÃO EM LOTE ------------------------------------------------------------
-- security definer porque quem revisa não pode ter UPDATE direto na tabela.
-- Devolve quantas linhas mudaram; as que não estavam Pendentes ou são de quem
-- revisa ficam de fora em silêncio, e a tela mostra o número.
create or replace function public.revisar_horas(ids uuid[], aprovar boolean, motivo text default null)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  nota text := nullif(btrim(coalesce(motivo, '')), '');
  n integer;
begin
  if not public.tem_cargo() then
    raise exception 'Aprovar horas é de quem tem cargo.' using errcode = '42501';
  end if;
  if not aprovar and nota is null then
    raise exception 'Para recusar, diga o motivo.' using errcode = 'GE024';
  end if;
  if char_length(nota) > 500 then
    raise exception 'Motivo longo demais.' using errcode = '22001';
  end if;
  if exists (select 1 from public.horas_declaradas h where h.id = any (ids) and h.usuario_id = (select auth.uid())) then
    raise exception 'Ninguém aprova as próprias horas.' using errcode = 'GE012';
  end if;

  perform set_config('gear.fluxo_horas', 'on', true);
  update public.horas_declaradas h
     set status       = case when aprovar then 'Aprovada' else 'Recusada' end,
         revisado_por = (select auth.uid()),
         revisado_em  = now(),
         motivo       = nota
   where h.id = any (ids) and h.status = 'Pendente';
  get diagnostics n = row_count;
  perform set_config('gear.fluxo_horas', '', true);
  return n;
end;
$$;
revoke execute on function public.revisar_horas(uuid[], boolean, text) from public, anon;
grant  execute on function public.revisar_horas(uuid[], boolean, text) to authenticated, service_role;

-- 6. CATEGORIA NO LANÇAMENTO DA GESTÃO -----------------------------------------
alter table public.horas_lancadas add column if not exists categoria text not null default 'Extensão e divulgação';
alter table public.horas_lancadas drop constraint if exists horas_lancadas_categoria_valida;
alter table public.horas_lancadas add constraint horas_lancadas_categoria_valida
  check (public.categoria_de_hora_valida(categoria));
