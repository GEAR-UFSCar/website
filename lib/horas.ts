/**
 * Horas de extensão (033): o que a tela de cada membro e a da Gestão somam.
 * Dado puro, sem React, para o mesmo cálculo valer nas duas.
 */

/** `atividade` é o nome do evento congelado no registro (034): sobrevive ao evento apagado. */
export type Chamada = { id: string; dia: string; horas: number; atividade: string }
export type HoraLancada = { id: string; data: string; horas: number; descricao: string }

/** Horas que o próprio membro registrou (048); só as aprovadas entram no total. */
export type HoraDeclarada = { id: string; data: string; horas: number; atividade: string }

export type LinhaHoras = {
  chave: string
  data: string
  descricao: string
  horas: number
  origem: "Evento" | "Lançamento" | "Registro próprio"
}

/** Junta chamada, lançamento avulso e registro próprio aprovado, mais recente primeiro. */
export function linhasDeHoras(chamadas: Chamada[], lancadas: HoraLancada[], declaradas: HoraDeclarada[] = []): LinhaHoras[] {
  return [
    ...chamadas.map((c) => ({
      chave: c.id,
      data: c.dia,
      descricao: c.atividade,
      horas: Number(c.horas),
      origem: "Evento" as const,
    })),
    ...lancadas.map((l) => ({
      chave: l.id,
      data: l.data,
      descricao: l.descricao,
      horas: Number(l.horas),
      origem: "Lançamento" as const,
    })),
    ...declaradas.map((d) => ({
      chave: d.id,
      data: d.data,
      descricao: d.atividade,
      horas: Number(d.horas),
      origem: "Registro próprio" as const,
    })),
  ].sort((a, b) => b.data.localeCompare(a.data))
}

export const somarHoras = (linhas: { horas: number }[]) => linhas.reduce((s, l) => s + Number(l.horas), 0)

/** 1.5 → "1h30"; o banco guarda decimal, a tela fala em horas e minutos. */
export function formatarHoras(horas: number) {
  const total = Math.round(horas * 60)
  const h = Math.floor(total / 60)
  const m = total % 60
  return m === 0 ? `${h}h` : `${h}h${String(m).padStart(2, "0")}`
}

/** Duração sugerida para a chamada: a do evento, arredondada a meia hora; sem fim, 2h. */
export function duracaoSugerida(inicio: string, fim: string | null) {
  if (!fim) return 2
  const horas = (new Date(fim).getTime() - new Date(inicio).getTime()) / 3_600_000
  return horas > 0 && horas <= 24 ? Math.max(0.5, Math.round(horas * 2) / 2) : 2
}

/*
 * FREQUÊNCIA (doc. 27 art. 3; Regimento art. 13 III; doc. 35)
 * Uma sessão é um dia de evento em que alguém fez a chamada: sem chamada não
 * há como saber quem faltou. Espera-se de cada membro as sessões gerais e as
 * da própria frente, a partir do dia em que entrou. "Não vou" marcado no
 * calendário conta como aviso: a falta continua sendo falta para os 25%, mas
 * não entra na sequência, que o Regimento conta só "sem justificativa".
 */
export const ALERTA_SEGUIDAS = 3
export const ALERTA_PERCENTUAL = 0.25

export type Sessao = { chave: string; dia: string; frente: string | null; presentes: Set<string> }
export type Esperado = { id: string; frente: string | null; desde: string }
export type Frequencia = { esperadas: number; faltas: number; avisadas: number; seguidas: number; alerta: boolean }

/** `avisos` guarda `${chave da sessão}|${usuario}` de quem marcou "Não vou". */
export function frequencia(pessoa: Esperado, sessoes: Sessao[], avisos: Set<string>): Frequencia {
  const minhas = sessoes
    .filter((s) => s.dia >= pessoa.desde && (s.frente === null || s.frente === pessoa.frente))
    .sort((a, b) => b.dia.localeCompare(a.dia))
  let faltas = 0
  let avisadas = 0
  let seguidas = 0
  let sequenciaAberta = true
  for (const s of minhas) {
    if (s.presentes.has(pessoa.id)) {
      sequenciaAberta = false
      continue
    }
    faltas++
    if (avisos.has(`${s.chave}|${pessoa.id}`)) avisadas++
    else if (sequenciaAberta) seguidas++
  }
  const alerta = seguidas >= ALERTA_SEGUIDAS || (minhas.length > 0 && faltas / minhas.length >= ALERTA_PERCENTUAL)
  return { esperadas: minhas.length, faltas, avisadas, seguidas, alerta }
}

/*
 * CATEGORIAS E RELATÓRIO (048)
 * A lista espelha categoria_de_hora_valida() no banco. "Reuniões e eventos" é
 * a categoria da chamada: o membro não escolhe, para a mesma reunião não
 * entrar duas vezes (pela chamada e pelo registro próprio).
 */
export const CATEGORIAS_HORA = [
  "Desenvolvimento",
  "Estudo e formação",
  "Reuniões e eventos",
  "Extensão e divulgação",
  "Competição",
  "Gestão",
  "Outro",
] as const
export type CategoriaHora = (typeof CATEGORIAS_HORA)[number]
export const CATEGORIAS_DO_MEMBRO = CATEGORIAS_HORA.filter((c) => c !== "Reuniões e eventos")

/** Exemplo de cada categoria, para quem registra não ficar em dúvida. */
export const EXEMPLO_CATEGORIA: Record<CategoriaHora, string> = {
  Desenvolvimento: "montar, programar, testar robô ou projeto",
  "Estudo e formação": "lição da Academia, curso, leitura técnica",
  "Reuniões e eventos": "entra pela chamada",
  "Extensão e divulgação": "oficina, palestra, estande, visita a escola",
  Competição: "preparação, treino, viagem e prova",
  Gestão: "organização da entidade, documentos, contato com parceiros",
  Outro: "o que não cabe nas outras",
}

/** Uma hora que conta, de qualquer origem, com o que o relatório precisa para agrupar. */
export type RegistroHora = {
  usuarioId: string
  nome: string
  data: string
  horas: number
  categoria: string
  /** Trilha da atividade; null = geral (reunião de todos, gestão). */
  frente: string | null
  atividade: string
  origem: "Chamada" | "Lançamento da gestão" | "Registro próprio"
}

export type LinhaPessoa = { usuarioId: string; nome: string; total: number; porCategoria: Record<string, number>; registros: number }
export type Relatorio = {
  de: string
  ate: string
  total: number
  pessoas: LinhaPessoa[]
  porFrente: { frente: string; total: number; pessoas: number }[]
  porCategoria: { categoria: string; total: number }[]
  porMes: { mes: string; total: number }[]
  registros: RegistroHora[]
}

const somaEm = (mapa: Map<string, number>, chave: string, horas: number) => mapa.set(chave, (mapa.get(chave) ?? 0) + horas)

/**
 * Agrupa as horas do período [de, ate], datas "YYYY-MM-DD" inclusivas.
 * Pessoas e trilhas em ordem de horas; categorias na ordem da lista; meses em
 * ordem de calendário. Quem não tem hora no período não aparece.
 */
export function montarRelatorio(todos: RegistroHora[], de: string, ate: string): Relatorio {
  const registros = todos
    .filter((r) => r.data >= de && r.data <= ate)
    .sort((a, b) => a.data.localeCompare(b.data) || a.nome.localeCompare(b.nome, "pt-BR"))

  const pessoas = new Map<string, LinhaPessoa>()
  const frentes = new Map<string, { total: number; pessoas: Set<string> }>()
  const categorias = new Map<string, number>()
  const meses = new Map<string, number>()

  for (const r of registros) {
    const h = Number(r.horas)
    const p = pessoas.get(r.usuarioId) ?? { usuarioId: r.usuarioId, nome: r.nome, total: 0, porCategoria: {}, registros: 0 }
    p.total += h
    p.registros++
    p.porCategoria[r.categoria] = (p.porCategoria[r.categoria] ?? 0) + h
    pessoas.set(r.usuarioId, p)

    const nomeFrente = r.frente ?? "Geral"
    const f = frentes.get(nomeFrente) ?? { total: 0, pessoas: new Set<string>() }
    f.total += h
    f.pessoas.add(r.usuarioId)
    frentes.set(nomeFrente, f)

    somaEm(categorias, r.categoria, h)
    somaEm(meses, r.data.slice(0, 7), h)
  }

  const ordemCategoria = (c: string) => {
    const i = (CATEGORIAS_HORA as readonly string[]).indexOf(c)
    return i === -1 ? CATEGORIAS_HORA.length : i
  }

  return {
    de,
    ate,
    total: registros.reduce((s, r) => s + Number(r.horas), 0),
    pessoas: [...pessoas.values()].sort((a, b) => b.total - a.total || a.nome.localeCompare(b.nome, "pt-BR")),
    porFrente: [...frentes.entries()]
      .map(([frente, f]) => ({ frente, total: f.total, pessoas: f.pessoas.size }))
      .sort((a, b) => b.total - a.total),
    porCategoria: [...categorias.entries()]
      .map(([categoria, total]) => ({ categoria, total }))
      .sort((a, b) => ordemCategoria(a.categoria) - ordemCategoria(b.categoria)),
    porMes: [...meses.entries()].map(([mes, total]) => ({ mes, total })).sort((a, b) => a.mes.localeCompare(b.mes)),
    registros,
  }
}

/** "2026-11" → "nov/2026". */
export function nomeDoMes(mes: string) {
  const NOMES = ["jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez"]
  const [a, m] = mes.split("-").map(Number)
  return `${NOMES[m - 1]}/${a}`
}

/**
 * CSV para Excel e Google Planilhas em português: separador ";", vírgula
 * decimal, data dd/mm/aaaa. Campo com ; " ou quebra de linha vai entre aspas.
 * Quem chama acrescenta o BOM para o Excel ler os acentos.
 */
export function csvDeHoras(registros: RegistroHora[]): string {
  const campo = (v: string) => (/[;"\n\r]/.test(v) ? `"${v.replace(/"/g, '""')}"` : v)
  const data = (d: string) => d.split("-").reverse().join("/")
  const linhas = [
    ["Data", "Membro", "Trilha", "Categoria", "Atividade", "Horas", "Origem"].join(";"),
    ...registros.map((r) =>
      [data(r.data), r.nome, r.frente ?? "Geral", r.categoria, r.atividade, String(Number(r.horas)).replace(".", ","), r.origem]
        .map((v) => campo(String(v)))
        .join(";"),
    ),
  ]
  return linhas.join("\r\n")
}

/**
 * Texto para colar no relatório da atividade de extensão (ProExWeb). Diferente
 * da aba ProEx em Métricas, que estima a carga pela média semanal digitada,
 * aqui o número é o registrado: chamada, lançamento e registro aprovado.
 */
export function textoDoRelatorio(e: {
  rel: Relatorio
  membros: number
  encontros: number
  frente?: string | null
}): string {
  const { rel } = e
  const data = (d: string) => d.split("-").reverse().join("/")
  const pct = (h: number) => (rel.total > 0 ? ` (${Math.round((h / rel.total) * 100)}%)` : "")
  const media = rel.pessoas.length ? formatarHoras(rel.total / rel.pessoas.length) : "0h"
  return [
    `GEAR: Grupo de Extensão em Automação e Robótica · Relatório de horas · ${data(rel.de)} a ${data(rel.ate)}` +
      (e.frente ? ` · Trilha ${e.frente}` : ""),
    "",
    "PARTICIPAÇÃO",
    `Membros com horas registradas: ${rel.pessoas.length} de ${e.membros}`,
    `Carga horária total registrada: ${formatarHoras(rel.total)}`,
    `Carga horária média por participante: ${media}`,
    `Encontros com chamada (reuniões e eventos): ${e.encontros}`,
    "",
    "CARGA HORÁRIA POR TIPO DE ATIVIDADE",
    ...(rel.porCategoria.length ? rel.porCategoria.map((c) => `${c.categoria}: ${formatarHoras(c.total)}${pct(c.total)}`) : ["nenhuma no período"]),
    ...(e.frente
      ? []
      : ["", "CARGA HORÁRIA POR TRILHA", ...rel.porFrente.map((f) => `${f.frente}: ${formatarHoras(f.total)} · ${f.pessoas} participante(s)`)]),
    "",
    "CARGA HORÁRIA POR MÊS",
    ...rel.porMes.map((m) => `${nomeDoMes(m.mes)}: ${formatarHoras(m.total)}`),
    "",
    "Fonte: área de membros do GEAR. Somam a chamada de reuniões e eventos, os lançamentos da gestão e as horas",
    "registradas pelos membros e aprovadas por quem tem cargo. Horas pendentes de aprovação não entram.",
  ].join("\n")
}

/** "YYYY-MM-DD" deslocado em `n` dias, em UTC puro (sem fuso). */
export function maisDiasISO(chave: string, n: number): string {
  const [a, m, d] = chave.split("-").map(Number)
  return new Date(Date.UTC(a, m - 1, d + n)).toISOString().slice(0, 10)
}

/** Início da atividade de extensão registrada na ProEx (01/10/2026 a 31/07/2027). */
export const INICIO_EXTENSAO = "2026-10-01"
export const FIM_EXTENSAO = "2027-07-31"
