/**
 * Gera supabase/051_academia_curriculo.sql a partir de supabase/seed/academia/*.md.
 *
 * Mesmo motivo do catálogo (026): o currículo é revisado como texto legível
 * (um arquivo por competência, lições em Markdown) e o SQL sai daqui, sem
 * ninguém escapar aspas à mão. Quando o conteúdo mudar:
 *
 *   npm run academia:sql              # regrava o .sql
 *   npm run academia:sql -- --verificar   # só confere se o .sql está em dia (CI)
 *
 * O SQL é a CARGA INICIAL: só insere o que falta. Depois de rodado, o site é a
 * fonte da verdade (quem tem cargo corrige lição pela tela). Reaplicar não
 * desfaz essas correções nem apaga lição feita por ninguém.
 */
import { readdirSync, readFileSync, writeFileSync } from "node:fs"

import { conferirCurriculo, lerCompetencia, sqlDoCurriculo } from "./curriculo.mjs"
import { AREAS_COMPETENCIA } from "../lib/academia.ts"

const dir = new URL("../supabase/seed/academia/", import.meta.url)
const destino = new URL("../supabase/051_academia_curriculo.sql", import.meta.url)
const verificar = process.argv.includes("--verificar")

const competencias = []
const erros = []
for (const nome of readdirSync(dir).filter((n) => n.endsWith(".md")).sort()) {
  const r = lerCompetencia(nome, readFileSync(new URL(nome, dir), "utf8"))
  if ("erros" in r) erros.push(...r.erros)
  else competencias.push(r.competencia)
}
erros.push(...conferirCurriculo(competencias))
if (erros.length) {
  console.error(`Currículo com ${erros.length} problema(s):\n  ${erros.join("\n  ")}`)
  process.exit(1)
}

const licoes = competencias.reduce((s, c) => s + c.licoes.length, 0)
const quizzes = competencias.reduce((s, c) => s + c.licoes.filter((l) => l.tipo === "quiz").length, 0)
const porNivel = ["Fundamental", "Principal", "Avançada"].map((n) => `${competencias.filter((c) => c.nivel === n).length} ${n}`).join(", ")
const areas = AREAS_COMPETENCIA.map((a) => `'${a}'`).join(", ")

const sql = `-- =============================================================================
-- GEAR — Academia: currículo do zero ao avançado (GERADO — não edite à mão)
-- Rodar no SQL Editor, DEPOIS de 050_duas_etapas.sql. Pode rodar mais de uma
-- vez. Não apaga nem muda dado que já existe.
--
-- Gerado por scripts/gerar-sql-academia.mjs a partir de supabase/seed/academia/.
-- ${competencias.length} competências (${porNivel}), ${licoes} lições (${quizzes} quizzes).
--
--   1. Área "Programação" entra no CHECK de modulos.area (Linux, Git, Python).
--   2. Carga das competências e lições. SÓ INSERE o que falta: competência pelo
--      código, lição pelo título dentro da competência. Correção feita pelo
--      site sobrevive a reaplicar; lição feita por membro nunca é apagada.
--   3. "Recomendado antes" só onde ninguém escolheu outro pelo site.
--
-- Os 9 módulos antigos (sem código) continuam como estão: a tela já os
-- esconde como legado, e as comprovações antigas seguem valendo.
-- =============================================================================

-- 1. ÁREA "PROGRAMAÇÃO" --------------------------------------------------------
-- O CHECK nasceu inline na 043, com nome gerado pelo Postgres; acha pelo conteúdo.
do $$
declare c text;
begin
  for c in
    select conname from pg_constraint
    where conrelid = 'public.modulos'::regclass and contype = 'c'
      and pg_get_constraintdef(oid) like '%Manipula%'
  loop
    execute format('alter table public.modulos drop constraint %I', c);
  end loop;
end
$$;
alter table public.modulos add constraint modulos_area_valida
  check (area is null or area in (${areas}));

-- 2. COMPETÊNCIAS E LIÇÕES -----------------------------------------------------
${sqlDoCurriculo(competencias)}

-- =============================================================================
-- CONFERÊNCIA — rode logo após aplicar
--
--   select nivel, count(*) competencias, sum((select count(*) from public.licoes l where l.modulo_id = m.id)) licoes
--   from public.modulos m where codigo is not null group by nivel;
--   -- esperado: ${porNivel}; ${licoes} lições no total
-- =============================================================================
`

if (verificar) {
  let atual = ""
  try { atual = readFileSync(destino, "utf8") } catch { /* não existe */ }
  if (atual !== sql) {
    console.error("supabase/051_academia_curriculo.sql está desatualizado. Rode: npm run academia:sql")
    process.exit(1)
  }
  console.log(`051 em dia: ${competencias.length} competências, ${licoes} lições.`)
} else {
  writeFileSync(destino, sql)
  console.log(`supabase/051_academia_curriculo.sql: ${competencias.length} competências (${porNivel}), ${licoes} lições.`)
}
