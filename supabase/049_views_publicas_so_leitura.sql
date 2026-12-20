-- =============================================================================
-- GEAR — views públicas só leem; o visitante não escreve em nada
-- Rodar no SQL Editor, DEPOIS de 048_horas_declaradas.sql. Pode rodar mais de
-- uma vez. Não apaga nem muda dado: só tira permissão de escrita.
--
-- ACHADO DA REVISÃO DE SEGURANÇA DE 04/12/2026 (grave)
-- As views da vitrine (agenda_publica, metricas_publicas, documentos_publicos,
-- ciclo_publico) existem para o visitante LER um recorte. Só que:
--   · o Supabase concede ALL em tudo que nasce em public a anon e authenticated;
--   · view comum roda com a permissão do dono (postgres), e o dono passa por
--     cima da RLS das tabelas;
--   · três delas são "atualizáveis" (uma tabela, sem agregação).
-- Somando: qualquer pessoa com a chave pública do site (que está no JavaScript
-- que todo visitante baixa) criava evento, alterava e apagava eventos públicos,
-- métricas e documentos publicados, sem login e sem passar por política
-- nenhuma. Confirmado em produção em 04/12, dentro de transação desfeita.
-- Nenhum sinal de uso: os eventos e a métrica existentes têm autor.
--
-- A correção tem três camadas:
--   1. As views (as quatro públicas e as duas internas) ficam só com SELECT.
--   2. anon perde INSERT/UPDATE/DELETE/TRUNCATE em tudo de public. Hoje a RLS
--      já barrava as tabelas, mas uma tabela esquecida sem RLS viraria escrita
--      aberta. O que o público faz (lista de espera) passa por função.
--   3. O que for criado depois já nasce sem escrita anônima. Para views de quem
--      está logado não há como separar view de tabela no padrão do Postgres;
--      quem segura é o teste da CI ("nenhuma view aceita escrita").
-- =============================================================================

-- 1. VIEWS: SÓ LEITURA, PARA TODOS --------------------------------------------
do $$
declare
  v record;
begin
  for v in
    select c.oid::regclass as nome
      from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind in ('v', 'm')
  loop
    execute format('revoke insert, update, delete, truncate, references, trigger on %s from anon, authenticated', v.nome);
  end loop;
end;
$$;

-- 2. O VISITANTE NÃO ESCREVE EM NADA DE PUBLIC -----------------------------------
revoke insert, update, delete, truncate, references, trigger on all tables in schema public from anon;
-- TRUNCATE não passa pela RLS; a API não o oferece, mas nenhum papel da API precisa dele.
revoke truncate on all tables in schema public from authenticated;

-- 3. O QUE NASCER DEPOIS -------------------------------------------------------
-- Vale para o que o papel atual (postgres, no SQL Editor) criar daqui em diante.
alter default privileges in schema public revoke insert, update, delete, truncate, references, trigger on tables from anon;
alter default privileges in schema public revoke truncate on tables from authenticated;

-- 4. FUNÇÕES DE GATILHO FORA DA API -------------------------------------------
-- A 028 já tirou a maioria; as mais antigas (carimbos de autor e de data)
-- continuavam executáveis por anon e authenticated. Chamá-las pela API só dá
-- erro, mas não há motivo para estarem expostas: o gatilho dispara sem EXECUTE
-- (testado na 028).
do $$
declare
  f record;
begin
  for f in
    select p.oid::regprocedure as nome
      from pg_proc p
     where p.pronamespace = 'public'::regnamespace and p.prorettype = 'trigger'::regtype
  loop
    execute format('revoke execute on function %s from public, anon, authenticated', f.nome);
  end loop;
end;
$$;

-- CONFERÊNCIA — rode logo depois; as duas devem voltar vazias:
--   select c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind in ('r','v','m','p')
--      and (has_table_privilege('anon', c.oid, 'INSERT') or has_table_privilege('anon', c.oid, 'UPDATE')
--           or has_table_privilege('anon', c.oid, 'DELETE'));
--   select c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'v'
--      and has_table_privilege('authenticated', c.oid, 'UPDATE');
