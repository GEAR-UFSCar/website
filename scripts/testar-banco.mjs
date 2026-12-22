/**
 * Teste de banco: roda as migrações de verdade e ataca o resultado.
 *
 * POR QUE ISTO EXISTE
 * `npm run test:rls` só enxerga o que um visitante SEM sessão consegue, e só no
 * projeto de produção. Quase toda a autorização da GEAR acontece depois do
 * login — cargo, aprovação, frente, autoria, trava de documento — e nada
 * verificava isso de forma repetível. A revisão de 24/10/2026 conferiu à mão;
 * este arquivo transforma aquela conferência em teste.
 *
 * COMO FUNCIONA
 * Sobe um Postgres em memória (PGlite, sem Docker e sem rede), aplica
 * supabase/001…NNN em ordem e troca de papel como o PostgREST troca: `anon`,
 * `authenticated` com um `sub` de JWT, e `supabase_auth_admin` (quem insere em
 * auth.users no cadastro). Cada verificação tenta o que uma pessoa mal
 * intencionada tentaria — e o que uma pessoa legítima precisa conseguir.
 *
 * O QUE ELE NÃO É
 *   · Não toca no projeto de produção. Para isso, `npm run test:rls`.
 *   · Não é o GoTrue: auth.users e auth.uid() são substitutos mínimos, e o
 *     Storage é uma tabela com RLS. O que se testa é o SQL do repositório,
 *     não o Supabase por trás dele.
 *   · Não prova que a migração foi aplicada em produção. Veja
 *     supabase/README.md ("Conferir o que já rodou").
 *
 * COMO RODAR
 *   npm run test:banco
 *   npm run test:banco -- --sem=028     # ver o que uma migração protege:
 *                                       # roda sem ela e mostra o que quebra
 *
 * Sai com código 1 se qualquer verificação falhar — serve em CI sem adaptação.
 */

import { readdirSync, readFileSync } from "node:fs"
import path from "node:path"
import { fileURLToPath } from "node:url"
import { PGlite } from "@electric-sql/pglite"

import { lerPlanilha, sqlDeImportacao } from "../lib/inventario.ts"

const DIR = path.join(path.dirname(fileURLToPath(import.meta.url)), "..", "supabase")

const sem = new Set(
  process.argv
    .filter((a) => a.startsWith("--sem="))
    .flatMap((a) => a.slice("--sem=".length).split(","))
    .filter(Boolean),
)

// --- placar ------------------------------------------------------------------
let passou = 0
let falhou = 0

function checar(nome, ok, detalhe = "") {
  if (ok) {
    passou++
    console.log(`  \x1b[32m✓\x1b[0m ${nome}`)
  } else {
    falhou++
    console.log(`  \x1b[31m✗\x1b[0m ${nome}${detalhe ? ` — ${detalhe}` : ""}`)
  }
}

const secao = (titulo) => console.log(`\n${titulo}`)

// --- banco -------------------------------------------------------------------
const db = new PGlite()
// Os casos usam current_date como "hoje do membro", que é o de São Paulo. Em UTC
// eles falhavam das 21h à meia-noite. Quem prova que o SQL não depende deste
// ajuste é a seção 052, pelo catálogo.
await db.exec("set timezone to 'America/Sao_Paulo'")

// Substitutos mínimos do que o Supabase fornece e as migrações assumem.
// Em constante porque a seção 7 sobe um SEGUNDO banco, com dados antigos.
const PREAMBULO = `
  create role anon nologin;
  create role authenticated nologin;
  create role service_role nologin;
  create role supabase_auth_admin nologin;
  -- papel que NÃO tem EXECUTE em nenhuma função: prova que gatilho dispara sem ele
  create role sem_execute nologin;

  create schema auth;
  create schema storage;

  create table auth.users (
    id uuid primary key default gen_random_uuid(),
    email text,
    raw_user_meta_data jsonb default '{}'::jsonb
  );
  create function auth.uid() returns uuid language sql stable as $$
    select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
  $$;
  -- 050: o JWT (de onde sai o nível da sessão, aal1/aal2) e os fatores de MFA
  create function auth.jwt() returns jsonb language sql stable as $$
    select coalesce(nullif(current_setting('request.jwt.claims', true), ''), '{}')::jsonb
  $$;
  create table auth.mfa_factors (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null,
    factor_type text not null default 'totp',
    status text not null default 'unverified'
  );

  create table storage.buckets (
    id text primary key, name text, public boolean default false,
    file_size_limit bigint, allowed_mime_types text[]
  );
  create table storage.objects (
    id uuid primary key default gen_random_uuid(),
    bucket_id text, name text, owner uuid, metadata jsonb
  );
  alter table storage.objects enable row level security;
  create function storage.foldername(name text) returns text[]
    language sql immutable as $$ select string_to_array(name, '/') $$;

  grant usage on schema auth, storage, public to anon, authenticated, service_role;
  grant usage on schema auth to supabase_auth_admin, sem_execute;
  -- é assim que o Supabase configura: tudo que nasce em public já nasce
  -- concedido aos papéis da API. É por isso que "revoke from public" sozinho
  -- não fecha função nenhuma.
  alter default privileges in schema public grant all on tables to anon, authenticated, service_role;
  alter default privileges in schema public grant execute on functions to anon, authenticated, service_role;
  grant all on storage.objects, storage.buckets to authenticated, anon;
  -- no Supabase quem insere em auth.users no cadastro é o GoTrue, com este papel
  grant select, insert, update on auth.users to supabase_auth_admin, sem_execute;
`
await db.exec(PREAMBULO)

// --- migrações ---------------------------------------------------------------
secao("0. MIGRAÇÕES — todas aplicam, em ordem, num banco vazio")

const arquivos = readdirSync(DIR)
  .filter((f) => /^\d{3}_.*\.sql$/.test(f))
  .sort()

const errosDeMigracao = []
for (const arquivo of arquivos) {
  if (sem.has(arquivo.slice(0, 3))) {
    console.log(`  \x1b[33m·\x1b[0m ${arquivo} — PULADA (--sem)`)
    continue
  }
  try {
    await db.exec(readFileSync(path.join(DIR, arquivo), "utf8"))
  } catch (e) {
    errosDeMigracao.push(`${arquivo}: ${String(e.message).split("\n")[0]}`)
  }
}
checar(
  `${arquivos.length} arquivos, sem erro`,
  errosDeMigracao.length === 0,
  errosDeMigracao.join(" | "),
)

// Reexecutar é prometido nos cabeçalhos; para as três mais recentes, é testado.
for (const prefixo of ["027", "028", "029", "038", "047", "048", "049", "050"]) {
  const arquivo = arquivos.find((f) => f.startsWith(prefixo))
  if (!arquivo || sem.has(prefixo)) continue
  let erro = ""
  try {
    await db.exec(readFileSync(path.join(DIR, arquivo), "utf8"))
  } catch (e) {
    erro = String(e.message).split("\n")[0]
  }
  checar(`${arquivo} pode ser reexecutada`, erro === "", erro)
}

// --- ajudantes ---------------------------------------------------------------
const tenta = async (sql) => {
  try {
    const r = await db.query(sql)
    return { ok: true, rows: r.rows }
  } catch (e) {
    return { ok: false, rows: [], erro: String(e.message).split("\n")[0], codigo: e.code }
  }
}

const tentaEm = async (banco, sql) => {
  try {
    return { ok: true, rows: (await banco.query(sql)).rows }
  } catch (e) {
    return { ok: false, rows: [], erro: String(e.message).split("\n")[0], codigo: e.code }
  }
}

/** Como o PostgREST: troca para o papel, fixa o `sub` do JWT, executa, devolve ao dono. */
async function comoPapel(papel, uid, sql) {
  await db.exec(`set role ${papel}; select set_config('request.jwt.claim.sub','${uid ?? ""}',false);`)
  const r = await tenta(sql)
  await db.exec(`reset role; select set_config('request.jwt.claim.sub','',false);`)
  return r
}
const como = (uid, sql) => comoPapel("authenticated", uid, sql)
const anon = (sql) => comoPapel("anon", null, sql)
const gotrue = (sql) => comoPapel("supabase_auth_admin", null, sql)
const semExecute = (sql) => comoPapel("sem_execute", null, sql)

/** Bloqueado = deu erro OU não devolveu nenhuma linha. */
const bloqueado = (r) => !r.ok || r.rows.length === 0
/** Passou = executou e (se devolve linhas) devolveu alguma. */
const passa = (r) => r.ok && r.rows.length > 0

const P = "11111111-1111-4111-8111-111111111111" // Presidente
const CARGO = "22222222-2222-4222-8222-222222222222" // Tesouraria, frente Projetos
const MEMBRO = "33333333-3333-4333-8333-333333333333" // aprovado, sem cargo
const NOVO = "44444444-4444-4444-8444-444444444444" // acabou de se cadastrar, não aprovado
const PESQ = "55555555-5555-4555-8555-555555555555" // Diretor de Pesquisa
const ZERO = "00000000-0000-4000-8000-000000000000"

// --- 1. cadastro: só e-mail institucional (028) ------------------------------
secao("1. CADASTRO — o servidor recusa e-mail fora da UFSCar (M1)")

const emailNovo = (email) =>
  gotrue(`insert into auth.users (id, email) values (gen_random_uuid(), ${email === null ? "null" : `'${email}'`}) returning email`)

for (const ok of ["ana@ufscar.br", "ana@estudante.ufscar.br", "Ana@EstuDante.UFSCar.br", "ana@ufscar.br "]) {
  const r = await emailNovo(ok)
  checar(`aceita ${JSON.stringify(ok)}`, passa(r), r.erro)
}

const recusados = [
  ["gmail.com", "ana@gmail.com"],
  ["subdomínio não listado", "ana@sub.ufscar.br"],
  ["sufixo falso", "ana@ufscar.br.evil.com"],
  ["prefixo falso", "ana@evil-ufscar.br"],
  ["domínio institucional só no local", "ufscar.br@gmail.com"],
  ["dois @ (domínio é o último)", "ana@ufscar.br@gmail.com"],
  ["local entre aspas com @", '"ana@ufscar.br"@gmail.com'],
  ["sem @", "anaufscar.br"],
  ["vazio", ""],
  ["nulo (login anônimo, telefone)", null],
]
for (const [rotulo, email] of recusados) {
  const r = await emailNovo(email)
  checar(
    `recusa ${rotulo}`,
    !r.ok && r.codigo === "GE002",
    r.ok ? "CRIOU A CONTA" : `erro ${r.codigo ?? "?"}: ${r.erro}`,
  )
}

// --- sementes ----------------------------------------------------------------
for (const [id, email] of [
  [P, "presidente@ufscar.br"],
  [CARGO, "tesouraria@estudante.ufscar.br"],
  [MEMBRO, "membro@estudante.ufscar.br"],
  [NOVO, "novo@estudante.ufscar.br"],
  [PESQ, "pesquisa@estudante.ufscar.br"],
]) {
  await db.exec(`insert into auth.users (id, email) values ('${id}', '${email}')`)
}
await db.exec(`
  update public.perfis set nome_completo='Presidente', aprovado=true, cargo='Presidente' where id='${P}';
  update public.perfis set nome_completo='Tesouraria', aprovado=true, cargo='Tesouraria', frente='Projetos' where id='${CARGO}';
  update public.perfis set nome_completo='Membro', aprovado=true where id='${MEMBRO}';
  update public.perfis set nome_completo='Novo' where id='${NOVO}';
  update public.perfis set nome_completo='Dir Pesquisa', aprovado=true, cargo='Diretor de Pesquisa', frente='Pesquisa' where id='${PESQ}';
  insert into public.patrimonio (item, categoria, quantidade, status, valor_estimado) values ('Osciloscópio','${sem.has("029") ? "Ferramenta" : "Ferramentas"}',1,'Disponível', 3500);
  insert into public.atas (data_reuniao, tipo, pauta, decisoes, presentes, registrado_por) values (current_date, 'Geral', 'pauta sigilosa', 'decisão', 'todos', '${P}');
  insert into public.sprints (frente, titulo, descricao, status) values ('Pesquisa','Sprint de teste','x','Planejado');
  insert into public.eventos (titulo, tipo, data_inicio) values ('Reunião geral','Reunião', now());
  insert into public.documentos (titulo, categoria, arquivo_url, status, publico) values
    ('Doc vigente e público','Governança','vigente.pdf','vigente',true),
    ('Doc rascunho marcado público','Governança','rascunho.pdf','rascunho',true),
    ('Doc vigente interno','Governança','interno.pdf','vigente',false),
    ('Doc vigente com link externo','Governança','https://exemplo.org/doc.pdf','vigente',true);
  insert into storage.objects (bucket_id, name) values
    ('documentos','vigente.pdf'), ('documentos','rascunho.pdf'), ('documentos','interno.pdf');
`)

// --- 2. funções de gatilho fora da API (028) ---------------------------------
secao("2. FUNÇÕES DE GATILHO — fora do alcance da API e, mesmo assim, disparando (B5)")

const GATILHOS = [
  "cascatear_desconclusao",
  "guardar_cargo",
  "guardar_perfil_novo",
  "guardar_publicacao_documento",
  "handle_new_user",
  "registrar_termos_aceitos",
  "validar_ordem_progresso",
  "exigir_email_institucional",
]

for (const nome of GATILHOS) {
  const r = await tenta(`
    select has_function_privilege('anon', p.oid, 'execute') as a,
           has_function_privilege('authenticated', p.oid, 'execute') as u
      from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = 'public' and p.proname = '${nome}'`)
  const l = r.rows[0]
  checar(
    `${nome}(): sem EXECUTE para anon e authenticated`,
    Boolean(l) && l.a === false && l.u === false,
    l ? `anon=${l.a} authenticated=${l.u}` : "função não existe",
  )
}

const expostas = await tenta(`
  select p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.prosecdef
     and p.prorettype in ('trigger'::regtype, 'event_trigger'::regtype)
     and (has_function_privilege('anon', p.oid, 'execute')
       or has_function_privilege('authenticated', p.oid, 'execute'))
   order by 1`)
checar(
  "nenhuma função de gatilho SECURITY DEFINER executável pela API (o que o advisor lista)",
  expostas.rows.length === 0,
  expostas.rows.map((x) => x.proname).join(", "),
)

// O que `anon` chama por RPC é uma lista curta, escolhida: cada uma exige token
// ou caminho e só responde sim/não (ou o feed); a da 037 só insere e-mail e não
// devolve nada. Entrou outra? Vai aparecer aqui.
const anonChama = await tenta(`
  select p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.prosecdef and has_function_privilege('anon', p.oid, 'execute')
   order by 1`)
const esperadasAnon = ["calendario_token_valido", "documento_e_publico", "entrar_na_lista_de_espera", "feed_do_calendario"]
checar(
  "SECURITY DEFINER chamável por anon = só as quatro escolhidas",
  JSON.stringify(anonChama.rows.map((x) => x.proname)) === JSON.stringify(esperadasAnon),
  anonChama.rows.map((x) => x.proname).join(", "),
)

const rpcGatilho = await anon(`select public.handle_new_user()`)
checar("anon chamando handle_new_user() por RPC: negado", !rpcGatilho.ok)

// Sem EXECUTE para ninguém da API, os gatilhos têm de continuar valendo. Cada
// verificação abaixo dispara um deles como o papel que, em produção, o dispara.
const semNada = await tenta(`
  select count(*)::int as n from pg_proc p join pg_namespace s on s.oid = p.pronamespace
   where s.nspname = 'public' and has_function_privilege('sem_execute', p.oid, 'execute')
     and p.proname in ('handle_new_user','registrar_termos_aceitos','exigir_email_institucional')`)
checar("o papel de prova não tem EXECUTE em nenhuma função de cadastro", semNada.rows[0]?.n === 0, String(semNada.rows[0]?.n))
const cadastroSemExecute = await semExecute(`
  insert into auth.users (id, email, raw_user_meta_data)
  values ('77777777-7777-4777-8777-777777777777', 'sem.execute@ufscar.br', '{"nome_completo":"Sem Execute","termos_versao":"2026-10"}'::jsonb)
  returning id`)
checar("cadastro por papel SEM nenhum EXECUTE conclui (o privilégio não é conferido no disparo)", passa(cadastroSemExecute), cadastroSemExecute.erro)
const efeitos = await tenta(`
  select (select count(*)::int from public.perfis where id = '77777777-7777-4777-8777-777777777777') as perfil,
         (select count(*)::int from public.termos_aceitos where usuario_id = '77777777-7777-4777-8777-777777777777') as termos`)
checar("…e os dois gatilhos de cadastro agiram (perfil e aceite)", efeitos.rows[0]?.perfil === 1 && efeitos.rows[0]?.termos === 1, JSON.stringify(efeitos.rows[0]))

const cadastro = await gotrue(`
  insert into auth.users (id, email, raw_user_meta_data)
  values ('66666666-6666-4666-8666-666666666666', 'recem@estudante.ufscar.br',
          '{"nome_completo":"Recém Chegada","curso":"Eng. de Computação","termos_versao":"2026-10"}'::jsonb)
  returning id`)
checar("cadastro pelo GoTrue (supabase_auth_admin) conclui", passa(cadastro), cadastro.erro)
const perfilNovo = await tenta(
  `select nome_completo, curso, aprovado, cargo from public.perfis where id = '66666666-6666-4666-8666-666666666666'`,
)
checar(
  "handle_new_user disparou: perfil criado com nome e curso, sem aprovação nem cargo",
  perfilNovo.rows[0]?.nome_completo === "Recém Chegada" &&
    perfilNovo.rows[0]?.curso === "Eng. de Computação" &&
    perfilNovo.rows[0]?.aprovado === false &&
    perfilNovo.rows[0]?.cargo == null,
  JSON.stringify(perfilNovo.rows[0] ?? null),
)
const termos = await tenta(
  `select versao_documento from public.termos_aceitos where usuario_id = '66666666-6666-4666-8666-666666666666'`,
)
checar(
  "registrar_termos_aceitos disparou: aceite gravado com a versão do cadastro",
  termos.rows[0]?.versao_documento === "2026-10",
  JSON.stringify(termos.rows),
)

const apropria = await como(NOVO, `update public.perfis set cargo = 'Presidente' where id = '${NOVO}' returning 1`)
checar("guardar_cargo disparou: não aprovado não se dá cargo", bloqueado(apropria), apropria.erro)

await db.exec(`delete from public.perfis where id = '${NOVO}'`)
const perfilForjado = await como(
  NOVO,
  `insert into public.perfis (id, nome_completo, cargo, aprovado) values ('${NOVO}','Esperta','Presidente', true) returning cargo, aprovado`,
)
checar(
  "guardar_perfil_novo disparou: perfil criado pelo dono nunca nasce com cargo ou aprovação",
  bloqueado(perfilForjado) || (!perfilForjado.rows[0].aprovado && perfilForjado.rows[0].cargo == null),
  JSON.stringify(perfilForjado.rows[0] ?? perfilForjado.erro),
)
await db.exec(`update public.perfis set nome_completo = 'Novo' where id = '${NOVO}'`)

// 043: a trava de ordem saiu (decisão de 24/11/2026) e o membro não marca mais
// "concluído": comprovar passa por enviar_comprovacao() e por um revisor.
const modulo = async (ordem) =>
  (await db.query(`select id from public.modulos where nivel = 'Fundamental' and ordem = ${ordem}`)).rows[0]?.id
const m2 = await modulo(2)
checar("membro não marca competência como concluída sozinho",
  bloqueado(await como(MEMBRO, `insert into public.progresso (usuario_id, modulo_id, concluido_em) values ('${MEMBRO}','${m2}', now()) returning 1`)), "MARCOU")

const docCargo = await como(
  CARGO,
  `insert into public.documentos (titulo, categoria, publico) values ('Cargo publica','Técnico', true) returning 1`,
)
checar(
  "guardar_publicacao_documento disparou: cargo comum não cria documento já público",
  !docCargo.ok && /diretoria/i.test(docCargo.erro ?? ""),
  docCargo.erro,
)
const docRascunho = await como(
  CARGO,
  `insert into public.documentos (titulo, categoria) values ('Cargo cria rascunho','Técnico') returning 1`,
)
checar("…mas cria rascunho", passa(docRascunho), docRascunho.erro)
const docDiretoria = await como(
  P,
  `update public.documentos set publico = true where titulo = 'Cargo cria rascunho' returning 1`,
)
checar("…e a diretoria o publica", passa(docDiretoria), docDiretoria.erro)

// --- 3. fronteira de autorização depois do login -----------------------------
secao("3. DEPOIS DO LOGIN — conta nova, cargo sem aprovação, autoria, frente")

const sobe = await como(NOVO, `update public.perfis set aprovado = true where id = '${NOVO}' returning 1`)
checar("conta nova não se auto-aprova", bloqueado(sobe), sobe.erro)
for (const [rotulo, sql] of [
  ["o diretório de membros", `select 1 from public.perfis where id <> '${NOVO}'`],
  ["as atas", `select 1 from public.atas`],
  ["o patrimônio", `select 1 from public.patrimonio`],
  ["os eventos", `select 1 from public.eventos`],
  ["os documentos", `select 1 from public.documentos`],
  ["o valor do patrimônio (RPC)", `select public.valor_patrimonio_atual() as v where public.valor_patrimonio_atual() is not null`],
]) {
  const r = await como(NOVO, sql)
  checar(`conta não aprovada não lê ${rotulo}`, bloqueado(r), r.ok ? `${r.rows.length} linha(s)` : "")
}

await db.exec(`update public.perfis set aprovado = false where id = '${CARGO}'`)
for (const [rotulo, sql] of [
  ["atas", `select 1 from public.atas`],
  ["patrimônio", `select 1 from public.patrimonio`],
]) {
  const r = await como(CARGO, sql)
  checar(`cargo SEM aprovação não lê ${rotulo}`, bloqueado(r), `${r.rows.length} linha(s)`)
}
await db.exec(`update public.perfis set aprovado = true where id = '${CARGO}'`)

const lerAta = await como(CARGO, `select 1 from public.atas`)
checar("cargo aprovado lê atas", passa(lerAta), lerAta.erro)
const lerAtaMembro = await como(MEMBRO, `select 1 from public.atas`)
checar("membro aprovado sem cargo lê atas (038, Regimento art. 35 § 1º)", passa(lerAtaMembro), lerAtaMembro.erro)
const escreveAtaMembro = await como(MEMBRO, `insert into public.atas (data_reuniao, tipo, pauta, decisoes, presentes) values (current_date,'Geral','p','d','t') returning 1`)
checar("membro sem cargo continua sem escrever ata", bloqueado(escreveAtaMembro), "ESCREVEU")

await db.exec(`insert into public.avisos (titulo, conteudo, autor_id) values ('semente','x','${P}')`)
const aviso = await como(CARGO, `insert into public.avisos (titulo, conteudo, autor_id) values ('Forjado','texto','${P}') returning autor_id`)
checar("aviso assinado como outra pessoa sai com o autor verdadeiro", passa(aviso) && aviso.rows[0].autor_id === CARGO, JSON.stringify(aviso.rows[0] ?? aviso.erro))
const evento = await como(CARGO, `insert into public.eventos (titulo, tipo, data_inicio, criado_por) values ('Forjado','Reunião', now(), '${P}') returning criado_por`)
checar("evento em nome de outra pessoa sai com o criador verdadeiro", passa(evento) && evento.rows[0].criado_por === CARGO, JSON.stringify(evento.rows[0] ?? evento.erro))
const ata = await como(CARGO, `insert into public.atas (data_reuniao, tipo, pauta, decisoes, presentes, registrado_por) values (current_date,'Geral','p','d','t','${P}') returning registrado_por`)
checar("ata em nome de outra pessoa sai com o registrador verdadeiro", passa(ata) && ata.rows[0].registrado_por === CARGO, JSON.stringify(ata.rows[0] ?? ata.erro))

const frente = await como(CARGO, `update public.perfis set frente = 'Pesquisa' where id = '${CARGO}' returning 1`)
checar("cargo não troca a própria frente", bloqueado(frente), frente.erro)
const sprintAlheio = await como(CARGO, `update public.sprints set titulo = 'alterado' where frente = 'Pesquisa' returning 1`)
checar("cargo de uma frente não edita sprint de outra", bloqueado(sprintAlheio))
const sprintProprio = await como(PESQ, `update public.sprints set titulo = 'da pesquisa' where frente = 'Pesquisa' returning 1`)
checar("…mas edita a da própria", passa(sprintProprio), sprintProprio.erro)
const politicasSprints = await db.query(
  `select cmd from pg_policies where schemaname = 'public' and tablename = 'sprints' order by cmd`,
)
checar(
  "sprints: 5 políticas (1 de leitura, 3 de quem edita e 1 de andamento da 038), sem sobra da 010 (B6)",
  politicasSprints.rows.length === 5,
  `${politicasSprints.rows.length}: ${politicasSprints.rows.map((x) => x.cmd).join(", ")}`,
)

// Controles positivos: sem eles, "bloqueado" também seria o resultado de uma
// consulta quebrada. Quem TEM direito precisa conseguir.
for (const [quem, rotulo, tabela, minimo] of [
  [MEMBRO, "membro aprovado", "perfis", 2],
  [MEMBRO, "membro aprovado", "eventos", 1],
  [MEMBRO, "membro aprovado", "documentos", 1],
  [MEMBRO, "membro aprovado", "sprints", 1],
  [MEMBRO, "membro aprovado", "avisos", 1],
  [CARGO, "cargo aprovado", "patrimonio", 1],
]) {
  const r = await como(quem, `select 1 from public.${tabela}`)
  checar(`${rotulo} lê ${tabela}`, r.ok && r.rows.length >= minimo, r.erro ?? `${r.rows.length} linha(s)`)
}
const valor = await como(CARGO, `select public.valor_patrimonio_atual() as v`)
checar("cargo aprovado vê o valor do patrimônio (RPC)", Number(valor.rows[0]?.v) === 3500, JSON.stringify(valor.rows[0] ?? valor.erro))

// Deriva: em produção as três políticas da 010 sobreviveram à 011. Recria-as
// aqui e confere que a 028 as tira — o teste acima só prova que a ordem
// 001…028 num banco vazio nunca as deixa.
if (!sem.has("028")) {
  for (const nome of ["escrita", "edição", "remoção"]) {
    const cmd = nome === "escrita" ? "insert" : nome === "edição" ? "update" : "delete"
    const clausula = cmd === "insert" ? "with check (true)" : "using (true)"
    await db.exec(`create policy "sprints: ${nome} só na própria trilha" on public.sprints for ${cmd} to authenticated ${clausula}`)
  }
  const sobrando = await db.query(`select 1 from pg_policies where schemaname='public' and tablename='sprints'`)
  await db.exec(readFileSync(path.join(DIR, arquivos.find((f) => f.startsWith("028"))), "utf8"))
  const depois = await db.query(`select 1 from pg_policies where schemaname='public' and tablename='sprints'`)
  checar(
    "028 remove as três políticas da 010 quando elas sobram (8 → 5)",
    sobrando.rows.length === 8 && depois.rows.length === 5,
    `${sobrando.rows.length} → ${depois.rows.length}`,
  )
}

// o único Presidente não pode se trancar para fora
await db.exec(`update public.perfis set cargo = null where id <> '${P}' and cargo in ('Presidente','Vice-Presidente')`)
const tranca = await como(P, `update public.perfis set cargo = null where id = '${P}' returning 1`)
checar("o último Presidente não remove o próprio cargo", bloqueado(tranca), tranca.erro)
await db.exec(`update public.perfis set cargo = 'Presidente' where id = '${P}'`)

for (const nome of ["e_membro", "e_diretoria", "tem_cargo"]) {
  const r = await anon(`select public.${nome}(${nome === "tem_cargo" ? "array['Presidente']" : ""})`)
  checar(`anon não chama ${nome}() por RPC`, !r.ok, r.ok ? "chamou" : "")
}

const bucket = (await db.query(`select public, file_size_limit, allowed_mime_types from storage.buckets where id = 'documentos'`)).rows[0]
checar("bucket 'documentos' existe, é privado e limita tamanho", Boolean(bucket) && bucket.public === false && bucket.file_size_limit === 20 * 1024 * 1024, JSON.stringify(bucket))
checar("…e não aceita SVG", Boolean(bucket) && !(bucket.allowed_mime_types ?? []).some((t) => /svg/i.test(t)), JSON.stringify(bucket?.allowed_mime_types))

// --- 4. vitrine pública de documentos ----------------------------------------
secao("4. VITRINE — o que o visitante enxerga dos documentos (025)")

const tabelaDocs = await anon(`select 1 from public.documentos`)
checar("anon não lê a tabela documentos", bloqueado(tabelaDocs), tabelaDocs.ok ? `${tabelaDocs.rows.length} linha(s)` : "")
const vitrine = await anon(`select titulo, status, arquivo from public.documentos_publicos order by titulo`)
const porTitulo = Object.fromEntries(vitrine.rows.map((x) => [x.titulo, x]))
checar("vitrine lista o vigente e público, com o arquivo", porTitulo["Doc vigente e público"]?.arquivo === "vigente.pdf", JSON.stringify(porTitulo["Doc vigente e público"]))
checar("rascunho marcado público aparece SEM arquivo", porTitulo["Doc rascunho marcado público"] && porTitulo["Doc rascunho marcado público"].arquivo === null)
checar("link externo não é repassado", porTitulo["Doc vigente com link externo"] && porTitulo["Doc vigente com link externo"].arquivo === null)
checar("documento interno não aparece", porTitulo["Doc vigente interno"] === undefined)
const colunasVitrine = Object.keys(vitrine.rows[0] ?? {})
checar(
  "a vitrine não expõe colunas internas",
  !["quando", "quem", "anexos", "publico", "arquivo_url", "tags"].some((c) => colunasVitrine.includes(c)),
  colunasVitrine.join(", "),
)
const objetos = await anon(`select name from storage.objects where bucket_id = 'documentos' order by name`)
checar(
  "anon lê no bucket só o arquivo de documento vigente e público",
  JSON.stringify(objetos.rows.map((x) => x.name)) === JSON.stringify(["vigente.pdf"]),
  objetos.rows.map((x) => x.name).join(", "),
)

// --- 5. calendário (027) ------------------------------------------------------
secao("5. CALENDÁRIO — feed por token, presença e links")

const criaToken = await como(CARGO, `insert into public.calendario_assinaturas (usuario_id) values ('${CARGO}') returning token`)
const TOKEN = criaToken.rows[0]?.token
checar("membro aprovado cria o próprio token", Boolean(TOKEN), criaToken.erro)
const tokenAlheio = await como(MEMBRO, `insert into public.calendario_assinaturas (usuario_id) values ('${CARGO}') returning token`)
checar("…e não cria token em nome de outra pessoa", bloqueado(tokenAlheio), tokenAlheio.erro)
const tokenNovo = await como(NOVO, `insert into public.calendario_assinaturas (usuario_id) values ('${NOVO}') returning token`)
checar("conta não aprovada não cria token", bloqueado(tokenNovo), tokenNovo.erro)

for (const quem of [P, MEMBRO, PESQ]) {
  const r = await como(quem, `select 1 from public.calendario_assinaturas where usuario_id = '${CARGO}'`)
  checar(`ninguém lê o token de outra pessoa (${quem === P ? "nem a diretoria" : quem === MEMBRO ? "membro" : "outro cargo"})`, bloqueado(r), `${r.rows.length} linha(s)`)
}

const feed = await anon(`select titulo from public.feed_do_calendario('${TOKEN}')`)
checar("anon com token válido lê o feed", passa(feed), feed.erro)
const colunasFeed = await tenta(`
  select a.attname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  cross join lateral unnest(p.proargnames, p.proargmodes) as a(attname, modo)
  where n.nspname = 'public' and p.proname = 'feed_do_calendario' and a.modo = 't'`)
checar(
  "o feed não devolve criado_por",
  colunasFeed.rows.length > 0 && !colunasFeed.rows.some((x) => x.attname === "criado_por"),
  colunasFeed.erro ?? colunasFeed.rows.map((x) => x.attname).join(", "),
)
const feedErrado = await anon(`select 1 from public.feed_do_calendario('${ZERO}')`)
checar("token inventado não devolve nada", bloqueado(feedErrado))
const valido = await anon(`select public.calendario_token_valido('${TOKEN}') as v`)
const invalido = await anon(`select public.calendario_token_valido('${ZERO}') as v`)
checar("calendario_token_valido: sim para o certo, não para o inventado", valido.rows[0]?.v === true && invalido.rows[0]?.v === false)

await db.exec(`update public.perfis set aprovado = false where id = '${CARGO}'`)
const semAprovacao = await anon(`select 1 from public.feed_do_calendario('${TOKEN}')`)
const semAprovacaoValido = await anon(`select public.calendario_token_valido('${TOKEN}') as v`)
checar("perder a aprovação encerra o feed na hora", bloqueado(semAprovacao) && semAprovacaoValido.rows[0]?.v === false)
await db.exec(`update public.perfis set aprovado = true where id = '${CARGO}'`)

await como(CARGO, `update public.calendario_assinaturas set token = gen_random_uuid() where usuario_id = '${CARGO}'`)
const antigo = await anon(`select 1 from public.feed_do_calendario('${TOKEN}')`)
checar("trocar o token derruba o link antigo", bloqueado(antigo))

for (const tabela of ["eventos", "calendario_assinaturas", "eventos_presencas"]) {
  const r = await anon(`select 1 from public.${tabela}`)
  checar(`anon não lê ${tabela}`, bloqueado(r), r.ok ? `${r.rows.length} linha(s)` : "")
}

const evId = (await db.query(`select id from public.eventos where titulo = 'Reunião geral'`)).rows[0].id
const minha = await como(MEMBRO, `insert into public.eventos_presencas (evento_id, usuario_id, dia, resposta) values ('${evId}','${MEMBRO}', current_date, 'vou') returning 1`)
checar("membro responde 'vou' para si", passa(minha), minha.erro)
const emNome = await como(MEMBRO, `insert into public.eventos_presencas (evento_id, usuario_id, dia, resposta) values ('${evId}','${CARGO}', current_date, 'nao') returning 1`)
checar("…e não responde por outra pessoa", bloqueado(emNome), emNome.erro)
await como(CARGO, `insert into public.eventos_presencas (evento_id, usuario_id, dia, resposta) values ('${evId}','${CARGO}', current_date, 'vou')`)
const mexe = await como(MEMBRO, `update public.eventos_presencas set resposta = 'nao' where usuario_id = '${CARGO}' returning 1`)
checar("…nem altera a resposta de outra", bloqueado(mexe))
const apaga = await como(MEMBRO, `delete from public.eventos_presencas where usuario_id = '${CARGO}' returning 1`)
checar("…nem apaga", bloqueado(apaga))

const linkRuim = await como(CARGO, `insert into public.eventos (titulo, tipo, data_inicio, link) values ('XSS','Reunião', now(), 'javascript:alert(1)') returning 1`)
checar("evento com link javascript: é recusado pelo banco", !linkRuim.ok && linkRuim.codigo === "23514", linkRuim.erro)
const linkBom = await como(CARGO, `insert into public.eventos (titulo, tipo, data_inicio, link) values ('Online','Reunião', now(), 'https://meet.exemplo.org/abc') returning 1`)
checar("…e o https é aceito", passa(linkBom), linkBom.erro)

// --- 6. inventário (029) ------------------------------------------------------
secao("6. INVENTÁRIO — colunas da planilha, código da etiqueta e listas fechadas (029)")

const lit = (v) => (v === null ? "null" : typeof v === "number" ? String(v) : `'${String(v).replace(/'/g, "''")}'`)
const BASE = { item: "Item de teste", categoria: "Livro", quantidade: 1, status: "Disponível" }
const insereItem = (uid, extra = {}) => {
  const campos = { ...BASE, ...extra }
  return como(
    uid,
    `insert into public.patrimonio (${Object.keys(campos).join(", ")}) values (${Object.values(campos).map(lit).join(", ")}) returning codigo`,
  )
}
const recusado23514 = (r) => !r.ok && r.codigo === "23514"

const colunasPatrimonio = (
  await db.query(`select column_name from information_schema.columns where table_schema = 'public' and table_name = 'patrimonio'`)
).rows.map((x) => x.column_name)
checar(
  "a coluna de frente se chama frente_vinculada (é o nome que a tela pede)",
  colunasPatrimonio.includes("frente_vinculada") && !colunasPatrimonio.includes("trilha_vinculada"),
  colunasPatrimonio.join(", "),
)
const NOVAS = ["codigo", "subcategoria", "fabricante", "modelo", "part_number", "descricao", "datasheet_url", "estado", "origem"]
checar(
  "as nove colunas da planilha existem",
  NOVAS.every((c) => colunasPatrimonio.includes(c)),
  NOVAS.filter((c) => !colunasPatrimonio.includes(c)).join(", "),
)

const semente = await tenta(`select codigo from public.patrimonio where item = 'Osciloscópio'`)
// os quatro kits da 043 já ocupam os primeiros códigos; o que importa é ter código e o próximo ser o seguinte
const numSemente = Number(semente.rows[0]?.codigo?.match(/^GEAR-(\d{3})$/)?.[1])
checar("item que já estava na tabela ganhou código", numSemente > 0, semente.erro ?? semente.rows[0]?.codigo)

const gerado = await insereItem(CARGO)
checar("cargo cadastra sem informar código e recebe o seguinte", gerado.rows[0]?.codigo === `GEAR-${String(numSemente + 1).padStart(3, "0")}`, gerado.erro ?? gerado.rows[0]?.codigo)
const explicito = await insereItem(CARGO, { codigo: " gear-010 " })
checar("código informado é normalizado (maiúsculas, sem espaço)", explicito.rows[0]?.codigo === "GEAR-010", explicito.erro ?? explicito.rows[0]?.codigo)
const depoisDoSalto = await insereItem(CARGO)
checar(
  "o seguinte respeita o maior já gravado (não repete nem volta)",
  depoisDoSalto.rows[0]?.codigo === "GEAR-011",
  depoisDoSalto.erro ?? depoisDoSalto.rows[0]?.codigo,
)
const duplicado = await insereItem(CARGO, { codigo: "GEAR-010" })
checar("código repetido é recusado", !duplicado.ok && duplicado.codigo === "23505", duplicado.erro)
const formatoRuim = await insereItem(CARGO, { codigo: "ABC-1" })
checar(
  "código fora do formato GEAR-NNN é recusado",
  recusado23514(formatoRuim) && formatoRuim.erro.includes("patrimonio_codigo_formato"),
  formatoRuim.erro,
)

const mudaCodigo = await como(CARGO, `update public.patrimonio set codigo = 'GEAR-900' where codigo = 'GEAR-010' returning 1`)
checar("o código de um item não muda depois de gravado", !mudaCodigo.ok && mudaCodigo.codigo === "GE003", mudaCodigo.erro)
const mesmoCodigo = await como(CARGO, `update public.patrimonio set codigo = codigo, estado = 'Usado' where codigo = 'GEAR-010' returning estado`)
checar("…mas regravar o mesmo código junto com outra edição passa", passa(mesmoCodigo), mesmoCodigo.erro)
const emprestar = await como(CARGO, `update public.patrimonio set status = 'Emprestado', responsavel_atual = 'Ana' where codigo = 'GEAR-010' returning status`)
checar("cargo atualiza status e responsável", passa(emprestar), emprestar.erro)

// listas fechadas -----------------------------------------------------------
// O nome da restrição entra na conta: recusar por OUTRO motivo (coluna que não
// existe, tipo errado) não prova que a regra certa está de pé.
for (const [rotulo, extra, restricao] of [
  ["categoria da lista antiga ('Ferramenta')", { categoria: "Ferramenta" }, "patrimonio_categoria_check"],
  ["categoria inventada", { categoria: "Qualquer coisa" }, "patrimonio_categoria_check"],
  ["estado fora das cinco opções", { estado: "Quebrado" }, "patrimonio_estado_check"],
  ["frente que não existe", { frente_vinculada: "Física" }, "patrimonio_frente_check"],
  ["datasheet com javascript:", { datasheet_url: "javascript:alert(1)" }, "patrimonio_datasheet_url_check"],
  ["datasheet com ftp://", { datasheet_url: "ftp://exemplo.org/a.pdf" }, "patrimonio_datasheet_url_check"],
  ["datasheet com espaço", { datasheet_url: "https://exemplo.org/um arquivo.pdf" }, "patrimonio_datasheet_url_check"],
  ["datasheet com data:", { datasheet_url: "data:text/html,<script>1</script>" }, "patrimonio_datasheet_url_check"],
  ["modelo acima do limite", { modelo: "x".repeat(201) }, "patrimonio_campos_curtos_tam"],
  ["descrição acima do limite", { descricao: "x".repeat(5001) }, "patrimonio_descricao_tam"],
  ["quantidade negativa", { quantidade: -1 }, "patrimonio_quantidade_check"],
  ["status inventado", { status: "Perdido" }, "patrimonio_status_check"],
]) {
  const r = await insereItem(CARGO, extra)
  checar(
    `recusa ${rotulo}`,
    recusado23514(r) && r.erro.includes(restricao),
    r.ok ? "GRAVOU" : `erro ${r.codigo ?? "?"}: ${r.erro}`,
  )
}

for (const [rotulo, extra] of [
  ["categoria 'Outros'", { categoria: "Outros" }],
  ["estado 'Com defeito'", { estado: "Com defeito" }],
  ["estado em branco", { estado: null }],
  ["datasheet https", { datasheet_url: "https://exemplo.org/folha-de-dados.pdf" }],
  ["datasheet http", { datasheet_url: "http://exemplo.org/a.pdf" }],
  ["a planilha inteira numa linha", {
    subcategoria: "Motor DC", fabricante: "CHIP SCE", modelo: "RF-300CA 11440", part_number: "X1",
    descricao: "Motor DC para robótica", origem: "Fulano", localizacao: "Armário 2", frente_vinculada: "Competição",
  }],
]) {
  const r = await insereItem(CARGO, extra)
  checar(`aceita ${rotulo}`, passa(r), r.erro)
}

// quem pode o quê — não mudou ----------------------------------------------
const membroInsere = await insereItem(MEMBRO)
checar("membro sem cargo não cadastra item", !membroInsere.ok, "GRAVOU")
const novoInsere = await insereItem(NOVO)
checar("conta não aprovada não cadastra item", !novoInsere.ok, "GRAVOU")
const anonInsere = await anon(`insert into public.patrimonio (item, categoria, quantidade, status) values ('x','Livro',1,'Disponível')`)
checar("visitante não cadastra item", !anonInsere.ok, "GRAVOU")
const membroEdita = await como(MEMBRO, `update public.patrimonio set status = 'Baixado' where codigo = 'GEAR-010' returning 1`)
checar("membro sem cargo não edita item", bloqueado(membroEdita))
for (const [quem, rotulo] of [[CARGO, "cargo"], [P, "Presidente"]]) {
  const apaga = await como(quem, `delete from public.patrimonio where codigo = 'GEAR-010' returning 1`)
  checar(`ninguém apaga item (${rotulo}): baixa-se com status 'Baixado'`, bloqueado(apaga))
}
const gatilhoAberto = await tenta(`
  select has_function_privilege('anon', 'public.guardar_codigo_patrimonio()', 'execute') as a,
         has_function_privilege('authenticated', 'public.guardar_codigo_patrimonio()', 'execute') as u`)
checar(
  "a função do gatilho de código não é chamável pela API (e o gatilho dispara mesmo assim, como acima)",
  gatilhoAberto.rows[0]?.a === false && gatilhoAberto.rows[0]?.u === false,
  JSON.stringify(gatilhoAberto.rows[0]),
)

// --- 7. importação da planilha (lib/inventario.ts → SQL) ------------------------
secao("7. IMPORTAÇÃO — o SQL gerado a partir da planilha grava e não sobrescreve")

const CSV_FIXTURE = [
  "ID,Nome,Categoria,Subcategoria,Fabricante,Modelo,Part-number,Descrição,Datasheet,Quantidade,Estado,Observações,Origem,Localização,Responsável",
  `GEAR-501,Arduino Cookbook,Livro,,O'Reilly Media,Terceira Edição,,"Receitas, com ""aspas""\ne quebra de linha",,1,Seminovo,Amassado,Fulano`,
  "GEAR-502,Motor DC RF-300CA,Componentes eletromecânicos,Motor DC,CHIP SCE,RF-300CA 11440,,Motor DC para robótica,https://exemplo.org/rf300.pdf,10,Usado,,Fulano",
  "GEAR-503,LAFVIN 4WD,Robôs e kits robóticos,Carro robô,LAFVIN,V2,,Kit de carro robô,Abrir,1,,,GEAR",
].join("\n")
const importacao = lerPlanilha(CSV_FIXTURE)
checar("a planilha de teste é lida sem erro", importacao.erros.length === 0 && importacao.itens.length === 3, importacao.erros.join(" | "))
const SQL_IMPORTAR = sqlDeImportacao(importacao.itens)

const importou = await tenta(SQL_IMPORTAR)
checar("o SQL gerado executa", importou.ok, importou.erro)
const gravados = await tenta(`select codigo, item, descricao, fabricante, estado, datasheet_url, status, origem from public.patrimonio where codigo like 'GEAR-50_' order by codigo`)
checar("os três itens entraram", gravados.rows.length === 3, `${gravados.rows.length} linha(s)`)
checar(
  "aspa simples, aspas duplas e quebra de linha chegam como estavam",
  gravados.rows[0]?.fabricante === "O'Reilly Media" && gravados.rows[0]?.descricao === 'Receitas, com "aspas"\ne quebra de linha',
  JSON.stringify(gravados.rows[0]),
)
checar("estado em branco entra como nulo; status entra Disponível", gravados.rows[2]?.estado === null && gravados.rows[2]?.status === "Disponível")
checar("o datasheet 'Abrir' não virou link", gravados.rows[2]?.datasheet_url === null && gravados.rows[1]?.datasheet_url === "https://exemplo.org/rf300.pdf")

await como(CARGO, `update public.patrimonio set localizacao = 'Armário 9', status = 'Emprestado', responsavel_atual = 'Ana' where codigo = 'GEAR-501'`)
const denovo = await tenta(SQL_IMPORTAR)
const aposReimportar = await tenta(`select localizacao, status, responsavel_atual from public.patrimonio where codigo = 'GEAR-501'`)
const contagem = await tenta(`select count(*)::int as n from public.patrimonio where codigo like 'GEAR-50_'`)
checar("importar de novo não dá erro nem duplica", denovo.ok && contagem.rows[0]?.n === 3, denovo.erro ?? `${contagem.rows[0]?.n} linhas`)
checar(
  "…e não desfaz o que a diretoria editou no site",
  aposReimportar.rows[0]?.localizacao === "Armário 9" && aposReimportar.rows[0]?.status === "Emprestado" && aposReimportar.rows[0]?.responsavel_atual === "Ana",
  JSON.stringify(aposReimportar.rows[0]),
)
const aposImportacao = await insereItem(CARGO)
checar(
  "o primeiro item cadastrado depois da importação continua a numeração (GEAR-504)",
  aposImportacao.rows[0]?.codigo === "GEAR-504",
  aposImportacao.erro ?? aposImportacao.rows[0]?.codigo,
)
const importacaoDoMembro = await como(MEMBRO, SQL_IMPORTAR)
checar("quem não tem cargo não consegue importar", !importacaoDoMembro.ok, "IMPORTOU")

// --- 8. a 029 sobre um banco que já tinha itens --------------------------------
secao("8. MIGRAÇÃO SOBRE DADOS ANTIGOS — a 029 traduz o que já existia, sem perder nada")

const bancoAntigo = new PGlite()
await bancoAntigo.exec(PREAMBULO)
for (const arquivo of arquivos.filter((f) => f.slice(0, 3) < "029")) {
  await bancoAntigo.exec(readFileSync(path.join(DIR, arquivo), "utf8"))
}
await bancoAntigo.exec(`
  insert into public.patrimonio (item, categoria, quantidade, status, trilha_vinculada, localizacao, observacoes, valor_estimado, created_at) values
    ('Rover bancoAntigo',        'Robô',                       1,   'Disponível', 'Competição', 'Sala 1', 'obs do rover', 1200, '2026-01-01'),
    ('Osciloscópio bancoAntigo', 'Ferramenta',                 1,   'Emprestado', null, null, null, null, '2026-01-02'),
    ('Resistores',          'Consumível',                 500, 'Disponível', null, null, null, null, '2026-01-03'),
    ('Notebook',            'Equipamento de Informática', 1,   'Disponível', null, null, null, null, '2026-01-04'),
    ('Perfil de alumínio',  'Mecânica/Estrutura',         4,   'Disponível', null, null, null, null, '2026-01-05'),
    ('Peça solta',          'Outro',                      1,   'Baixado',    null, null, null, null, '2026-01-06'),
    ('Placa',               'Componente Eletrônico',      2,   'Disponível', null, null, null, null, '2026-01-07');
`)
let erroNoAntigo = ""
try {
  await bancoAntigo.exec(readFileSync(path.join(DIR, arquivos.find((f) => f.startsWith("029"))), "utf8"))
} catch (e) {
  erroNoAntigo = String(e.message).split("\n")[0]
}
checar("a 029 aplica sobre um banco com sete itens antigos", erroNoAntigo === "", erroNoAntigo)

const depois = await bancoAntigo.query(`select codigo, item, categoria, quantidade, frente_vinculada, localizacao, observacoes, valor_estimado::int as valor from public.patrimonio order by codigo`)
checar("nenhum item se perdeu", depois.rows.length === 7, `${depois.rows.length} linhas`)
checar("as quantidades somam o mesmo (510)", depois.rows.reduce((s, x) => s + x.quantidade, 0) === 510)
checar(
  "os códigos seguem a ordem de cadastro, de GEAR-001 a GEAR-007",
  depois.rows.map((x) => x.codigo).join() === "GEAR-001,GEAR-002,GEAR-003,GEAR-004,GEAR-005,GEAR-006,GEAR-007" &&
    depois.rows[0]?.item === "Rover bancoAntigo" && depois.rows[6]?.item === "Placa",
  depois.rows.map((x) => `${x.codigo}=${x.item}`).join(" | "),
)
checar(
  "as categorias antigas viram as da planilha",
  depois.rows.map((x) => x.categoria).join("|") ===
    "Robôs e kits robóticos|Ferramentas|Materiais|Outros|Outros|Outros|Componentes eletrônicos",
  depois.rows.map((x) => x.categoria).join("|"),
)
checar(
  "a trilha vinculada sobrevive como frente_vinculada, com localização, observação e valor",
  depois.rows[0]?.frente_vinculada === "Competição" && depois.rows[0]?.localizacao === "Sala 1" &&
    depois.rows[0]?.observacoes === "obs do rover" && depois.rows[0]?.valor === 1200,
  JSON.stringify(depois.rows[0]),
)
let erroDeNovo = ""
try {
  await bancoAntigo.exec(readFileSync(path.join(DIR, arquivos.find((f) => f.startsWith("029"))), "utf8"))
} catch (e) {
  erroDeNovo = String(e.message).split("\n")[0]
}
const depoisDeNovo = await bancoAntigo.query(`select string_agg(codigo, ',' order by codigo) as c from public.patrimonio`)
checar(
  "reexecutar a 029 não muda os códigos",
  erroDeNovo === "" && depoisDeNovo.rows[0]?.c === "GEAR-001,GEAR-002,GEAR-003,GEAR-004,GEAR-005,GEAR-006,GEAR-007",
  erroDeNovo || depoisDeNovo.rows[0]?.c,
)
await bancoAntigo.close()

// --- 030: apagar atas e documentos é só da diretoria --------------------------
secao("030. APAGAR — atas e documentos só a diretoria apaga")

for (const [tabela, insere] of [
  ["atas", `insert into public.atas (data_reuniao, tipo, pauta, decisoes, presentes, registrado_por) values (current_date,'Geral','apagar','d','t','${P}') returning id`],
  ["documentos", `insert into public.documentos (titulo, categoria) values ('Apagar teste','Técnico') returning id`],
]) {
  const id = (await como(P, insere)).rows[0]?.id
  for (const [quem, rotulo] of [[MEMBRO, "membro sem cargo"], [CARGO, "cargo fora da diretoria"]]) {
    const r = await como(quem, `delete from public.${tabela} where id = '${id}' returning 1`)
    checar(`${rotulo} não apaga ${tabela}`, bloqueado(r), "APAGOU")
  }
  const r = await como(P, `delete from public.${tabela} where id = '${id}' returning 1`)
  checar(`diretoria apaga ${tabela}`, passa(r), r.erro)
}

// --- 037: lista de espera do próximo ciclo ------------------------------------
secao("037. LISTA DE ESPERA — visitante entra, só cargo lê")

checar("anônimo entra na lista", (await anon(`select public.entrar_na_lista_de_espera('  Fulano@Exemplo.com ')`)).ok)
const repetido = await anon(`select public.entrar_na_lista_de_espera('fulano@exemplo.com')`)
checar("e-mail repetido não dá erro (não revela quem já está)", repetido.ok, repetido.erro)
checar("e-mail inválido é recusado", !(await anon(`select public.entrar_na_lista_de_espera('nao-e-email')`)).ok)
checar("parâmetro de mailto no e-mail é recusado", !(await anon(`select public.entrar_na_lista_de_espera('a@b.com&body=oi')`)).ok)
checar("anônimo não lê a lista", bloqueado(await anon(`select email from public.lista_de_espera`)), "LEU")
checar("anônimo não insere direto", !(await anon(`insert into public.lista_de_espera (email) values ('x@y.com')`)).ok)
checar("membro sem cargo não lê", bloqueado(await como(MEMBRO, `select email from public.lista_de_espera`)), "LEU")
const lida = await como(CARGO, `select email from public.lista_de_espera`)
checar("cargo lê, já normalizado", lida.ok && lida.rows.length === 1 && lida.rows[0].email === "fulano@exemplo.com", JSON.stringify(lida.rows))
checar("membro sem cargo não apaga", bloqueado(await como(MEMBRO, `delete from public.lista_de_espera returning 1`)), "APAGOU")
checar("cargo apaga", passa(await como(CARGO, `delete from public.lista_de_espera returning 1`)))

// --- 038: agenda pública e ciclos do processo seletivo ------------------------
secao("038. AGENDA PÚBLICA E CICLOS — só o recorte publicável sai")

const evPriv = (await como(P, `insert into public.eventos (titulo, tipo, data_inicio, link) values ('Reunião interna','Reunião', now() + interval '1 day', 'https://meet.example/x') returning id`)).rows[0]?.id
const evPub = (await como(P, `insert into public.eventos (titulo, tipo, data_inicio, publico, link) values ('Oficina aberta','Outro', now() + interval '2 days', true, 'https://meet.example/y') returning id`)).rows[0]?.id
const agenda = await anon(`select * from public.agenda_publica`)
checar("anônimo vê só o evento público", agenda.ok && agenda.rows.length === 1 && agenda.rows[0].id === evPub, agenda.erro ?? JSON.stringify(agenda.rows.map((r) => r.titulo)))
checar("agenda pública não expõe link nem autor", agenda.ok && !("link" in (agenda.rows[0] ?? {})) && !("criado_por" in (agenda.rows[0] ?? {})))
checar("anônimo continua sem ler eventos direto", bloqueado(await anon(`select id from public.eventos`)), "LEU")
await como(P, `delete from public.eventos where id in ('${evPriv}','${evPub}')`)

const emDias = (n) => `((now() at time zone 'America/Sao_Paulo')::date + ${n})`
checar("ciclo com menos de 7 dias de antecedência é recusado",
  !(await como(P, `insert into public.ciclos_selecao (titulo, inscricoes_de, inscricoes_ate) values ('Cedo demais', ${emDias(3)}, ${emDias(10)})`)).ok)
checar("cargo fora da diretoria não cria ciclo",
  bloqueado(await como(CARGO, `insert into public.ciclos_selecao (titulo, inscricoes_de, inscricoes_ate) values ('Tesouraria', ${emDias(8)}, ${emDias(20)}) returning id`)), "CRIOU")
const ciclo = await como(P, `insert into public.ciclos_selecao (titulo, inscricoes_de, inscricoes_ate, edital_url) values ('Ciclo 2027.1', ${emDias(8)}, ${emDias(20)}, 'https://exemplo.com/edital.pdf') returning id`)
checar("diretoria cria ciclo com 7+ dias", passa(ciclo), ciclo.erro)
checar("corrigir título de ciclo não esbarra na antecedência",
  passa(await como(P, `update public.ciclos_selecao set titulo = 'Ciclo 2027/1' where id = '${ciclo.rows[0]?.id}' returning 1`)))
const pub = await anon(`select * from public.ciclo_publico`)
checar("anônimo vê o próximo ciclo, sem autor", pub.ok && pub.rows[0]?.titulo === "Ciclo 2027/1" && !("criado_por" in (pub.rows[0] ?? {})), pub.erro ?? JSON.stringify(pub.rows))
checar("anônimo não lê ciclos_selecao direto", bloqueado(await anon(`select id from public.ciclos_selecao`)), "LEU")
checar("membro sem cargo não lê ciclos_selecao", bloqueado(await como(MEMBRO, `select id from public.ciclos_selecao`)), "LEU")

// --- 039: chamada sem escrita anônima ---------------------------------------
secao("039. CHAMADA — anônimo barrado pela autorização, não pelo gatilho")
const chamadaAnon = await anon(`insert into public.eventos_chamada (dia, usuario_id, horas) values (current_date, '${MEMBRO}', 1)`)
checar("anônimo recebe 42501 ao gravar presença", !chamadaAnon.ok && chamadaAnon.codigo === "42501", `${chamadaAnon.codigo} ${chamadaAnon.erro}`)

// --- 040: membros participam -----------------------------------------------------
secao("040. PARTICIPAÇÃO — membro da trilha escreve no sprint, e só no andamento")

const FORA = "7b7b7b7b-7b7b-4b7b-8b7b-7b7b7b7b7b7b" // aprovado, sem cargo, de OUTRA trilha
await db.exec(`insert into auth.users (id, email) values ('${FORA}', 'fora@estudante.ufscar.br')`)
await db.exec(`
  update public.perfis set nome_completo='Fora', aprovado=true, frente='Competição' where id='${FORA}';
  update public.perfis set frente='Pesquisa' where id='${MEMBRO}';
`)
const sp = (await tenta(`insert into public.sprints (frente, titulo, descricao, status) values ('Pesquisa','Sprint 038','x','Planejado') returning id`)).rows[0].id
const spResp = (await tenta(`insert into public.sprints (frente, titulo, descricao, status, responsavel_id) values ('Projetos','Sprint com responsável','x','Planejado','${FORA}') returning id`)).rows[0].id

const diario = await como(MEMBRO, `insert into public.sprint_atualizacoes (sprint_id, texto) values ('${sp}','fiz o teste') returning autor_id`)
checar("membro da trilha escreve no diário, assinado por ele", passa(diario) && diario.rows[0].autor_id === MEMBRO, diario.erro)
checar("membro de outra trilha não escreve no diário", bloqueado(await como(FORA, `insert into public.sprint_atualizacoes (sprint_id, texto) values ('${sp}','intruso') returning 1`)), "ESCREVEU")
checar("responsável escreve no diário mesmo sendo de outra trilha", passa(await como(FORA, `insert into public.sprint_atualizacoes (sprint_id, texto) values ('${spResp}','sou o responsável') returning 1`)))
checar("conta não aprovada não escreve no diário", bloqueado(await como(NOVO, `insert into public.sprint_atualizacoes (sprint_id, texto) values ('${sp}','x') returning 1`)), "ESCREVEU")

const andamento = await como(MEMBRO, `update public.sprints set progresso = 40, proximo_passo = 'soldar a placa', status = 'Em andamento' where id = '${sp}' returning progresso, atualizado_por`)
checar("membro da trilha atualiza progresso, próximo passo e status", passa(andamento) && andamento.rows[0].progresso === 40 && andamento.rows[0].atualizado_por === MEMBRO, andamento.erro)
checar("membro da trilha marca bloqueado", passa(await como(MEMBRO, `update public.sprints set status = 'Bloqueado' where id = '${sp}' returning 1`)))
for (const [rotulo, set] of [
  ["o título", `titulo = 'tomado'`],
  ["o responsável", `responsavel_id = '${MEMBRO}'`],
  ["a trilha", `frente = 'Projetos'`],
  ["as datas", `data_fim = current_date`],
]) {
  const r = await como(MEMBRO, `update public.sprints set ${set} where id = '${sp}' returning 1`)
  checar(`membro da trilha não muda ${rotulo} do sprint`, !r.ok && r.codigo === "42501", r.ok ? "MUDOU" : r.erro)
}
const conclui = await como(MEMBRO, `update public.sprints set status = 'Concluído' where id = '${sp}' returning 1`)
checar("membro da trilha não conclui o sprint", !conclui.ok && conclui.codigo === "42501", conclui.ok ? "CONCLUIU" : conclui.erro)
checar("membro de outra trilha não atualiza o andamento", bloqueado(await como(FORA, `update public.sprints set progresso = 99 where id = '${sp}' returning 1`)), "MUDOU")
checar("membro da trilha não apaga o sprint", bloqueado(await como(MEMBRO, `delete from public.sprints where id = '${sp}' returning 1`)), "APAGOU")
checar("diretor da trilha continua editando tudo e conclui", passa(await como(PESQ, `update public.sprints set titulo = 'Sprint 038 revisto', status = 'Concluído' where id = '${sp}' returning 1`)))
checar("sprint concluído não é reaberto por membro", !(await como(MEMBRO, `update public.sprints set status = 'Em andamento' where id = '${sp}' returning 1`)).ok)

const tarefa = await como(MEMBRO, `insert into public.sprint_tarefas (sprint_id, titulo, responsavel_id, pronto_quando) values ('${sp}','medir a bateria','${MEMBRO}','tensão anotada') returning criado_por`)
checar("membro da trilha cria tarefa", passa(tarefa) && tarefa.rows[0].criado_por === MEMBRO, tarefa.erro)
checar("membro de outra trilha não cria tarefa", bloqueado(await como(FORA, `insert into public.sprint_tarefas (sprint_id, titulo, pronto_quando) values ('${sp}','x','y') returning 1`)), "CRIOU")

secao("040. FORMULÁRIO ENVIADO — só o autor muda o conteúdo")
const reg = (await como(MEMBRO, `insert into public.registros (modelo, titulo, dados, status) values ('pitch_projeto','Pitch','{"a":1}','enviado') returning id`)).rows[0]?.id
const adultera = await como(CARGO, `update public.registros set dados = '{"a":2}' where id = '${reg}' returning 1`)
checar("cargo não reescreve registro enviado por outra pessoa", !adultera.ok && adultera.codigo === "42501", adultera.ok ? "REESCREVEU" : adultera.erro)
checar("o autor corrige o próprio registro enviado", passa(await como(MEMBRO, `update public.registros set dados = '{"a":3}' where id = '${reg}' returning 1`)))
checar("cargo ainda devolve com nota", passa(await como(CARGO, `update public.registros set status = 'devolvido', decisao_nota = 'faltou escopo' where id = '${reg}' returning 1`)))
checar("cargo ainda aprova", passa(await como(CARGO, `update public.registros set status = 'aprovado' where id = '${reg}' returning 1`)))

secao("040. PONTAS SOLTAS — conta não aprovada e teto da lista de espera")
checar("conta não aprovada não cria meta", bloqueado(await como(NOVO, `insert into public.metas (usuario_id, titulo, prazo) values ('${NOVO}','x', current_date) returning 1`)), "CRIOU")
checar("membro aprovado cria meta", passa(await como(MEMBRO, `insert into public.metas (usuario_id, titulo, prazo) values ('${MEMBRO}','entregar relatório', current_date) returning 1`)))
await db.exec(`insert into public.lista_de_espera (email) select 'lote' || g || '@exemplo.com' from generate_series(1, 40) g`)
const cheio = await anon(`select public.entrar_na_lista_de_espera('mais.um@exemplo.com')`)
checar("lista de espera recusa depois de 40 inscrições na hora", !cheio.ok && cheio.codigo === "GE007", cheio.ok ? "ACEITOU" : cheio.erro)
await db.exec(`update public.lista_de_espera set criado_em = now() - interval '2 hours'`)
checar("passada a hora, a lista volta a aceitar", (await anon(`select public.entrar_na_lista_de_espera('depois@exemplo.com')`)).ok)

// --- 041: trilha pelo cargo -------------------------------------------------------
secao("041. TRILHA PELO CARGO — diretor e vice ganham a frente do cargo")

const DIR41 = "41414141-4141-4141-8141-414141414141" // vira Diretor de Projetos sem frente
await db.exec(`insert into auth.users (id, email) values ('${DIR41}', 'dir@estudante.ufscar.br')`)
await db.exec(`update public.perfis set nome_completo='Dir', aprovado=true, frente=null where id='${DIR41}'`)
const virouDiretor = await como(P, `update public.perfis set cargo = 'Diretor de Projetos' where id = '${DIR41}' returning frente`)
checar("Presidente dá cargo de diretor e a frente vem junto", passa(virouDiretor) && virouDiretor.rows[0]?.frente === "Projetos", virouDiretor.erro ?? JSON.stringify(virouDiretor.rows))
const spDir = await como(DIR41, `insert into public.sprints (frente, titulo, descricao, status) values ('Projetos','Sprint do diretor','x','Planejado') returning id`)
checar("diretor cria sprint na própria trilha sem ninguém preencher a frente", passa(spDir), spDir.erro)
checar("diretor continua sem criar sprint em outra trilha", bloqueado(await como(DIR41, `insert into public.sprints (frente, titulo, descricao, status) values ('Pesquisa','intruso','x','Planejado') returning id`)), "CRIOU")
const tentaTrocar = await como(P, `update public.perfis set frente = 'Pesquisa' where id = '${DIR41}' returning frente`)
checar("frente de diretor não diverge do cargo", passa(tentaTrocar) && tentaTrocar.rows[0]?.frente === "Projetos", tentaTrocar.erro ?? JSON.stringify(tentaTrocar.rows))
const vice = await como(P, `update public.perfis set cargo = 'Vice-diretor de Competição' where id = '${DIR41}' returning frente`)
checar("vice-diretor também carrega a trilha", passa(vice) && vice.rows[0]?.frente === "Competição", vice.erro)
const outro = await como(P, `update public.perfis set cargo = 'Marketing' where id = '${DIR41}' returning frente`)
checar("cargo que não é de trilha mantém a frente que estava", passa(outro) && outro.rows[0]?.frente === "Competição", outro.erro)
checar("trilha_do_cargo ignora cargos fora de trilha", (await tenta(`select public.trilha_do_cargo('Presidente') is null as ok`)).rows[0]?.ok === true)

// --- 042: organização, fase 1 ----------------------------------------------------
secao("042. QUATRO TRILHAS — Projetos vira Desenvolvimento e Projetos sem perder dado")

{
  const antigo = new PGlite()
  await antigo.exec(PREAMBULO)
  for (const arquivo of arquivos.filter((f) => f.slice(0, 3) < "042")) {
    await antigo.exec(readFileSync(path.join(DIR, arquivo), "utf8"))
  }
  const ANT = "42424242-4242-4242-8242-424242424242"
  await antigo.exec(`
    insert into auth.users (id, email) values ('${ANT}', 'antigo@estudante.ufscar.br');
    update public.perfis set aprovado = true, cargo = 'Vice-diretor de Projetos' where id = '${ANT}';
    insert into public.sprints (frente, titulo, descricao, status) values ('Projetos','Sprint antigo','x','Em andamento');
    insert into public.sprint_tarefas (sprint_id, titulo, feita, responsavel_id)
      select id, 'tarefa feita', true, '${ANT}' from public.sprints;
    insert into public.sprint_tarefas (sprint_id, titulo, responsavel_id)
      select id, 'tarefa com dono', '${ANT}' from public.sprints;
    insert into public.sprint_tarefas (sprint_id, titulo) select id, 'tarefa sem dono' from public.sprints;
  `)
  const m42 = readFileSync(path.join(DIR, arquivos.find((f) => f.startsWith("042"))), "utf8")
  let erro = ""
  try { await antigo.exec(m42); await antigo.exec(m42) } catch (e) { erro = String(e.message).split("\n")[0] }
  checar("a 042 aplica (duas vezes) sobre dados com a trilha antiga", erro === "", erro)
  const p = (await antigo.query(`select cargo, frente from public.perfis where id = '${ANT}'`)).rows[0]
  checar("cargo e frente do vice migram juntos", p?.cargo === "Vice-diretor de Desenvolvimento e Projetos" && p?.frente === "Desenvolvimento e Projetos", JSON.stringify(p))
  const s = (await antigo.query(`select frente from public.sprints`)).rows[0]
  checar("sprint migra de trilha", s?.frente === "Desenvolvimento e Projetos", JSON.stringify(s))
  const t = (await antigo.query(`select titulo, estado, feita from public.sprint_tarefas order by titulo`)).rows
  checar(
    "feita vira estado (Concluída / Em andamento / Aberta) e só na primeira execução",
    t.map((x) => `${x.titulo}=${x.estado}:${x.feita}`).join("|") ===
      "tarefa com dono=Em andamento:false|tarefa feita=Concluída:true|tarefa sem dono=Aberta:false",
    JSON.stringify(t),
  )
  checar("o nome antigo deixa de ser aceito", !(await tentaEm(antigo, `insert into public.sprints (frente, titulo, descricao, status) values ('Projetos','x','x','Planejado')`)).ok)
  checar("Extensão passa a ser aceita", (await tentaEm(antigo, `insert into public.sprints (frente, titulo, descricao, status) values ('Extensão','x','x','Planejado')`)).ok)
  checar("Diretor de Extensão vira cargo válido e carrega a trilha", (await tentaEm(antigo, `update public.perfis set cargo = 'Diretor de Extensão' where id = '${ANT}' returning frente`)).rows[0]?.frente === "Extensão")

  // 045: volta para três trilhas
  const m45 = readFileSync(path.join(DIR, arquivos.find((f) => f.startsWith("045"))), "utf8")
  let recusa = ""
  try { await antigo.exec(m45) } catch (e) { recusa = String(e.message) }
  checar("a 045 para sem mexer em nada se alguém já usa Extensão", recusa.includes("Extensão"), recusa || "APLICOU")
  await antigo.exec(`
    delete from public.sprints where frente = 'Extensão';
    update public.perfis set cargo = 'Vice-diretor de Desenvolvimento e Projetos' where id = '${ANT}';
  `)
  let erro45 = ""
  try { await antigo.exec(m45); await antigo.exec(m45) } catch (e) { erro45 = String(e.message).split("\n")[0] }
  checar("a 045 aplica (duas vezes) depois da 042", erro45 === "", erro45)
  const p45 = (await antigo.query(`select cargo, frente from public.perfis where id = '${ANT}'`)).rows[0]
  checar("cargo e frente voltam para Projetos", p45?.cargo === "Vice-diretor de Projetos" && p45?.frente === "Projetos", JSON.stringify(p45))
  checar("sprints voltam para Projetos", (await antigo.query(`select count(*)::int n from public.sprints where frente <> 'Projetos'`)).rows[0]?.n === 0)
  checar("Extensão deixa de ser aceita", !(await tentaEm(antigo, `insert into public.sprints (frente, titulo, descricao, status) values ('Extensão','x','x','Planejado')`)).ok)
  checar("Projetos volta a ser aceito", (await tentaEm(antigo, `insert into public.sprints (frente, titulo, descricao, status) values ('Projetos','x','x','Planejado')`)).ok)
  checar("página 00 lista três trilhas", (await antigo.query(`select conteudo from public.artigos where slug = 'como-funciona'`)).rows[0]?.conteudo.includes("Competições, Pesquisa ou Projetos"))
  await antigo.close()
}

secao("042. PAPÉIS — nível de formação define quem revisa")

const nivelProprio = await como(MEMBRO, `update public.perfis set nivel_formacao = 'Avançada' where id = '${MEMBRO}' returning 1`)
checar("membro não sobe o próprio nível", !nivelProprio.ok && nivelProprio.codigo === "42501", nivelProprio.ok ? "SUBIU" : nivelProprio.erro)
checar("membro não muda a própria situação (ativo)", !(await como(MEMBRO, `update public.perfis set ativo = false where id = '${MEMBRO}' returning 1`)).ok)
checar("Presidente define o nível de outra pessoa", passa(await como(P, `update public.perfis set nivel_formacao = 'Principal' where id in ('${FORA}', '${PESQ}') returning 1`)))
checar("formação Principal é revisor", (await como(FORA, `select public.e_revisor() as r`)).rows[0]?.r === true)
checar("formação Fundamental não é revisor", (await como(MEMBRO, `select public.e_revisor() as r`)).rows[0]?.r === false)
checar("anônimo não chama e_revisor()", !(await anon(`select public.e_revisor()`)).ok)
await db.exec(`update public.perfis set ativo = false where id = '${PESQ}'`)
checar("revisor inativo deixa de revisar", (await como(PESQ, `select public.e_revisor() as r`)).rows[0]?.r === false)
await db.exec(`update public.perfis set ativo = true where id = '${PESQ}'`)

secao("042. TAREFAS — Pronto quando, responsável único, evidência, revisão por outra pessoa")

const semPronto = await como(MEMBRO, `insert into public.sprint_tarefas (titulo) values ('sem critério') returning 1`)
checar("tarefa sem \"Pronto quando\" é recusada", !semPronto.ok && semPronto.codigo === "GE010", semPronto.ok ? "CRIOU" : semPronto.erro)
const prontoVazio = await como(MEMBRO, `insert into public.sprint_tarefas (titulo, pronto_quando) values ('x', '   ') returning 1`)
checar("\"Pronto quando\" só com espaço também", !prontoVazio.ok && prontoVazio.codigo === "GE010")

const pauta = await como(MEMBRO, `insert into public.sprint_tarefas (titulo, pronto_quando, estado) values ('pauta sem projeto', 'README publicado', 'Concluída') returning id, estado`)
checar("membro cria tarefa sem projeto, que nasce Aberta mesmo pedindo Concluída", passa(pauta) && pauta.rows[0].estado === "Aberta", pauta.erro ?? JSON.stringify(pauta.rows))
const tid = pauta.rows[0]?.id
checar("outra pessoa não edita a tarefa sem projeto alheia", bloqueado(await como(FORA, `update public.sprint_tarefas set titulo = 'tomada' where id = '${tid}' returning 1`)), "EDITOU")
const spOutra = (await tenta(`insert into public.sprints (frente, titulo, descricao, status) values ('Competição','de outra trilha','x','Planejado') returning id`)).rows[0].id
checar("autor não move a pauta para projeto de outra trilha", bloqueado(await como(MEMBRO, `update public.sprint_tarefas set sprint_id = '${spOutra}' where id = '${tid}' returning 1`)), "MOVEU")
checar("autor move a pauta para projeto da própria trilha", passa(await como(MEMBRO, `update public.sprint_tarefas set sprint_id = '${sp}' where id = '${tid}' returning 1`)))
await db.exec(`update public.sprint_tarefas set sprint_id = null where id = '${tid}'`)
const pulaFluxo = await como(MEMBRO, `update public.sprint_tarefas set estado = 'Concluída' where id = '${tid}' returning 1`)
checar("autor não marca Concluída direto", !pulaFluxo.ok && pulaFluxo.codigo === "GE013", pulaFluxo.ok ? "CONCLUIU" : pulaFluxo.erro)
const virouDono = await como(MEMBRO, `update public.sprint_tarefas set responsavel_id = '${MEMBRO}' where id = '${tid}' returning estado`)
checar("criada sem sessão com responsável já nasce Em andamento",
  (await tenta(`insert into public.sprint_tarefas (titulo, pronto_quando, responsavel_id) values ('pelo SQL Editor', 'ok', '${MEMBRO}') returning estado`)).rows[0]?.estado === "Em andamento")
checar("ganhar responsável põe a tarefa Em andamento", passa(virouDono) && virouDono.rows[0].estado === "Em andamento", virouDono.erro)
checar("responsável é um só (uma coluna, sem tabela de vários donos)", (await tenta(`select count(*)::int as n from information_schema.columns where table_name = 'sprint_tarefas' and column_name like 'responsave%'`)).rows[0]?.n === 1)

const semEvid = await como(MEMBRO, `select public.enviar_tarefa_para_revisao('${tid}', '  ')`)
checar("enviar para revisão sem evidência é recusado", !semEvid.ok && semEvid.codigo === "GE011", semEvid.ok ? "ENVIOU" : semEvid.erro)
checar("evidência que não é link é recusada", (await como(MEMBRO, `select public.enviar_tarefa_para_revisao('${tid}', 'fiz')`)).codigo === "GE011")
const alheio = await como(FORA, `select public.enviar_tarefa_para_revisao('${tid}', 'https://github.com/x')`)
checar("só o responsável envia para revisão", !alheio.ok && alheio.codigo === "42501", alheio.ok ? "ENVIOU" : alheio.erro)
checar("responsável envia com evidência", (await como(MEMBRO, `select public.enviar_tarefa_para_revisao('${tid}', 'https://github.com/GEAR-UFSCar/x')`)).ok)
checar("tarefa em revisão não troca de responsável", (await como(MEMBRO, `update public.sprint_tarefas set responsavel_id = '${FORA}' where id = '${tid}' returning 1`)).codigo === "GE013")

const naoRevisor = await como(CARGO, `select public.revisar_tarefa('${tid}', true)`)
checar("quem não é revisor não revisa (nem com cargo)", !naoRevisor.ok && naoRevisor.codigo === "GE014", naoRevisor.ok ? "REVISOU" : naoRevisor.erro)
const semNota = await como(FORA, `select public.revisar_tarefa('${tid}', false, '')`)
checar("pedir ajustes sem comentário é recusado", !semNota.ok && semNota.codigo === "GE015", semNota.ok ? "PEDIU" : semNota.erro)
checar("revisor pede ajustes com comentário", (await como(FORA, `select public.revisar_tarefa('${tid}', false, 'faltou o diagrama')`)).ok)
let st = (await tenta(`select estado, rodadas_ajustes, revisor_id from public.sprint_tarefas where id = '${tid}'`)).rows[0]
checar("ajustes soma 1 rodada e registra o revisor", st?.estado === "Ajustes" && st?.rodadas_ajustes === 1 && st?.revisor_id === FORA, JSON.stringify(st))
checar("revisar de novo sem reenvio é recusado", (await como(FORA, `select public.revisar_tarefa('${tid}', true)`)).codigo === "GE013")
checar("responsável reenvia depois dos ajustes", (await como(MEMBRO, `select public.enviar_tarefa_para_revisao('${tid}', 'https://github.com/GEAR-UFSCar/x/pull/2')`)).ok)
checar("revisor aprova", (await como(FORA, `select public.revisar_tarefa('${tid}', true)`)).ok)
st = (await tenta(`select estado, feita, concluida_em is not null as quando, rodadas_ajustes from public.sprint_tarefas where id = '${tid}'`)).rows[0]
checar("aprovada fica Concluída, feita e datada", st?.estado === "Concluída" && st?.feita === true && st?.quando === true && st?.rodadas_ajustes === 1, JSON.stringify(st))

const propria = (await como(FORA, `insert into public.sprint_tarefas (titulo, pronto_quando, responsavel_id) values ('minha', 'ok', '${FORA}') returning id`)).rows[0]?.id
await como(FORA, `select public.enviar_tarefa_para_revisao('${propria}', 'https://example.org/video')`)
const autoRevisao = await como(FORA, `select public.revisar_tarefa('${propria}', true)`)
checar("ninguém revisa o próprio trabalho", !autoRevisao.ok && autoRevisao.codigo === "GE012", autoRevisao.ok ? "SE APROVOU" : autoRevisao.erro)
checar("outro revisor revisa", (await como(PESQ, `select public.revisar_tarefa('${propria}', true)`)).ok)
checar("anônimo não chama as funções de fluxo", !(await anon(`select public.revisar_tarefa('${propria}', true)`)).ok)
checar(
  "tarefa não tem pontos (pontos só na Academia)",
  (await tenta(`select count(*)::int as n from information_schema.columns where table_name = 'sprint_tarefas' and column_name ilike '%ponto%'`)).rows[0]?.n === 0,
)

secao("042. PROJETO, AGENDA E PÁGINA 00")

const contrato = await como(MEMBRO, `update public.sprints set documento_interfaces = '/cmd_vel geometry_msgs/Twist' where id = '${sp}' returning 1`)
checar("membro da trilha edita o documento de interfaces", passa(contrato), contrato.erro)
checar("membro de outra trilha não edita", bloqueado(await como(FORA, `update public.sprints set documento_interfaces = 'x' where id = '${sp}' returning 1`)), "EDITOU")
const ev = await tenta(`insert into public.eventos (titulo, tipo, data_inicio) values ('CBR 2027','Prazo', now()) returning escopo`)
checar("evento nasce Interno", ev.rows[0]?.escopo === "Interno", ev.erro)
checar("escopo aceita Externo e recusa outro valor",
  (await tenta(`insert into public.eventos (titulo, tipo, data_inicio, escopo) values ('Edital','Prazo', now(), 'Externo') returning 1`)).ok &&
  !(await tenta(`insert into public.eventos (titulo, tipo, data_inicio, escopo) values ('x','Prazo', now(), 'Outro')`)).ok)

const p00 = await como(MEMBRO, `select conteudo from public.artigos where slug = 'como-funciona'`)
checar("página 00 vem preenchida e o membro lê", passa(p00) && p00.rows[0].conteudo.includes("Precisa de aprovação"), p00.erro)
checar("visitante não lê a página 00", bloqueado(await anon(`select 1 from public.artigos`)), "LEU")
checar("membro sem cargo não edita a página 00", bloqueado(await como(MEMBRO, `update public.artigos set conteudo = 'x' where slug = 'como-funciona' returning 1`)), "EDITOU")
checar("quem tem cargo edita a página 00", passa(await como(CARGO, `update public.artigos set conteudo = conteudo || ' ' where slug = 'como-funciona' returning 1`)))
checar("membro não cria artigo fixo", bloqueado(await como(MEMBRO, `insert into public.artigos (slug, titulo) values ('regras', 'falsas') returning 1`)), "CRIOU")
const art = await como(MEMBRO, `insert into public.artigos (titulo, area, conteudo, autor_id) values ('Gravar ESP32', 'Sistemas Embarcados', '# passo 1', '${FORA}') returning autor_id`)
checar("membro escreve na base de conhecimento, assinado por ele", passa(art) && art.rows[0].autor_id === MEMBRO, art.erro)

// --- 043: organização, fase 2 ----------------------------------------------------
secao("043. LEGADO — concluído antigo vira Aprovada, kits entram uma vez só")

{
  const antigo = new PGlite()
  await antigo.exec(PREAMBULO)
  for (const arquivo of arquivos.filter((f) => f.slice(0, 3) < "043")) {
    await antigo.exec(readFileSync(path.join(DIR, arquivo), "utf8"))
  }
  const ANT = "43434343-4343-4343-8343-434343434343"
  await antigo.exec(`
    insert into auth.users (id, email) values ('${ANT}', 'antigo43@estudante.ufscar.br');
    insert into public.progresso (usuario_id, modulo_id, concluido_em)
      select '${ANT}', id, case when ordem = 1 then now() end from public.modulos where nivel = 'Fundamental' and ordem <= 2;
  `)
  const m43 = readFileSync(path.join(DIR, arquivos.find((f) => f.startsWith("043"))), "utf8")
  let erro = ""
  try { await antigo.exec(m43); await antigo.exec(m43) } catch (e) { erro = String(e.message).split("\n")[0] }
  checar("a 043 aplica (duas vezes) sobre progresso antigo", erro === "", erro)
  const p = (await antigo.query(`select m.ordem, p.estado, p.legado from public.progresso p join public.modulos m on m.id = p.modulo_id order by m.ordem`)).rows
  checar("concluído vira Aprovada (legado); só iniciado fica sem estado", p[0]?.estado === "Aprovada" && p[0]?.legado === true && p[1]?.estado === null, JSON.stringify(p))
  const kits = (await antigo.query(`select count(*)::int as n from public.patrimonio where fabricante in ('LAFVIN', 'OSOYOO')`)).rows[0].n
  checar("quatro kits iniciais (2 LAFVIN + 2 OSOYOO), sem duplicar ao reexecutar", kits === 4, `${kits}`)
  await antigo.close()
}

secao("043. COMPETÊNCIAS — código e critério de aceite obrigatórios")

const semCriterio = await como(CARGO, `insert into public.modulos (nivel, titulo, codigo) values ('Fundamental', 'Gravar firmware', 'TST-01') returning 1`)
checar("competência sem critério de aceite é recusada", !semCriterio.ok && semCriterio.codigo === "GE016", semCriterio.ok ? "CRIOU" : semCriterio.erro)
const comp = await como(CARGO, `insert into public.modulos (nivel, titulo, codigo, area, pontos, criterio_aceite) values ('Fundamental', 'Gravar firmware no ESP32', ' tst-01 ', 'Sistemas Embarcados', 10, 'LED piscando a 1 Hz, vídeo no link') returning id, codigo, ordem`)
checar("cargo cria competência; código normalizado e ordem automática", passa(comp) && comp.rows[0].codigo === "TST-01" && comp.rows[0].ordem > 3, comp.erro ?? JSON.stringify(comp.rows))
const C1 = comp.rows[0]?.id
checar("código é único", !(await como(CARGO, `insert into public.modulos (nivel, titulo, codigo, criterio_aceite) values ('Principal', 'x', 'TST-01', 'y') returning 1`)).ok)
checar("membro sem cargo não cria competência", bloqueado(await como(MEMBRO, `insert into public.modulos (nivel, titulo, codigo, criterio_aceite) values ('Fundamental', 'x', 'XX-01', 'y') returning 1`)), "CRIOU")
checar("critério não volta a ficar vazio", (await como(CARGO, `update public.modulos set criterio_aceite = ' ' where id = '${C1}' returning 1`)).codigo === "GE016")

secao("043. COMPROVAÇÕES — evidência, revisão por outra pessoa, pontos só quando aprovada")

checar("comprovação sem evidência é recusada", (await como(MEMBRO, `select public.enviar_comprovacao('${C1}', '')`)).codigo === "GE011")
checar("membro envia comprovação com evidência", (await como(MEMBRO, `select public.enviar_comprovacao('${C1}', 'https://youtu.be/led')`)).ok)
const cid = (await tenta(`select id, estado from public.progresso where usuario_id = '${MEMBRO}' and modulo_id = '${C1}'`)).rows[0]
checar("nasce Enviada", cid?.estado === "Enviada", JSON.stringify(cid))
checar("membro não se aprova direto", bloqueado(await como(MEMBRO, `update public.progresso set estado = 'Aprovada', concluido_em = now() where id = '${cid.id}' returning 1`)), "APROVOU")
checar("outro membro lê a comprovação (base da Avaliação Técnica)", passa(await como(FORA, `select 1 from public.progresso where id = '${cid.id}'`)))
checar("visitante não lê comprovações", bloqueado(await anon(`select 1 from public.progresso`)), "LEU")

checar("quem não é revisor não pega", (await como(MEMBRO, `select public.pegar_comprovacao('${cid.id}')`)).codigo === "GE014")
checar("revisora pega (vira Em revisão)", (await como(FORA, `select public.pegar_comprovacao('${cid.id}')`)).ok &&
  (await tenta(`select estado from public.progresso where id = '${cid.id}'`)).rows[0]?.estado === "Em revisão")
checar("outro revisor não pega antes de 48 h", (await como(PESQ, `select public.pegar_comprovacao('${cid.id}')`)).codigo === "GE017")
checar("nem revisa no lugar de quem pegou", (await como(PESQ, `select public.revisar_comprovacao('${cid.id}', true)`)).codigo === "GE017")
await db.exec(`update public.progresso set enviada_em = now() - interval '49 hours' where id = '${cid.id}'`)
checar("passadas 48 h na fila, outro revisor pega", (await como(PESQ, `select public.pegar_comprovacao('${cid.id}')`)).ok)
checar("pedir ajustes sem comentário é recusado", (await como(PESQ, `select public.revisar_comprovacao('${cid.id}', false, '')`)).codigo === "GE015")
checar("revisor pede ajustes", (await como(PESQ, `select public.revisar_comprovacao('${cid.id}', false, 'o vídeo não mostra o LED')`)).ok)
let cst = (await tenta(`select estado, rodadas_ajustes, concluido_em from public.progresso where id = '${cid.id}'`)).rows[0]
checar("Ajustes, 1 rodada, sem pontos", cst?.estado === "Ajustes" && cst?.rodadas_ajustes === 1 && cst?.concluido_em === null, JSON.stringify(cst))
checar("membro reenvia", (await como(MEMBRO, `select public.enviar_comprovacao('${C1}', 'https://youtu.be/led2')`)).ok)
checar("revisor aprova direto da fila (sem pegar antes)", (await como(FORA, `select public.revisar_comprovacao('${cid.id}', true)`)).ok)
cst = (await tenta(`select estado, concluido_em is not null as conta from public.progresso where id = '${cid.id}'`)).rows[0]
checar("Aprovada conta (concluido_em preenchido)", cst?.estado === "Aprovada" && cst?.conta === true, JSON.stringify(cst))
checar("aprovada não é reenviada", (await como(MEMBRO, `select public.enviar_comprovacao('${C1}', 'https://x.org')`)).codigo === "GE013")
checar("aprovada não é apagada pelo dono", bloqueado(await como(MEMBRO, `delete from public.progresso where id = '${cid.id}' returning 1`)), "APAGOU")

await como(FORA, `select public.enviar_comprovacao('${C1}', 'https://github.com/fora')`)
const deFora = (await tenta(`select id from public.progresso where usuario_id = '${FORA}' and modulo_id = '${C1}'`)).rows[0]?.id
checar("ninguém revisa a própria comprovação", (await como(FORA, `select public.revisar_comprovacao('${deFora}', true)`)).codigo === "GE012")
checar("nem pega a própria", (await como(FORA, `select public.pegar_comprovacao('${deFora}')`)).codigo === "GE012")

secao("043. FILA DE REVISÃO — tarefas e comprovações, mais antigas primeiro")

const tFila = (await como(MEMBRO, `insert into public.sprint_tarefas (titulo, pronto_quando, responsavel_id) values ('fila', 'ok', '${MEMBRO}') returning id`)).rows[0]?.id
await como(MEMBRO, `select public.enviar_tarefa_para_revisao('${tFila}', 'https://github.com/x')`)
await db.exec(`update public.sprint_tarefas set enviada_revisao_em = now() - interval '3 days' where id = '${tFila}'`)
const fila = await como(MEMBRO, `select tipo, id from public.fila_revisao order by enviada_em`)
checar("a fila junta tarefa e comprovação, a mais antiga primeiro", passa(fila) && fila.rows[0]?.id === tFila && fila.rows.some((r) => r.tipo === "comprovacao"), fila.erro ?? JSON.stringify(fila.rows))
checar("visitante não lê a fila", !(await anon(`select 1 from public.fila_revisao`)).ok)
checar("revisora pega a tarefa", (await como(FORA, `select public.pegar_tarefa_para_revisar('${tFila}')`)).ok)
checar("com mais de 48 h na fila, outro revisor pode pegar a tarefa", (await como(PESQ, `select public.pegar_tarefa_para_revisar('${tFila}')`)).ok)
await db.exec(`update public.sprint_tarefas set enviada_revisao_em = now() where id = '${tFila}'`)
checar("com menos de 48 h, quem não pegou não revisa a tarefa", (await como(FORA, `select public.revisar_tarefa('${tFila}', true)`)).codigo === "GE017")
checar("quem pegou revisa", (await como(PESQ, `select public.revisar_tarefa('${tFila}', true)`)).ok)

secao("043. INVENTÁRIO — retirar sem pedir, devolução prevista visível")

const kit = (await tenta(`select id from public.patrimonio where fabricante = 'OSOYOO' order by codigo limit 1`)).rows[0]?.id
const prazo = (await tenta(`select (current_date + 7)::text as d`)).rows[0].d
checar("membro retira o kit sem aprovação, com prazo", (await como(MEMBRO, `select public.retirar_item('${kit}', '${prazo}')`)).ok)
let item = (await como(FORA, `select emprestado_para, devolucao_prevista::text as d, responsavel_atual from public.patrimonio where id = '${kit}'`)).rows[0]
checar("todo membro vê com quem está e até quando", item?.emprestado_para === MEMBRO && item?.d === prazo, JSON.stringify(item))
checar("outro membro não retira o mesmo kit", (await como(FORA, `select public.retirar_item('${kit}', null)`)).codigo === "GE004")
checar("quem retirou devolve", (await como(MEMBRO, `select public.devolver_item('${kit}')`)).ok)
item = (await tenta(`select status, devolucao_prevista from public.patrimonio where id = '${kit}'`)).rows[0]
checar("devolvido volta Disponível, sem prazo", item?.status === "Disponível" && item?.devolucao_prevista === null, JSON.stringify(item))
checar("histórico guarda a retirada e a devolução", (await como(FORA, `select count(*)::int as n from public.emprestimos where item_id = '${kit}' and devolvido_em is not null`)).rows[0]?.n === 1)

// --- 044: organização, fase 3 ----------------------------------------------------
secao("044. CICLOS — diretoria cria, ciclo atual entra na tarefa assumida")

const cicloT = await como(CARGO, `insert into public.ciclos (nome, inicio, fim, meta_pontos) values ('Ciclo teste', current_date - 3, current_date + 10, 30) returning id`)
checar("quem tem cargo cria ciclo", passa(cicloT), cicloT.erro)
checar("membro sem cargo não cria ciclo", bloqueado(await como(MEMBRO, `insert into public.ciclos (nome, inicio, fim) values ('x', current_date, current_date + 13) returning 1`)), "CRIOU")
checar("ciclo_atual() é o que cobre hoje", (await como(MEMBRO, `select public.ciclo_atual() as c`)).rows[0]?.c === cicloT.rows[0]?.id)

secao("044. ASSUMIR — um clique, sem aprovação, um único dono, principal e reserva")

const forjada = (await como(MEMBRO, `insert into public.sprint_tarefas (titulo, pronto_quando, responsavel_id, tipo, bloqueada, motivo_bloqueio) values ('forjada', 'ok', '${MEMBRO}', 'principal', true, 'x') returning tipo, bloqueada`)).rows[0]
checar("tarefa nova não nasce principal nem bloqueada", forjada?.tipo === null && forjada?.bloqueada === false, JSON.stringify(forjada))
await db.exec(`delete from public.sprint_tarefas where titulo = 'forjada'`)
const pautaId = (await como(MEMBRO, `insert into public.sprint_tarefas (titulo, pronto_quando, roteiro, nivel, area) values ('Pauta aberta', 'PR aceito', '1. clone o repo', 'Fundamental', 'ROS 2') returning id`)).rows[0]?.id
checar("assumir sem dizer principal/reserva é recusado", !(await como(FORA, `select public.assumir_tarefa('${pautaId}', null)`)).ok)
checar("membro assume a pauta como principal", (await como(FORA, `select public.assumir_tarefa('${pautaId}', 'principal')`)).ok)
let ass = (await tenta(`select responsavel_id, tipo, estado, ciclo_id from public.sprint_tarefas where id = '${pautaId}'`)).rows[0]
checar("vira responsável, Em andamento, no ciclo atual", ass?.responsavel_id === FORA && ass?.tipo === "principal" && ass?.estado === "Em andamento" && ass?.ciclo_id === cicloT.rows[0]?.id, JSON.stringify(ass))
const tomada = await como(MEMBRO, `select public.assumir_tarefa('${pautaId}', 'principal')`)
checar("tarefa com dono não é assumida, e o erro diz de quem é", !tomada.ok && tomada.codigo === "GE018" && /Fora/.test(tomada.erro ?? ""), tomada.erro)
const p2 = (await como(MEMBRO, `insert into public.sprint_tarefas (titulo, pronto_quando) values ('Segunda pauta', 'ok') returning id`)).rows[0]?.id
checar("segunda principal da mesma pessoa é recusada", (await como(FORA, `select public.assumir_tarefa('${p2}', 'principal')`)).codigo === "GE019")
checar("mas entra como reserva", (await como(FORA, `select public.assumir_tarefa('${p2}', 'reserva')`)).ok)
const p3 = (await como(MEMBRO, `insert into public.sprint_tarefas (titulo, pronto_quando) values ('Terceira pauta', 'ok') returning id`)).rows[0]?.id
checar("terceira (já tem principal e reserva) é recusada", (await como(FORA, `select public.assumir_tarefa('${p3}', 'reserva')`)).codigo === "GE019")
checar("passar a reserva para principal troca as duas de lugar", (await como(FORA, `select public.definir_tipo_tarefa('${p2}', 'principal')`)).ok &&
  (await tenta(`select string_agg(tipo, ',' order by titulo) as t from public.sprint_tarefas where id in ('${pautaId}', '${p2}')`)).rows[0]?.t === "reserva,principal")
checar("tipo não muda por edição direta", (await como(MEMBRO, `update public.sprint_tarefas set tipo = 'principal' where id = '${p3}' returning 1`)).codigo === "GE013")

secao("044. BLOQUEIO — motivo obrigatório, alerta depois de 2 dias")

checar("bloqueio sem motivo é recusado", (await como(FORA, `select public.marcar_bloqueio('${p2}', ' ')`)).codigo === "GE020")
checar("só o responsável marca bloqueio", (await como(MEMBRO, `select public.marcar_bloqueio('${p2}', 'x')`)).codigo === "42501")
checar("responsável marca bloqueio com motivo", (await como(FORA, `select public.marcar_bloqueio('${p2}', 'esperando a peça chegar')`)).ok)
await db.exec(`update public.sprint_tarefas set bloqueada_em = now() - interval '3 days' where id = '${p2}'`)
const alBloq = await como(FORA, `select titulo from public.alertas where tipo = 'tarefa_bloqueada' and pessoa_id = '${FORA}'`)
checar("bloqueada há mais de 2 dias vira alerta sugerindo a reserva", passa(alBloq) && /reserva/.test(alBloq.rows[0].titulo), alBloq.erro ?? JSON.stringify(alBloq.rows))
checar("responsável tira o bloqueio", (await como(FORA, `select public.tirar_bloqueio('${p2}')`)).ok)

secao("044. ALERTAS — calculados para quem está envolvido")

await como(MEMBRO, `update public.sprint_tarefas set prazo = current_date - 1 where id = '${p3}'`)
checar("tarefa atrasada (sem dono) aparece na visão geral", passa(await como(P, `select 1 from public.alertas where tipo = 'tarefa_atrasada' and detalhe = 'Terceira pauta'`)))
checar("membro ativo sem principal tem alerta", passa(await como(MEMBRO, `select 1 from public.alertas where tipo = 'sem_principal' and pessoa_id = '${MEMBRO}'`)))
checar("quem tem principal e reserva não tem esses alertas", bloqueado(await como(FORA, `select 1 from public.alertas where tipo in ('sem_principal', 'sem_reserva') and pessoa_id = '${FORA}'`)), "TEM")
await db.exec(`update public.perfis set ativo = false where id = '${NOVO}'`)
checar("inativo não entra no alerta de sem tarefa", bloqueado(await como(P, `select 1 from public.alertas where pessoa_id = '${NOVO}'`)), "ENTROU")
const kit2 = (await tenta(`select id from public.patrimonio where fabricante = 'LAFVIN' order by codigo limit 1`)).rows[0]?.id
await como(MEMBRO, `select public.retirar_item('${kit2}', current_date)`)
await db.exec(`update public.patrimonio set devolucao_prevista = current_date - 2 where id = '${kit2}'`)
checar("material com devolução atrasada vira alerta de quem está com ele", passa(await como(MEMBRO, `select 1 from public.alertas where tipo = 'material_atrasado' and pessoa_id = '${MEMBRO}'`)))
await como(MEMBRO, `select public.devolver_item('${kit2}')`)
checar("visitante não lê alertas", !(await anon(`select 1 from public.alertas`)).ok)

secao("046. AVISOS DE PARTIDA — diretoria sabe quando falta revisor ou ciclo")

checar("com revisor no grupo, não há alerta sem_revisor", bloqueado(await como(P, `select 1 from public.alertas where tipo = 'sem_revisor'`)), "ALERTOU")
{
  const niveis = (await db.query(`select id, nivel_formacao from public.perfis where nivel_formacao <> 'Fundamental'`)).rows
  await db.exec(`update public.perfis set nivel_formacao = 'Fundamental'`)
  const sr = await como(P, `select grupo, href from public.alertas where tipo = 'sem_revisor'`)
  checar("sem nenhum revisor, a diretoria recebe sem_revisor apontando para Cargos",
    passa(sr) && sr.rows[0]?.grupo === "diretoria" && sr.rows[0]?.href === "/membros/administracao/cargos", sr.erro ?? JSON.stringify(sr.rows))
  for (const n of niveis) await db.exec(`update public.perfis set nivel_formacao = '${n.nivel_formacao}' where id = '${n.id}'`)
}
const temCiclo = (await db.query(`select 1 from public.ciclos where current_date between inicio and fim`)).rows.length > 0
const sc = await como(P, `select grupo from public.alertas where tipo = 'sem_ciclo'`)
checar("sem_ciclo aparece só quando não há ciclo cobrindo hoje", temCiclo ? bloqueado(sc) : sc.rows[0]?.grupo === "diretoria", sc.erro ?? JSON.stringify(sc.rows))

const anonMod = await anon(`insert into public.modulos (titulo) values ('x') returning 1`)
checar("visitante que escreve em modulos recebe 42501 (não erro de validação)", !anonMod.ok && anonMod.codigo === "42501", anonMod.codigo ?? "GRAVOU")
const anonTar = await anon(`insert into public.sprint_tarefas (titulo) values ('x') returning 1`)
checar("visitante que escreve em sprint_tarefas recebe 42501", !anonTar.ok && anonTar.codigo === "42501", anonTar.codigo ?? "GRAVOU")

secao("047. LIÇÕES — conteúdo dentro da competência, progresso de cada um")

const modL = (await db.query(`select id from public.modulos where codigo is not null order by codigo limit 1`)).rows[0].id
const novaLicao = (uid, extra = "") =>
  como(uid, `insert into public.licoes (modulo_id, titulo, tipo, corpo${extra ? ", " + extra.split("=")[0] : ""}) values ('${modL}', 'Lição', ${extra.includes("tipo") ? "'quiz'" : "'texto'"}, 'oi'${extra ? ", " + extra.split("=").slice(1).join("=") : ""}) returning id`)
checar("membro sem cargo não cria lição", bloqueado(await novaLicao(MEMBRO)))
const li = await novaLicao(P)
checar("cargo cria lição de texto", passa(li), li.erro)
const L = li.rows[0]?.id
checar("membro aprovado lê a lição", passa(await como(MEMBRO, `select 1 from public.licoes where id = '${L}'`)))
checar("não aprovado não lê a lição", bloqueado(await como(NOVO, `select 1 from public.licoes where id = '${L}'`)))
checar("visitante não lê a lição", bloqueado(await anon(`select 1 from public.licoes`)))
const vidSem = await como(P, `insert into public.licoes (modulo_id, titulo, tipo) values ('${modL}', 'V', 'video') returning 1`)
checar("vídeo sem link é recusado", !vidSem.ok, "GRAVOU")
const quizVazio = await como(P, `insert into public.licoes (modulo_id, titulo, tipo) values ('${modL}', 'Q', 'quiz') returning 1`)
checar("quiz sem questão é recusado", !quizVazio.ok, "GRAVOU")
const vidHttp = await como(P, `insert into public.licoes (modulo_id, titulo, tipo, video_url) values ('${modL}', 'V', 'video', 'javascript:alert(1)') returning 1`)
checar("link de vídeo que não é https é recusado", !vidHttp.ok, "GRAVOU")

const marca = await como(MEMBRO, `insert into public.licoes_feitas (licao_id) values ('${L}') returning usuario_id`)
checar("membro marca lição feita (vira dele)", passa(marca) && marca.rows[0].usuario_id === MEMBRO, marca.erro)
checar("não marca em nome de outra pessoa", bloqueado(await como(MEMBRO, `insert into public.licoes_feitas (usuario_id, licao_id) values ('${CARGO}', '${L}') returning 1`)))
checar("não aprovado não marca", bloqueado(await como(NOVO, `insert into public.licoes_feitas (licao_id) values ('${L}') returning 1`)))
checar("ninguém reescreve a data de conclusão", !(await como(MEMBRO, `update public.licoes_feitas set feita_em = now() - interval '9 days' returning 1`)).ok)
checar("outro membro não vê as lições feitas dele", bloqueado(await como(FORA, `select 1 from public.licoes_feitas where usuario_id = '${MEMBRO}'`)))
checar("cargo vê as lições feitas de todos", passa(await como(P, `select 1 from public.licoes_feitas where usuario_id = '${MEMBRO}'`)))
checar("visitante não marca lição", !(await anon(`insert into public.licoes_feitas (usuario_id, licao_id) values ('${MEMBRO}', '${L}')`)).ok)
checar("membro desmarca a própria", passa(await como(MEMBRO, `delete from public.licoes_feitas where licao_id = '${L}' returning 1`)))

const req = await como(P, `update public.modulos set requisito_id = id where id = '${modL}' returning 1`)
checar("competência não é requisito de si mesma", !req.ok, "GRAVOU")

secao("044. GASTOS — abaixo do limite registra direto, acima espera aprovação")

const g1 = await como(MEMBRO, `insert into public.pedidos_compra (item, valor_estimado, status, comprovante_url) values ('Jumpers', 30, 'Aprovado', 'https://loja.example/nf') returning status`)
checar("até R$ 50 nasce Registrado (mesmo pedindo outro estado)", passa(g1) && g1.rows[0].status === "Registrado", g1.erro ?? JSON.stringify(g1.rows))
const g2 = await como(MEMBRO, `insert into public.pedidos_compra (item, valor_estimado, comprovante_url) values ('Lidar', 120, 'https://nf.example/1') returning id, status`)
checar("acima do limite nasce Aguardando aprovação", passa(g2) && g2.rows[0].status === "Aguardando aprovação", g2.erro)
checar("gasto sem comprovante é recusado", (await como(MEMBRO, `insert into public.pedidos_compra (item, valor_estimado) values ('Fita', 10) returning 1`)).codigo === "GE022")
checar("gasto sem valor é recusado", (await como(MEMBRO, `insert into public.pedidos_compra (item, comprovante_url) values ('x', 'https://nf.example/3') returning 1`)).codigo === "GE021")
checar("gasto aguardando aparece para o financeiro e para quem gastou",
  passa(await como(CARGO, `select 1 from public.alertas where tipo = 'gasto_aguardando' and grupo = 'financeiro' and pessoa_id = '${MEMBRO}'`)))
checar("membro sem cargo não aprova", bloqueado(await como(MEMBRO, `update public.pedidos_compra set status = 'Aprovado' where id = '${g2.rows[0]?.id}' returning 1`)), "APROVOU")
const aprov = await como(CARGO, `update public.pedidos_compra set status = 'Aprovado' where id = '${g2.rows[0]?.id}' returning decidido_por`)
checar("financeiro aprova, com decisão carimbada", passa(aprov) && aprov.rows[0].decidido_por === CARGO, aprov.erro)
checar("comprovante em arquivo que não existe é recusado", (await como(CARGO, `insert into public.pedidos_compra (item, valor_estimado, comprovante_arquivo) values ('x', 10, '${CARGO}/fantasma.pdf') returning 1`)).codigo === "GE022")
await db.exec(`insert into storage.objects (bucket_id, name) values ('comprovantes', '${CARGO}/nf.pdf'), ('comprovantes', '${MEMBRO}/alheio.pdf')`)
checar("comprovante em arquivo de outra pessoa é recusado", (await como(CARGO, `insert into public.pedidos_compra (item, valor_estimado, comprovante_arquivo) values ('x', 10, '${MEMBRO}/alheio.pdf') returning 1`)).codigo === "GE022")
const proprio = (await como(CARGO, `insert into public.pedidos_compra (item, valor_estimado, comprovante_arquivo) values ('Osciloscópio', 900, '${CARGO}/nf.pdf') returning id`)).rows[0]?.id
checar("ninguém aprova o próprio gasto", (await como(CARGO, `update public.pedidos_compra set status = 'Aprovado' where id = '${proprio}' returning 1`)).codigo === "GE012")
const gReg = (await tenta(`select id from public.pedidos_compra where item = 'Jumpers'`)).rows[0]?.id
checar("gasto Registrado não passa por aprovação", (await como(P, `update public.pedidos_compra set status = 'Aprovado' where id = '${gReg}' returning 1`)).codigo === "GE013")
checar("financeiro não infla o próprio gasto registrado depois", (await como(CARGO, `update public.pedidos_compra set valor_estimado = 5000 where id = '${proprio}' returning 1`)).codigo === "GE013")
checar("nem o de outra pessoa", (await como(P, `update public.pedidos_compra set valor_estimado = 5000 where id = '${gReg}' returning 1`)).codigo === "GE013")
checar("todo membro lê os gastos (prestação de contas)", passa(await como(FORA, `select 1 from public.pedidos_compra where id = '${gReg}'`)))
checar("visitante não lê gastos", bloqueado(await anon(`select 1 from public.pedidos_compra`)), "LEU")
checar("membro não muda o limite", bloqueado(await como(MEMBRO, `update public.parametros set limite_gasto = 1000 returning 1`)), "MUDOU")
checar("Presidência muda o limite", passa(await como(P, `update public.parametros set limite_gasto = 100 returning 1`)))
checar("com limite R$ 100, R$ 80 registra direto", (await como(MEMBRO, `insert into public.pedidos_compra (item, valor_estimado, comprovante_url) values ('Motor', 80, 'https://nf.example/2') returning status`)).rows[0]?.status === "Registrado")
checar("membro envia comprovante na própria pasta", passa(await como(MEMBRO, `insert into storage.objects (bucket_id, name) values ('comprovantes', '${MEMBRO}/nf.pdf') returning 1`)))
checar("mas não na pasta de outra pessoa", !(await como(MEMBRO, `insert into storage.objects (bucket_id, name) values ('comprovantes', '${FORA}/nf.pdf') returning 1`)).ok)

secao("044. BASE DE CONHECIMENTO — artigos-modelo")
checar("os cinco artigos-modelo existem", (await como(MEMBRO, `select count(*)::int as n from public.artigos where titulo in ('Como gravar firmware no ESP32', 'Como instalar o ROS 2', 'Como usar a impressora 3D', 'Como pedir uma peça', 'Modelo de README de projeto')`)).rows[0]?.n === 5)
let erro44 = ""
try { await db.exec(readFileSync(path.join(DIR, arquivos.find((f) => f.startsWith("044"))), "utf8")) } catch (e) { erro44 = String(e.message).split("\n")[0] }
checar("a 044 pode ser reexecutada (sem duplicar artigos)", erro44 === "" && (await tenta(`select count(*)::int as n from public.artigos where titulo = 'Como instalar o ROS 2'`)).rows[0]?.n === 1, erro44)

// --- 048: horas declaradas pelo membro ---------------------------------------------
secao("048. HORAS DECLARADAS — o membro registra, outra pessoa com cargo aprova")

const declarar = (uid, extra = "") =>
  como(uid, `insert into public.horas_declaradas (data, horas, categoria, atividade${extra ? ", tarefa_id" : ""})
             values (current_date - 1, 2.5, 'Desenvolvimento', 'Montei o chassi do seguidor'${extra ? `, '${extra}'` : ""}) returning id, status, frente, usuario_id`)

const h1 = await declarar(MEMBRO, pautaId)
checar("membro aprovado registra as próprias horas, ligadas a uma tarefa", passa(h1), h1.erro)
checar("nasce Pendente, com a trilha do perfil", h1.rows[0]?.status === "Pendente" && h1.rows[0]?.frente === "Pesquisa", JSON.stringify(h1.rows[0]))
const hId = h1.rows[0]?.id

const autoaprovada = await como(MEMBRO, `insert into public.horas_declaradas (data, horas, categoria, atividade, status, revisado_por)
  values (current_date, 1, 'Gestão', 'tentando já aprovado', 'Aprovada', '${MEMBRO}') returning status, revisado_por`)
checar("ninguém registra já aprovado: status e revisor são zerados", autoaprovada.rows[0]?.status === "Pendente" && autoaprovada.rows[0]?.revisado_por === null, JSON.stringify(autoaprovada.rows[0]))
checar("ninguém registra hora em nome de outra pessoa", bloqueado(await como(MEMBRO, `insert into public.horas_declaradas (usuario_id, data, horas, categoria, atividade) values ('${FORA}', current_date, 1, 'Outro', 'pelo colega') returning 1`)))
checar("conta não aprovada não registra", bloqueado(await declarar(NOVO)))
checar("anônimo não registra", bloqueado(await anon(`insert into public.horas_declaradas (usuario_id, data, horas, categoria, atividade) values ('${MEMBRO}', current_date, 1, 'Outro', 'xxx') returning 1`)))
const futuro = await como(MEMBRO, `insert into public.horas_declaradas (data, horas, categoria, atividade) values (current_date + 2, 1, 'Outro', 'amanhã') returning 1`)
checar("data no futuro é recusada (GE023)", futuro.codigo === "GE023", futuro.erro)
checar("data com mais de 90 dias é recusada (GE023)", (await como(MEMBRO, `insert into public.horas_declaradas (data, horas, categoria, atividade) values (current_date - 91, 1, 'Outro', 'antigo') returning 1`)).codigo === "GE023")
checar("mais de 12 h num registro é recusado", !(await como(MEMBRO, `insert into public.horas_declaradas (data, horas, categoria, atividade) values (current_date, 13, 'Outro', 'maratona') returning 1`)).ok)
checar("categoria fora da lista é recusada", !(await como(MEMBRO, `insert into public.horas_declaradas (data, horas, categoria, atividade) values (current_date, 1, 'Festa', 'xxx') returning 1`)).ok)
const dia = (h) => como(FORA, `insert into public.horas_declaradas (data, horas, categoria, atividade) values (current_date - 5, ${h}, 'Desenvolvimento', 'Maratona de solda') returning id`)
const d1 = await dia(10)
const d2 = await dia(7)
checar("o dia somado não passa de 16 h (GE026)", passa(d1) && d2.codigo === "GE026", d2.erro)
checar("mas completa até 16 h", passa(await dia(6)))
checar("corrigir o próprio registro não conta ele mesmo duas vezes", passa(await como(FORA, `update public.horas_declaradas set horas = 9 where id = '${d1.rows[0]?.id}' returning 1`)))
await db.exec(`delete from public.horas_declaradas where atividade = 'Maratona de solda'`)

checar("outro membro sem cargo não vê as horas de alguém", bloqueado(await como(FORA, `select 1 from public.horas_declaradas where id = '${hId}'`)))
checar("quem tem cargo vê as horas de todos", passa(await como(PESQ, `select 1 from public.horas_declaradas where id = '${hId}'`)))
checar("dono corrige enquanto Pendente", passa(await como(MEMBRO, `update public.horas_declaradas set horas = 3 where id = '${hId}' returning 1`)))
const virou = await como(MEMBRO, `update public.horas_declaradas set status = 'Aprovada' where id = '${hId}' returning status`)
checar("dono não aprova editando o status", virou.rows[0]?.status === "Pendente", JSON.stringify(virou.rows))
checar("quem tem cargo não edita a hora alheia direto", bloqueado(await como(PESQ, `update public.horas_declaradas set horas = 10 where id = '${hId}' returning 1`)))

const minhaHora = (await como(PESQ, `insert into public.horas_declaradas (data, horas, categoria, atividade) values (current_date, 2, 'Gestão', 'Reunião com o orientador') returning id`)).rows[0]?.id
const autoRev = await como(PESQ, `select public.revisar_horas(array['${minhaHora}']::uuid[], true)`)
checar("ninguém aprova as próprias horas (GE012)", autoRev.codigo === "GE012", autoRev.erro)
checar("membro sem cargo não aprova", (await como(FORA, `select public.revisar_horas(array['${hId}']::uuid[], true)`)).codigo === "42501")
const semMotivo = await como(PESQ, `select public.revisar_horas(array['${hId}']::uuid[], false, '  ')`)
checar("recusar sem motivo é recusado (GE024)", semMotivo.codigo === "GE024", semMotivo.erro)
const outra = (await como(MEMBRO, `insert into public.horas_declaradas (data, horas, categoria, atividade) values (current_date, 1, 'Estudo e formação', 'Lição 1 da Academia') returning id`)).rows[0]?.id
const lote = await como(PESQ, `select public.revisar_horas(array['${hId}', '${outra}']::uuid[], true) as n`)
checar("cargo aprova em lote e a função diz quantas", lote.rows[0]?.n === 2, lote.erro ?? JSON.stringify(lote.rows))
const rev = (await tenta(`select status, revisado_por from public.horas_declaradas where id = '${hId}'`)).rows[0]
checar("aprovada guarda quem aprovou", rev?.status === "Aprovada" && rev?.revisado_por === PESQ, JSON.stringify(rev))
checar("aprovar de novo não muda nada (só Pendente entra)", (await como(PESQ, `select public.revisar_horas(array['${hId}']::uuid[], false, 'mudei de ideia') as n`)).rows[0]?.n === 0)
const congelada = await como(MEMBRO, `update public.horas_declaradas set horas = 12 where id = '${hId}' returning 1`)
checar("aprovada não muda mais, nem pelo dono", bloqueado(congelada), JSON.stringify(congelada))
checar("dono não apaga hora aprovada", bloqueado(await como(MEMBRO, `delete from public.horas_declaradas where id = '${hId}' returning 1`)))
checar("Presidência apaga lançamento errado mesmo aprovado", passa(await como(P, `delete from public.horas_declaradas where id = '${outra}' returning 1`)))

const recusavel = (await como(MEMBRO, `insert into public.horas_declaradas (data, horas, categoria, atividade) values (current_date, 4, 'Outro', 'Fiquei no lab') returning id`)).rows[0]?.id
checar("cargo recusa com motivo", (await como(P, `select public.revisar_horas(array['${recusavel}']::uuid[], false, 'Diga o que fez no lab') as n`)).rows[0]?.n === 1)
checar("o motivo chega ao dono", (await como(MEMBRO, `select motivo from public.horas_declaradas where id = '${recusavel}'`)).rows[0]?.motivo === "Diga o que fez no lab")
checar("dono apaga a pendente que ele mesmo registrou", passa(await como(MEMBRO, `delete from public.horas_declaradas where id = (select id from public.horas_declaradas where atividade = 'tentando já aprovado') returning 1`)))

secao("048. LANÇAMENTO DA GESTÃO — ganha categoria")
checar("lançamento sem categoria vira Extensão e divulgação", (await como(P, `insert into public.horas_lancadas (usuario_id, data, horas, descricao) values ('${MEMBRO}', current_date, 3, 'Oficina na escola') returning categoria`)).rows[0]?.categoria === "Extensão e divulgação")
checar("categoria fora da lista é recusada no lançamento", !(await como(P, `insert into public.horas_lancadas (usuario_id, data, horas, descricao, categoria) values ('${MEMBRO}', current_date, 3, 'x', 'Festa') returning 1`)).ok)

// --- 052: hoje é o dia de São Paulo --------------------------------------------------
secao("052. HOJE EM SÃO PAULO — nada depende do fuso UTC do banco")
// a reexecução da 044, acima, recriou ciclo_atual() e alertas com o "hoje" antigo
let erro52 = ""
try { await db.exec(readFileSync(path.join(DIR, arquivos.find((f) => f.startsWith("052"))), "utf8")) } catch (e) { erro52 = String(e.message).split("\n")[0] }
checar("a 052 pode ser reexecutada", erro52 === "", erro52)
const emUTC = await tenta(`
  select proname as nome from pg_proc where pronamespace = 'public'::regnamespace and prosrc ~* 'current_date'
     and not coalesce(array_to_string(proconfig, ','), '') ~* 'timezone=.?America/Sao_Paulo'
  union all select viewname from pg_views where schemaname = 'public' and definition ~* 'current_date'
  union all select adrelid::regclass::text from pg_attrdef where pg_get_expr(adbin, adrelid) ~* 'current_date'`)
checar("nenhuma função, view ou valor padrão usa current_date em UTC", emUTC.ok && emUTC.rows.length === 0, JSON.stringify(emUTC.rows))

// --- 049: views públicas só leem ----------------------------------------------------
secao("049. VIEWS PÚBLICAS — o visitante lê, não escreve")

// Uma view comum roda com a permissão de quem a criou (postgres, dono das
// tabelas), e o dono passa por cima da RLS. Se ela for atualizável, INSERT,
// UPDATE e DELETE nela chegam à tabela de baixo sem passar por política nenhuma.
await db.exec(`
  insert into public.eventos (titulo, tipo, data_inicio, publico) values ('Evento público de teste', 'Reunião', now(), true);
  insert into public.metricas_periodo (periodo, frente, status) values ('2099.1', null, 'Fechado') on conflict do nothing;
`)
for (const [papel, uid] of [["anon", null], ["authenticated", NOVO], ["authenticated", MEMBRO]]) {
  const quem = uid === null ? "anônimo" : uid === NOVO ? "conta não aprovada" : "membro aprovado"
  const ins = await comoPapel(papel, uid, `insert into public.agenda_publica (titulo, tipo, data_inicio) values ('INVADIDO', 'Reunião', now()) returning 1`)
  checar(`${quem} não cria evento pela agenda pública`, !ins.ok, "CRIOU")
  const upd = await comoPapel(papel, uid, `update public.agenda_publica set titulo = 'PICHADO' returning 1`)
  checar(`${quem} não altera evento pela agenda pública`, !upd.ok, "ALTEROU")
  const del = await comoPapel(papel, uid, `delete from public.agenda_publica returning 1`)
  checar(`${quem} não apaga evento pela agenda pública`, !del.ok, "APAGOU")
  checar(`${quem} não altera métricas pela vitrine`, !(await comoPapel(papel, uid, `update public.metricas_publicas set periodo = 'x' returning 1`)).ok, "ALTEROU")
  checar(`${quem} não apaga métricas pela vitrine`, !(await comoPapel(papel, uid, `delete from public.metricas_publicas returning 1`)).ok, "APAGOU")
  checar(`${quem} não altera documento pela vitrine`, !(await comoPapel(papel, uid, `update public.documentos_publicos set titulo = 'x' returning 1`)).ok, "ALTEROU")
  checar(`${quem} não apaga documento pela vitrine`, !(await comoPapel(papel, uid, `delete from public.documentos_publicos returning 1`)).ok, "APAGOU")
}
checar("o evento público continua intacto", (await tenta(`select count(*)::int as n from public.eventos where titulo = 'Evento público de teste'`)).rows[0]?.n === 1)
checar("e o visitante continua lendo a agenda", passa(await anon(`select titulo from public.agenda_publica where titulo = 'Evento público de teste'`)))
checar("e lendo as métricas", (await anon(`select 1 from public.metricas_publicas`)).ok)

// Nenhuma tabela ou view de public aceita escrita direta do visitante: o que o
// público faz (lista de espera) passa por função.
const escritaAnon = (await tenta(`
  select string_agg(c.relname, ', ' order by c.relname) as quais
    from pg_class c
   where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'v', 'm', 'p')
     and (has_table_privilege('anon', c.oid, 'INSERT') or has_table_privilege('anon', c.oid, 'UPDATE')
          or has_table_privilege('anon', c.oid, 'DELETE') or has_table_privilege('anon', c.oid, 'TRUNCATE'))
`)).rows[0]?.quais
checar("anon não tem INSERT/UPDATE/DELETE/TRUNCATE em nada de public", !escritaAnon, escritaAnon)
const viewsComEscrita = (await tenta(`
  select string_agg(c.relname, ', ') as quais from pg_class c
   where c.relnamespace = 'public'::regnamespace and c.relkind = 'v'
     and (has_table_privilege('authenticated', c.oid, 'INSERT') or has_table_privilege('authenticated', c.oid, 'UPDATE')
          or has_table_privilege('authenticated', c.oid, 'DELETE'))
`)).rows[0]?.quais
checar("nenhuma view aceita escrita de quem está logado", !viewsComEscrita, viewsComEscrita)
await db.exec(`create table public.tabela_nova_de_teste (id int); create view public.view_nova_de_teste as select 1 as x;`)
checar("tabela criada depois já nasce sem escrita anônima", !(await tenta(`select has_table_privilege('anon', 'public.tabela_nova_de_teste', 'INSERT') as p`)).rows[0]?.p)
// view nova de quem está logado: o Postgres não separa view de tabela no padrão;
// quem pega é a checagem "nenhuma view aceita escrita" acima, que roda na CI
checar("e a checagem de views pega a view nova", ((await tenta(`
  select string_agg(c.relname, ', ') as quais from pg_class c
   where c.relnamespace = 'public'::regnamespace and c.relkind = 'v' and has_table_privilege('authenticated', c.oid, 'UPDATE')`)).rows[0]?.quais ?? "").includes("view_nova_de_teste"))
await db.exec(`drop view public.view_nova_de_teste; drop table public.tabela_nova_de_teste;`)
const gatilhosExpostos = (await tenta(`
  select string_agg(p.proname, ', ') as quais from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.prorettype = 'trigger'::regtype
     and (has_function_privilege('anon', p.oid, 'EXECUTE') or has_function_privilege('authenticated', p.oid, 'EXECUTE'))
`)).rows[0]?.quais
checar("nenhuma função de gatilho executável pela API", !gatilhosExpostos, gatilhosExpostos)

// --- 050: duas etapas ---------------------------------------------------------------
secao("050. DUAS ETAPAS — quem ativou só entra com o código; quem não ativou segue igual")

/** Como `como`, mas com o nível da sessão no JWT, como o Supabase manda depois do código. */
async function comoNivel(uid, aal, sql) {
  await db.exec(`set role authenticated; select set_config('request.jwt.claim.sub','${uid}',false); select set_config('request.jwt.claims','{"aal":"${aal}"}',false);`)
  const r = await tenta(sql)
  await db.exec(`reset role; select set_config('request.jwt.claim.sub','',false); select set_config('request.jwt.claims','',false);`)
  return r
}
const predicados = `select public.e_membro() as membro, public.tem_cargo() as cargo, public.e_diretoria() as diretoria`

let semFator = (await comoNivel(P, "aal1", predicados)).rows[0]
checar("sem verificação ativada, a sessão comum vale como antes", semFator?.membro && semFator?.cargo && semFator?.diretoria, JSON.stringify(semFator))
await db.exec(`insert into auth.mfa_factors (user_id, status) values ('${P}', 'unverified')`)
semFator = (await comoNivel(P, "aal1", predicados)).rows[0]
checar("fator começado e não confirmado não muda nada", semFator?.membro && semFator?.diretoria, JSON.stringify(semFator))
await db.exec(`update auth.mfa_factors set status = 'verified' where user_id = '${P}'`)
const meia = (await comoNivel(P, "aal1", predicados)).rows[0]
checar("com verificação ativada, sessão sem o código não é membro, cargo nem diretoria", meia && !meia.membro && !meia.cargo && !meia.diretoria, JSON.stringify(meia))
checar("e não lê atas", bloqueado(await comoNivel(P, "aal1", `select 1 from public.atas`)))
checar("nem eventos", bloqueado(await comoNivel(P, "aal1", `select 1 from public.eventos`)))
checar("nem aprova cargo de ninguém", bloqueado(await comoNivel(P, "aal1", `update public.perfis set cargo = 'Marketing' where id = '${MEMBRO}' returning 1`)))
checar("mas lê o próprio perfil (a tela do código precisa)", passa(await comoNivel(P, "aal1", `select 1 from public.perfis where id = '${P}'`)))
const inteira = (await comoNivel(P, "aal2", predicados)).rows[0]
checar("depois do código (aal2), tudo volta", inteira?.membro && inteira?.cargo && inteira?.diretoria, JSON.stringify(inteira))
checar("e lê as atas", passa(await comoNivel(P, "aal2", `select 1 from public.atas`)))
checar("o fator de uma pessoa não afeta outra", (await comoNivel(MEMBRO, "aal1", `select public.e_membro() as m`)).rows[0]?.m === true)
checar("anônimo não chama segundo_fator_ok()", !(await anon(`select public.segundo_fator_ok()`)).ok)
await db.exec(`delete from auth.mfa_factors`)

// --- 051: currículo da Academia ---------------------------------------------------
secao("051. CURRÍCULO — carga inicial idempotente, sem apagar progresso nem correções")

{
  const n = (await db.query(`
    select count(*) filter (where nivel = 'Fundamental')::int as f, count(*) filter (where nivel = 'Principal')::int as p,
           count(*) filter (where nivel = 'Avançada')::int as a,
           (select count(*)::int from public.licoes l join public.modulos m on m.id = l.modulo_id where m.codigo ~ '^(PRG|ELE|EMB|MOV|ROS|CTL|VIS|MEC|CAD|IA|DRN|RL|MAN)-') as licoes
    from public.modulos where codigo ~ '^(PRG|ELE|EMB|MOV|ROS|CTL|VIS|MEC|CAD|IA|DRN|RL|MAN)-'`)).rows[0]
  checar("as três camadas da formação têm competências e lições", n.f > 0 && n.p > 0 && n.a > 0 && n.licoes > n.f + n.p + n.a, JSON.stringify(n))
  const semLicao = (await db.query(`select codigo from public.modulos m where codigo ~ '^(PRG|ROS|RL)-' and not exists (select 1 from public.licoes l where l.modulo_id = m.id)`)).rows
  checar("toda competência do currículo nasce com lições", semLicao.length === 0, JSON.stringify(semLicao))
  const req = (await db.query(`select r.codigo from public.modulos m join public.modulos r on r.id = m.requisito_id where m.codigo = 'ROS-01'`)).rows[0]
  checar("recomendado antes ligado pelo código (ROS-01 ← PRG-02)", req?.codigo === "PRG-02", JSON.stringify(req))
  const quiz = (await db.query(`select questoes from public.licoes l join public.modulos m on m.id = l.modulo_id where m.codigo = 'PRG-01' and l.tipo = 'quiz'`)).rows[0]
  checar("quiz entra como jsonb com pergunta, opções e a certa", Array.isArray(quiz?.questoes) && quiz.questoes[0]?.opcoes?.length >= 2 && Number.isInteger(quiz.questoes[0]?.correta), JSON.stringify(quiz).slice(0, 120))

  const prg = (await db.query(`select id from public.modulos where codigo = 'PRG-01'`)).rows[0].id
  const l1 = (await db.query(`select id from public.licoes where modulo_id = '${prg}' order by ordem limit 1`)).rows[0].id
  checar("membro marca uma lição do currículo", passa(await como(MEMBRO, `insert into public.licoes_feitas (licao_id) values ('${l1}') returning 1`)))
  await tenta(`update public.licoes set corpo = 'corrigido pelo site' where id = '${l1}'`)
  await tenta(`update public.modulos set pontos = 999, requisito_id = null where codigo = 'ROS-01'`)
  const antes = (await db.query(`select count(*)::int as n from public.licoes`)).rows[0].n
  let erro = ""
  try { await db.exec(readFileSync(path.join(DIR, arquivos.find((f) => f.startsWith("051"))), "utf8")) } catch (e) { erro = String(e.message).split("\n")[0] }
  checar("a 051 roda de novo sem erro", erro === "", erro)
  checar("reaplicar não duplica lições", (await db.query(`select count(*)::int as n from public.licoes`)).rows[0].n === antes)
  checar("reaplicar não apaga lição feita", (await db.query(`select 1 from public.licoes_feitas where licao_id = '${l1}' and usuario_id = '${MEMBRO}'`)).rows.length === 1)
  checar("reaplicar não desfaz correção feita pelo site", (await db.query(`select corpo from public.licoes where id = '${l1}'`)).rows[0].corpo === "corrigido pelo site")
  const ros = (await db.query(`select pontos, requisito_id from public.modulos where codigo = 'ROS-01'`)).rows[0]
  checar("reaplicar não muda pontos escolhidos pela diretoria", ros.pontos === 999, JSON.stringify(ros))
  checar("…mas preenche o recomendado antes que ficou vazio", ros.requisito_id !== null)

  checar("área Programação é aceita", passa(await como(CARGO, `insert into public.modulos (nivel, titulo, codigo, area, criterio_aceite) values ('Fundamental', 'Bash avançado', 'TST-02', 'Programação', 'script no repo') returning 1`)))
  checar("área inventada continua recusada", !(await como(CARGO, `insert into public.modulos (nivel, titulo, codigo, area, criterio_aceite) values ('Fundamental', 'x', 'TST-03', 'Culinária', 'y') returning 1`)).ok)
}

// --- placar ------------------------------------------------------------------
await db.close()

console.log(`\n${"─".repeat(60)}`)
console.log(`${passou} passou · ${falhou} falhou`)

if (falhou > 0) {
  console.log("\n\x1b[31mFALHOU.\x1b[0m Cada ✗ acima é uma regra do banco que não vale mais.")
  process.exit(1)
}

console.log("\n\x1b[32mAs regras do banco valem.\x1b[0m")
