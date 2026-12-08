// Lógica pura da Academia (047): quiz em texto, vídeo, sequência, próxima lição.
import assert from "node:assert/strict"
import { readdirSync, readFileSync } from "node:fs"

import { continuarEstudo, eLinkDoLab, embedDoVideo, escreverQuiz, lerQuiz, mapaDaFormacao, proximaLicao, sequenciaDias } from "../lib/academia.ts"
import { conferirCurriculo, lerCompetencia, sqlDoCurriculo } from "./curriculo.mjs"

const texto = `? Qual comando lista os tópicos?
- ros2 node list
* ros2 topic list
> topic, não node.

? 2 + 2?
* 4
- 5`
const q = lerQuiz(texto)
assert.deepEqual(q, { questoes: [
  { pergunta: "Qual comando lista os tópicos?", opcoes: ["ros2 node list", "ros2 topic list"], correta: 1, explicacao: "topic, não node." },
  { pergunta: "2 + 2?", opcoes: ["4", "5"], correta: 0 },
] })
assert.deepEqual(lerQuiz(escreverQuiz(q.questoes)), q, "ida e volta")
assert.match(lerQuiz("? a\n- x\n- y").erro, /exatamente uma/)
assert.match(lerQuiz("? a\n* x\n* y").erro, /exatamente uma/)
assert.match(lerQuiz("? a\n* x").erro, /duas opções/)
assert.match(lerQuiz("- x").erro, /Comece/)
assert.match(lerQuiz("").erro, /pelo menos uma/)

const emb = "https://www.youtube-nocookie.com/embed/dQw4w9WgXcQ"
assert.equal(embedDoVideo("https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=10"), emb)
assert.equal(embedDoVideo("https://youtu.be/dQw4w9WgXcQ"), emb)
assert.equal(embedDoVideo("https://youtube.com/shorts/dQw4w9WgXcQ"), emb)
assert.equal(embedDoVideo("https://vimeo.com/123"), null)
assert.equal(embedDoVideo("https://youtube.com/watch?v=<script>"), null)
assert.equal(embedDoVideo("lixo"), null)

assert.equal(sequenciaDias([], "2026-11-25"), 0)
assert.equal(sequenciaDias(["2026-11-25", "2026-11-24", "2026-11-23"], "2026-11-25"), 3)
assert.equal(sequenciaDias(["2026-11-24", "2026-11-23"], "2026-11-25"), 2, "ontem ainda vale")
assert.equal(sequenciaDias(["2026-11-23"], "2026-11-25"), 0, "pulou um dia, zera")
assert.equal(sequenciaDias(["2026-03-01", "2026-02-28"], "2026-03-01"), 2, "virada de mês")

const ls = [{ id: "a" }, { id: "b" }, { id: "c" }]
assert.equal(proximaLicao(ls, new Set(["a"]))?.id, "b")
assert.equal(proximaLicao(ls, new Set(["a", "c"]))?.id, "b")
assert.equal(proximaLicao(ls, new Set(["a", "b", "c"])), null)

const lc = [{ id: "a1", modulo_id: "A" }, { id: "a2", modulo_id: "A" }, { id: "b1", modulo_id: "B" }, { id: "b2", modulo_id: "B" }]
assert.equal(continuarEstudo(lc, []), null, "sem nada feito, nada a continuar")
assert.deepEqual(continuarEstudo(lc, [{ licao_id: "b1" }, { licao_id: "a1" }]), { moduloId: "B", licao: lc[3], href: "/membros/aprendizagem/B?licao=b2" }, "a mais recente manda")
assert.equal(continuarEstudo(lc, [{ licao_id: "b2" }, { licao_id: "b1" }, { licao_id: "a1" }])?.licao.id, "a2", "B terminada, volta para A")
assert.equal(continuarEstudo(lc, lc.map((l) => ({ licao_id: l.id }))), null, "tudo feito")

console.log("academia: ok")

// --- 051: link do lab e mapa da formação -----------------------------------------

assert.equal(eLinkDoLab("https://codespaces.new/GEAR-UFSCar/gear-lab"), true)
assert.equal(eLinkDoLab("https://github.com/codespaces/new?repo=1"), true)
assert.equal(eLinkDoLab("http://codespaces.new/x"), false, "só https")
assert.equal(eLinkDoLab("https://codespaces.new.evil.com/x"), false, "host exato")
assert.equal(eLinkDoLab("https://docs.ros.org"), false)
assert.equal(eLinkDoLab(null), false)
assert.equal(eLinkDoLab("lixo"), false)

const mods = [
  { id: "p2", codigo: "PRG-02", titulo: "Python", area: "Programação", nivel: "Fundamental", ordem: 11, requisito_id: "p1" },
  { id: "p1", codigo: "PRG-01", titulo: "Linux", area: "Programação", nivel: "Fundamental", ordem: 10, requisito_id: null },
  { id: "r2", codigo: "ROS-02", titulo: "ROS 2 inter.", area: "ROS 2", nivel: "Principal", ordem: 10, requisito_id: "p2" },
  { id: "leg", codigo: null, titulo: "Legado", area: null, nivel: "Fundamental", ordem: 1, requisito_id: null },
]
let mapa = mapaDaFormacao(mods, [], {})
assert.deepEqual(mapa.colunas.map((c) => c.itens.map((i) => i.codigo)), [["PRG-01", "PRG-02"], ["ROS-02"], []], "ordem da formação, sem legado")
assert.equal(mapa.proxima?.codigo, "PRG-01", "novato começa do começo")
assert.equal(mapa.colunas[0].itens[1].falta, "PRG-01", "aviso de recomendado antes")
assert.equal(mapa.total, 3)

mapa = mapaDaFormacao(mods, [{ modulo_id: "p1", estado: "Aprovada" }], { p2: { feitas: 1, total: 4 } })
assert.equal(mapa.proxima?.codigo, "PRG-02", "aprovou PRG-01, segue para PRG-02")
assert.equal(mapa.colunas[0].itens[0].situacao, "aprovada")
assert.equal(mapa.colunas[0].itens[0].pct, 100)
assert.equal(mapa.colunas[0].itens[1].situacao, "estudando")
assert.equal(mapa.colunas[0].itens[1].pct, 25)
assert.equal(mapa.colunas[0].itens[1].falta, null)

mapa = mapaDaFormacao(mods, [{ modulo_id: "p1", estado: "Aprovada" }, { modulo_id: "p2", estado: "Enviada" }], {})
assert.equal(mapa.colunas[0].itens[1].situacao, "em-revisao")
assert.equal(mapa.proxima, null, "ROS-02 espera a PRG-02 ser aprovada; nada recomendado enquanto isso")
assert.equal(mapa.aprovadas, 1)

// --- 051: o currículo em supabase/seed/academia ------------------------------------

const cab = (extra = "") => `---\ncodigo: TST-01\ntitulo: T\nnivel: Fundamental\narea: ROS 2\npontos: 10\nordem: 1\ndescricao: d\ncriterio: c\n${extra}---\n`
const ok = lerCompetencia("t.md", cab() + "@@ texto 10 | A\ncorpo com 'aspas' e $dolar$ e $licao$\n@@ quiz 5 | Q\nintro\n? p\n- a\n* b\n> porque")
assert.ok("competencia" in ok, JSON.stringify(ok))
assert.equal(ok.competencia.licoes.length, 2)
assert.deepEqual(ok.competencia.licoes[1], { ordem: 2, titulo: "Q", tipo: "quiz", duracao: 5, corpo: "intro", questoes: [{ pergunta: "p", opcoes: ["a", "b"], correta: 1, explicacao: "porque" }] })
const sqlT = sqlDoCurriculo([ok.competencia])
assert.match(sqlT, /\$licao1\$corpo com 'aspas' e \$dolar\$ e \$licao\$\$licao1\$/, "dollar-quote escolhe marca que não aparece no texto")
assert.match(sqlT, /on conflict \(codigo\) do nothing/)
assert.match(sqlT, /and not exists/)

const erros = (t) => lerCompetencia("t.md", t).erros ?? []
assert.ok(erros(cab().replace("TST-01", "tst1") + "@@ texto 1 | A\nx").some((e) => /formato/.test(e)))
assert.ok(erros(cab().replace("ROS 2", "Culinária") + "@@ texto 1 | A\nx").some((e) => /área/.test(e)))
assert.ok(erros(cab() + "@@ quiz 5 | Q\n? p\n- a\n- b").some((e) => /exatamente uma/.test(e)))
assert.ok(erros(cab() + "@@ texto 5 | A\nx\n@@ texto 5 | A\ny").some((e) => /repetido/.test(e)))
assert.ok(erros(cab()).some((e) => /nenhuma lição/.test(e)))
assert.ok(erros(cab("conteudo_url: http://x\n") + "@@ texto 1 | A\nx").some((e) => /https/.test(e)))

const c = (codigo, nivel, requisito = null) => ({ codigo, nivel, requisito, arquivo: codigo })
assert.deepEqual(conferirCurriculo([c("A-01", "Fundamental"), c("B-01", "Principal", "A-01")]), [])
assert.ok(conferirCurriculo([c("A-01", "Fundamental", "Z-01")]).some((e) => /não existe/.test(e)))
assert.ok(conferirCurriculo([c("A-01", "Fundamental", "B-01"), c("B-01", "Principal")]).some((e) => /nível mais alto/.test(e)))
assert.ok(conferirCurriculo([c("A-01", "Principal", "B-01"), c("B-01", "Principal", "A-01")]).some((e) => /ciclo/.test(e)))
assert.ok(conferirCurriculo([c("A-01", "Principal"), c("A-01", "Principal")]).some((e) => /repetido/.test(e)))

// o currículo de verdade passa em todas as regras
const dirSemente = new URL("../supabase/seed/academia/", import.meta.url)
const todas = readdirSync(dirSemente).filter((n) => n.endsWith(".md")).map((n) => lerCompetencia(n, readFileSync(new URL(n, dirSemente), "utf8")))
const problemas = todas.flatMap((r) => r.erros ?? [])
assert.deepEqual(problemas, [], "currículo com problema")
const curr = todas.map((r) => r.competencia)
assert.deepEqual(conferirCurriculo(curr), [])
for (const nivel of ["Fundamental", "Principal", "Avançada"]) assert.ok(curr.some((x) => x.nivel === nivel), `sem competência ${nivel}`)
for (const x of curr) {
  assert.ok(x.licoes.some((l) => l.tipo === "quiz"), `${x.codigo} sem quiz de fixação`)
  assert.ok(x.licoes.filter((l) => l.tipo === "texto").length >= 3, `${x.codigo} com menos de 3 lições de texto`)
}
assert.ok(curr.filter((x) => !x.requisito).every((x) => x.nivel !== "Avançada"), "toda Avançada tem recomendado antes")

console.log("academia (051): ok")
