-- =============================================================================
-- GEAR — "hoje" é o dia de São Paulo, não o de UTC
-- Rodar no SQL Editor, DEPOIS de 051_academia_curriculo.sql. Pode rodar mais de
-- uma vez. Não apaga nem muda dado.
--
-- O banco da Supabase fica em UTC, então current_date vira o dia seguinte às
-- 21h de Sorocaba. Das 21h à meia-noite, tarefa e empréstimo que venciam hoje
-- apareciam como atrasados, devolver "hoje" era recusado, o ciclo terminava
-- três horas antes e gasto ou lançamento no caixa nascia com a data de amanhã.
--
-- Só muda onde há current_date. O fuso do banco inteiro fica em UTC de
-- propósito: mudá-lo mudaria também o formato de todo timestamptz na API.
-- =============================================================================

-- 1. FUNÇÕES: mesmo corpo, outro fuso -------------------------------------------
alter function public.ciclo_atual() set timezone to 'America/Sao_Paulo';
alter function public.retirar_item(uuid, date) set timezone to 'America/Sao_Paulo';

-- 2. VALOR PADRÃO DAS DATAS -----------------------------------------------------
alter table public.caixa_lancamentos alter column data set default (now() at time zone 'America/Sao_Paulo')::date;
alter table public.pedidos_compra alter column data_gasto set default (now() at time zone 'America/Sao_Paulo')::date;

-- 3. ALERTAS --------------------------------------------------------------------
-- Igual à 046, trocando só o "hoje". create or replace mantém as permissões.
create or replace view public.alertas with (security_invoker = true) as
  select 'tarefa_atrasada'::text as tipo, 'Tarefa atrasada'::text as titulo,
         t.titulo as detalhe, '/membros/tarefas'::text as href,
         t.responsavel_id as pessoa_id, null::text as grupo, t.prazo::timestamptz as desde
    from public.sprint_tarefas t
   where t.prazo < (now() at time zone 'America/Sao_Paulo')::date and t.estado <> 'Concluída'
  union all
  select 'tarefa_bloqueada', 'Bloqueada há mais de 2 dias: passe para a tarefa de reserva',
         t.titulo || ' · ' || coalesce(t.motivo_bloqueio, ''), '/membros/tarefas',
         t.responsavel_id, null, t.bloqueada_em
    from public.sprint_tarefas t
   where t.bloqueada and t.bloqueada_em < now() - interval '2 days' and t.estado <> 'Concluída'
  union all
  select 'revisao_parada', 'Na fila de revisão há mais de 48 h', f.titulo, '/membros/revisao',
         null, 'revisores', f.enviada_em
    from public.fila_revisao f
   where f.enviada_em < now() - interval '48 hours'
  union all
  select 'sem_principal', 'Sem tarefa principal', 'Assuma uma pauta aberta como principal.', '/membros/pautas',
         p.id, null, null
    from public.perfis p
   where p.aprovado and p.ativo
     and not exists (select 1 from public.sprint_tarefas t
                      where t.responsavel_id = p.id and t.tipo = 'principal' and t.estado <> 'Concluída')
  union all
  select 'sem_reserva', 'Sem tarefa de reserva', 'Assuma uma pauta aberta como reserva.', '/membros/pautas',
         p.id, null, null
    from public.perfis p
   where p.aprovado and p.ativo
     and not exists (select 1 from public.sprint_tarefas t
                      where t.responsavel_id = p.id and t.tipo = 'reserva' and t.estado <> 'Concluída')
  union all
  select 'material_atrasado', 'Material com devolução atrasada', i.codigo || ' · ' || i.item, '/membros/inventario',
         i.emprestado_para, null, i.devolucao_prevista::timestamptz
    from public.patrimonio i
   where i.status = 'Emprestado' and i.devolucao_prevista < (now() at time zone 'America/Sao_Paulo')::date
  union all
  select 'gasto_aguardando', 'Gasto aguardando aprovação',
         g.item || ' · R$ ' || to_char(g.valor_estimado, 'FM999G990D00'), '/membros/gastos',
         g.solicitante_id, 'financeiro', g.created_at
    from public.pedidos_compra g
   where g.status = 'Aguardando aprovação'
  union all
  select 'sem_revisor', 'Ninguém pode revisar',
         'Nenhum membro ativo tem formação Principal ou Avançada, então nenhuma tarefa conclui. Defina os níveis em Cargos.',
         '/membros/administracao/cargos', null, 'diretoria', null
   where not exists (select 1 from public.perfis p
                      where p.aprovado and p.ativo and p.nivel_formacao in ('Principal', 'Avançada'))
  union all
  select 'sem_ciclo', 'Nenhum ciclo em andamento',
         'Crie o ciclo de duas semanas com a meta de pontos da Academia.',
         '/membros/ciclos', null, 'diretoria', null
   where not exists (select 1 from public.ciclos c where (now() at time zone 'America/Sao_Paulo')::date between c.inicio and c.fim);

-- CONFERÊNCIA — deve voltar vazia:
--   select viewname from pg_views where schemaname = 'public' and definition ~* 'current_date';
