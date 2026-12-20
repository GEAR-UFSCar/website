// Roda com: node scripts/testar-horas.mjs
import assert from "node:assert/strict"
import { csvDeHoras, duracaoSugerida, formatarHoras, frequencia, linhasDeHoras, montarRelatorio, nomeDoMes, somarHoras, textoDoRelatorio } from "../lib/horas.ts"

assert.equal(formatarHoras(1.5), "1h30")
assert.equal(formatarHoras(2), "2h")
assert.equal(formatarHoras(0.25), "0h15")
assert.equal(duracaoSugerida("2026-10-01T19:00:00Z", "2026-10-01T21:10:00Z"), 2)
assert.equal(duracaoSugerida("2026-10-01T19:00:00Z", null), 2)
assert.equal(duracaoSugerida("2026-10-01T19:00:00Z", "2026-10-01T19:10:00Z"), 0.5)
const linhas = linhasDeHoras(
  [{ id: "e", dia: "2026-10-01", horas: "1.5", atividade: "Reunião: Geral" }],
  [{ id: "l", data: "2026-10-05", horas: "3", descricao: "Viagem" }],
)
assert.equal(linhas[0].chave, "l")
assert.equal(somarHoras(linhas), 4.5)
assert.equal(linhas[1].descricao, "Reunião: Geral")

const sessao = (chave, dia, frente, ...presentes) => ({ chave, dia, frente, presentes: new Set(presentes) })
const sessoes = [
  sessao("r1", "2026-10-01", null, "ana", "bia"),
  sessao("r2", "2026-10-08", null, "bia"),
  sessao("c1", "2026-10-10", "Competição", "bia"),
  sessao("r3", "2026-10-15", null, "bia"),
  sessao("r4", "2026-10-22", null, "bia"),
  sessao("p1", "2026-10-23", "Pesquisa", "bia"),
]
const ana = { id: "ana", frente: "Competição", desde: "2026-09-01" }

// Ana: espera r1–r4 e c1 (não p1); veio só em r1; avisou em r3.
const f = frequencia(ana, sessoes, new Set(["r3|ana"]))
assert.deepEqual(f, { esperadas: 5, faltas: 4, avisadas: 1, seguidas: 3, alerta: true })

// Presença recente fecha a sequência.
const comPresenca = [...sessoes, sessao("r5", "2026-10-29", null, "ana")]
assert.equal(frequencia(ana, comPresenca, new Set()).seguidas, 0)
// ...mas 4 de 6 ainda passa dos 25%.
assert.equal(frequencia(ana, comPresenca, new Set()).alerta, true)

// Quem entrou depois não deve as sessões anteriores.
const nova = { id: "cris", frente: "Pesquisa", desde: "2026-10-20" }
assert.deepEqual(frequencia(nova, sessoes, new Set()), { esperadas: 2, faltas: 2, avisadas: 0, seguidas: 2, alerta: true })

// Sem sessões esperadas não há alerta.
assert.equal(frequencia({ id: "x", frente: null, desde: "2027-01-01" }, sessoes, new Set()).alerta, false)

// Registro próprio aprovado entra na mesma lista.
const comProprio = linhasDeHoras([], [], [{ id: "d", data: "2026-10-03", horas: "2.5", atividade: "Chassi" }])
assert.equal(comProprio[0].origem, "Registro próprio")
assert.equal(somarHoras(comProprio), 2.5)

// Relatório: período inclusivo, agrupado por pessoa, trilha, categoria e mês.
const r = (usuarioId, nome, data, horas, categoria, frente, origem = "Registro próprio") =>
  ({ usuarioId, nome, data, horas, categoria, frente, atividade: `${categoria} de ${nome}`, origem })
const registros = [
  r("a", "Ana", "2026-10-01", 2, "Reuniões e eventos", null, "Chamada"),
  r("b", "Bruno", "2026-10-01", 2, "Reuniões e eventos", null, "Chamada"),
  r("a", "Ana", "2026-10-15", 3, "Desenvolvimento", "Competição"),
  r("b", "Bruno", "2026-11-02", 4.5, "Estudo e formação", "Pesquisa"),
  r("a", "Ana", "2026-11-30", 1, "Desenvolvimento", "Competição"),
  r("a", "Ana", "2026-12-01", 9, "Desenvolvimento", "Competição"), // fora do período
  r("b", "Bruno", "2026-09-30", 9, "Outro", null), // fora do período
]
const rel = montarRelatorio(registros, "2026-10-01", "2026-11-30")
assert.equal(rel.total, 12.5)
assert.deepEqual(rel.pessoas.map((p) => [p.nome, p.total, p.registros]), [["Bruno", 6.5, 2], ["Ana", 6, 3]])
assert.equal(rel.pessoas.find((p) => p.nome === "Ana").porCategoria.Desenvolvimento, 4)
assert.deepEqual(rel.porFrente, [
  { frente: "Pesquisa", total: 4.5, pessoas: 1 },
  { frente: "Geral", total: 4, pessoas: 2 },
  { frente: "Competição", total: 4, pessoas: 1 },
])
// categorias na ordem da lista, não na de horas
assert.deepEqual(rel.porCategoria.map((c) => c.categoria), ["Desenvolvimento", "Estudo e formação", "Reuniões e eventos"])
assert.deepEqual(rel.porMes, [{ mes: "2026-10", total: 7 }, { mes: "2026-11", total: 5.5 }])
assert.equal(rel.registros[0].data, "2026-10-01")
assert.equal(nomeDoMes("2026-11"), "nov/2026")
assert.equal(montarRelatorio(registros, "2027-01-01", "2027-01-31").total, 0)

// CSV no formato do Excel em português.
const csv = csvDeHoras([
  r("a", "Ana", "2026-10-15", 2.5, "Desenvolvimento", "Competição"),
  { ...r("b", "Bruno", "2026-11-02", 1, "Outro", null), atividade: 'Lab; "teste"' },
]).split("\r\n")
assert.equal(csv[0], "Data;Membro;Trilha;Categoria;Atividade;Horas;Origem")
assert.equal(csv[1], "15/10/2026;Ana;Competição;Desenvolvimento;Desenvolvimento de Ana;2,5;Registro próprio")
assert.equal(csv[2], '02/11/2026;Bruno;Geral;Outro;"Lab; ""teste""";1;Registro próprio')

// Texto para a ProEx: números medidos, porcentagem por tipo, trilha só quando o relatório é geral.
const texto = textoDoRelatorio({ rel, membros: 13, encontros: 1 }).split("\n")
assert.equal(texto[0], "GEAR: Grupo de Extensão em Automação e Robótica · Relatório de horas · 01/10/2026 a 30/11/2026")
assert.ok(texto.includes("Membros com horas registradas: 2 de 13"))
assert.ok(texto.includes("Carga horária total registrada: 12h30"))
assert.ok(texto.includes("Carga horária média por participante: 6h15"))
assert.ok(texto.includes("Desenvolvimento: 4h (32%)"))
assert.ok(texto.includes("Pesquisa: 4h30 · 1 participante(s)"))
assert.ok(texto.includes("nov/2026: 5h30"))
const daTrilha = textoDoRelatorio({ rel, membros: 4, encontros: 0, frente: "Competição" })
assert.ok(daTrilha.split("\n")[0].endsWith("· Trilha Competição"))
assert.ok(!daTrilha.includes("POR TRILHA"))
assert.ok(textoDoRelatorio({ rel: montarRelatorio([], "2027-01-01", "2027-01-31"), membros: 13, encontros: 0 }).includes("nenhuma no período"))

console.log("horas: ok")
