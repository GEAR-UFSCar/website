-- =============================================================================
-- GEAR — verificação em duas etapas vale no banco, não só na tela
-- Rodar no SQL Editor, DEPOIS de 049_views_publicas_so_leitura.sql. Pode rodar
-- mais de uma vez. Não apaga nem muda dado.
--
-- A área de membros ganhou a verificação em duas etapas (app de autenticação,
-- código de 6 dígitos). Se ela valesse só na tela, quem descobrisse a senha de
-- alguém chamaria a API do banco direto com a sessão de primeira etapa e
-- pularia a tela do código. Então a regra mora aqui:
--
--   quem ATIVOU a verificação só é tratado como membro, cargo, diretoria,
--   financeiro, revisor ou votante numa sessão que passou pelo código (aal2).
--
-- Quem não ativou segue como antes: nada muda para ninguém até a pessoa ligar.
-- Como toda regra de acesso da área de membros passa por estas funções (049,
-- conferido em produção em 04/12/2026), mexer nelas cobre o banco inteiro,
-- storage incluído. Ficam de fora só as linhas do próprio usuário (o próprio
-- perfil), que a tela do código precisa ler.
-- =============================================================================

-- 1. O PREDICADO ---------------------------------------------------------------
-- security definer porque lê auth.mfa_factors, que a API não alcança.
create or replace function public.segundo_fator_ok()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((select auth.jwt() ->> 'aal'), 'aal1') = 'aal2'
      or not exists (
           select 1 from auth.mfa_factors f
            where f.user_id = (select auth.uid()) and f.status = 'verified'
         );
$$;
comment on function public.segundo_fator_ok() is
  'Verdadeiro se a sessão passou pela verificação em duas etapas, ou se a pessoa não a ativou.';
revoke execute on function public.segundo_fator_ok() from public, anon;
grant  execute on function public.segundo_fator_ok() to authenticated, service_role;

-- 2. OS PREDICADOS DE ACESSO PASSAM A EXIGI-LO ------------------------------------
-- Mesmos corpos que estão em produção (conferidos em 04/12/2026), com a linha nova.
create or replace function public.e_membro()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.perfis p
    where p.id = (select auth.uid()) and p.aprovado
  ) and public.segundo_fator_ok();
$$;

create or replace function public.tem_cargo()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.perfis p
    where p.id = (select auth.uid())
      and p.aprovado
      and p.cargo is not null
      and p.cargo <> ''
  ) and public.segundo_fator_ok();
$$;

create or replace function public.e_diretoria()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.perfis p
    where p.id = (select auth.uid())
      and p.aprovado
      and p.cargo in ('Presidente', 'Vice-Presidente')
  ) and public.segundo_fator_ok();
$$;

create or replace function public.e_financeiro()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.perfis p
    where p.id = (select auth.uid())
      and p.aprovado
      and p.cargo in ('Presidente', 'Vice-Presidente', 'Tesouraria', 'Operações e Patrimônio')
  ) and public.segundo_fator_ok();
$$;

create or replace function public.e_revisor()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.perfis p
     where p.id = (select auth.uid())
       and p.aprovado and p.ativo
       and p.nivel_formacao in ('Principal', 'Avançada')
  ) and public.segundo_fator_ok();
$$;

create or replace function public.tem_voto()
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.perfis p
    where p.id = (select auth.uid()) and p.aprovado and p.categoria in ('fundador', 'efetivo')
  ) and public.segundo_fator_ok();
$$;
