/**
 * Currículo da Academia em arquivos (051): `supabase/seed/academia/*.md` →
 * competências e lições. Lógica pura, sem rede nem banco: o gerador
 * (scripts/gerar-sql-academia.mjs) e o teste (scripts/testar-academia.mjs)
 * usam as mesmas funções, então o que o teste aprova é o que vai para o SQL.
 * É .mjs (e não lib/*.ts) porque importa lib/academia.ts com a extensão, como
 * os scripts fazem, e o tsc do site não aceita esse import.
 *
 * Formato de um arquivo:
 *
 *   ---
 *   codigo: ROS-01
 *   titulo: ROS 2 no GEAR Lab
 *   nivel: Fundamental
 *   area: ROS 2
 *   pontos: 40
 *   ordem: 16
 *   requisito: PRG-02             (opcional; código de outra competência)
 *   conteudo_url: https://...     (opcional; codespaces.new vira botão do GEAR Lab)
 *   descricao: uma linha
 *   criterio: uma linha (o que a revisão confere)
 *   ---
 *   @@ texto 20 | Título da lição
 *   corpo em Markdown...
 *   @@ quiz 10 | Fixação
 *   texto opcional antes da 1ª questão (vira o corpo)
 *   ? pergunta
 *   - errada
 *   * certa
 *   > explicação
 */
import { AREAS_COMPETENCIA, lerQuiz, NIVEIS_ACADEMIA } from "../lib/academia.ts"

const CODIGO = /^[A-Z0-9]{2,6}-[0-9]{2,3}$/
const CABECALHO = /^@@\s+(texto|quiz)\s+(\d+)\s*\|\s*(.+)$/

/** Lê um arquivo do currículo. Devolve a competência ou a lista de problemas achados. */
export function lerCompetencia(arquivo, texto) {
  const erros = []
  const bruto = texto.replace(/\r\n/g, "\n")
  const m = bruto.match(/^---\n([\s\S]*?)\n---\n([\s\S]*)$/)
  if (!m) return { erros: [`${arquivo}: falta o cabeçalho entre linhas "---"`] }

  const meta = {}
  for (const linha of m[1].split("\n")) {
    if (!linha.trim()) continue
    const i = linha.indexOf(":")
    if (i < 0) {
      erros.push(`${arquivo}: linha do cabeçalho sem "chave: valor": ${linha}`)
      continue
    }
    meta[linha.slice(0, i).trim()] = linha.slice(i + 1).trim()
  }

  const obrig = ["codigo", "titulo", "nivel", "area", "pontos", "ordem", "descricao", "criterio"]
  for (const k of obrig) if (!meta[k]) erros.push(`${arquivo}: falta "${k}" no cabeçalho`)
  if (meta.codigo && !CODIGO.test(meta.codigo)) erros.push(`${arquivo}: código "${meta.codigo}" fora do formato AAA-00`)
  if (meta.nivel && !NIVEIS_ACADEMIA.includes(meta.nivel)) erros.push(`${arquivo}: nível "${meta.nivel}" não existe`)
  if (meta.area && !AREAS_COMPETENCIA.includes(meta.area)) erros.push(`${arquivo}: área "${meta.area}" não existe`)
  const pontos = Number(meta.pontos)
  if (!Number.isInteger(pontos) || pontos < 0 || pontos > 1000) erros.push(`${arquivo}: pontos entre 0 e 1000`)
  const ordem = Number(meta.ordem)
  if (!Number.isInteger(ordem) || ordem < 1) erros.push(`${arquivo}: ordem inteira positiva`)
  if (meta.titulo && meta.titulo.length > 200) erros.push(`${arquivo}: título com mais de 200 caracteres`)
  if (meta.descricao && meta.descricao.length > 2000) erros.push(`${arquivo}: descrição com mais de 2000 caracteres`)
  if (meta.criterio && meta.criterio.length > 2000) erros.push(`${arquivo}: critério com mais de 2000 caracteres`)
  if (meta.requisito && !CODIGO.test(meta.requisito)) erros.push(`${arquivo}: requisito "${meta.requisito}" fora do formato`)
  if (meta.conteudo_url && !/^https:\/\/\S+$/.test(meta.conteudo_url)) erros.push(`${arquivo}: conteudo_url precisa ser https`)

  const licoes = []
  const blocos = m[2].split(/^(?=@@ )/m).filter((b) => b.trim())
  if (blocos.length === 0) erros.push(`${arquivo}: nenhuma lição ("@@ texto 20 | Título")`)
  for (const bloco of blocos) {
    const [primeira, ...resto] = bloco.split("\n")
    const c = primeira.match(CABECALHO)
    if (!c) {
      erros.push(`${arquivo}: cabeçalho de lição inválido: ${primeira}`)
      continue
    }
    const [, tipo, dur, tituloBruto] = c
    const titulo = tituloBruto.trim()
    const duracao = Number(dur)
    const corpoTodo = resto.join("\n").trim()
    const onde = `${arquivo} › ${titulo}`
    if (duracao < 1 || duracao > 600) erros.push(`${onde}: duração entre 1 e 600 min`)
    if (titulo.length > 200) erros.push(`${onde}: título longo demais`)
    if (licoes.some((l) => l.titulo === titulo)) erros.push(`${onde}: título repetido na mesma competência`)

    if (tipo === "texto") {
      if (!corpoTodo) erros.push(`${onde}: lição de texto vazia`)
      if (corpoTodo.length > 50000) erros.push(`${onde}: corpo passa de 50 000 caracteres`)
      licoes.push({ ordem: licoes.length + 1, titulo, tipo: "texto", duracao, corpo: corpoTodo, questoes: [] })
    } else {
      const inicio = corpoTodo.search(/^\?/m)
      const intro = inicio > 0 ? corpoTodo.slice(0, inicio).trim() : ""
      const quiz = lerQuiz(inicio >= 0 ? corpoTodo.slice(inicio) : "")
      if ("erro" in quiz) {
        erros.push(`${onde}: ${quiz.erro}`)
        continue
      }
      licoes.push({ ordem: licoes.length + 1, titulo, tipo: "quiz", duracao, corpo: intro, questoes: quiz.questoes })
    }
  }

  if (erros.length) return { erros }
  return {
    competencia: {
      arquivo,
      codigo: meta.codigo,
      titulo: meta.titulo,
      nivel: meta.nivel,
      area: meta.area,
      pontos,
      ordem,
      requisito: meta.requisito || null,
      conteudo_url: meta.conteudo_url || null,
      descricao: meta.descricao,
      criterio: meta.criterio,
      licoes,
    },
  }
}

/** Confere o currículo como um todo: códigos únicos, requisitos que existem, sem ciclo. */
export function conferirCurriculo(competencias) {
  const erros = []
  const porCodigo = new Map()
  for (const c of competencias) {
    if (porCodigo.has(c.codigo)) erros.push(`código ${c.codigo} repetido (${porCodigo.get(c.codigo).arquivo} e ${c.arquivo})`)
    porCodigo.set(c.codigo, c)
  }
  for (const c of competencias) {
    if (c.requisito && !porCodigo.has(c.requisito)) erros.push(`${c.codigo}: requisito ${c.requisito} não existe`)
    if (c.requisito === c.codigo) erros.push(`${c.codigo}: requisito de si mesma`)
    // nível do requisito não pode ser mais alto que o da competência
    const r = c.requisito ? porCodigo.get(c.requisito) : null
    if (r && NIVEIS_ACADEMIA.indexOf(r.nivel) > NIVEIS_ACADEMIA.indexOf(c.nivel)) {
      erros.push(`${c.codigo} (${c.nivel}) recomenda antes ${r.codigo} (${r.nivel}), que é de nível mais alto`)
    }
  }
  // ciclo: seguir a cadeia de requisitos não pode voltar ao começo
  for (const c of competencias) {
    const vistos = new Set()
    let atual = c
    while (atual?.requisito) {
      if (vistos.has(atual.codigo)) {
        erros.push(`ciclo de requisitos passando por ${c.codigo}`)
        break
      }
      vistos.add(atual.codigo)
      atual = porCodigo.get(atual.requisito)
    }
  }
  return erros
}

/** Texto SQL com aspas simples escapadas. */
const txt = (v) => (v == null ? "null" : `'${v.replace(/'/g, "''")}'`)

/** Dollar-quote com uma marca que não aparece no texto (corpo de lição tem aspas, crases, $...). */
function dolar(v) {
  let n = 0
  let marca = "$licao$"
  while (v.includes(marca)) marca = `$licao${++n}$`
  return `${marca}${v}${marca}`
}

/**
 * SQL idempotente da carga inicial. Só INSERE o que falta: rodar de novo não
 * sobrescreve o que a diretoria corrigiu pelo site nem apaga lição feita.
 */
export function sqlDoCurriculo(competencias) {
  const ordenadas = [...competencias].sort(
    (a, b) => NIVEIS_ACADEMIA.indexOf(a.nivel) - NIVEIS_ACADEMIA.indexOf(b.nivel) || a.ordem - b.ordem,
  )
  const partes = []

  for (const c of ordenadas) {
    const minutos = c.licoes.reduce((s, l) => s + l.duracao, 0)
    partes.push(`-- ${c.codigo} · ${c.titulo} (${c.nivel}, ${c.licoes.length} lições)`)
    partes.push(
      `insert into public.modulos (codigo, titulo, nivel, area, pontos, ordem, descricao, criterio_aceite, conteudo_url, duracao_estimada)\n` +
        `values (${[txt(c.codigo), txt(c.titulo), txt(c.nivel), txt(c.area), c.pontos, c.ordem, txt(c.descricao), txt(c.criterio), txt(c.conteudo_url), minutos].join(", ")})\n` +
        `on conflict (codigo) do nothing;`,
    )
    for (const l of c.licoes) {
      partes.push(
        `insert into public.licoes (modulo_id, ordem, titulo, tipo, corpo, questoes, duracao_min)\n` +
          `select m.id, ${l.ordem}, ${txt(l.titulo)}, '${l.tipo}', ${dolar(l.corpo)}, ${dolar(JSON.stringify(l.questoes))}::jsonb, ${l.duracao}\n` +
          `from public.modulos m\n` +
          `where m.codigo = ${txt(c.codigo)}\n` +
          `  and not exists (select 1 from public.licoes x where x.modulo_id = m.id and x.titulo = ${txt(l.titulo)});`,
      )
    }
    partes.push("")
  }

  partes.push("-- Recomendado antes: só preenche onde ninguém escolheu outro pelo site")
  for (const c of ordenadas.filter((x) => x.requisito)) {
    partes.push(
      `update public.modulos m set requisito_id = r.id from public.modulos r\n` +
        `where m.codigo = ${txt(c.codigo)} and r.codigo = ${txt(c.requisito)} and m.requisito_id is null;`,
    )
  }
  return partes.join("\n")
}
