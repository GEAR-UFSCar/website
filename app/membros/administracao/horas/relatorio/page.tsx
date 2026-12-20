import type { Metadata } from "next"
import Link from "next/link"

import { BaixarCsv, CopiarTexto } from "@/components/horas-membro"
import { ErroDados } from "@/components/erro-dados"
import { BotaoImprimir } from "@/components/membros/botao-imprimir"
import { PageHeader } from "@/components/membros/page-header"
import { Secao } from "@/components/membros/secao"
import { dataDoDia, hojeISO } from "@/lib/datas"
import {
  CATEGORIAS_HORA,
  INICIO_EXTENSAO,
  csvDeHoras,
  formatarHoras,
  maisDiasISO,
  montarRelatorio,
  nomeDoMes,
  textoDoRelatorio,
  type RegistroHora,
} from "@/lib/horas"
import { FRENTES } from "@/lib/administracao"
import { createClient } from "@/lib/supabase/server"
import { botaoEnviar, campoBase, linkNoTexto, paginaMembrosLarga, rotuloBase } from "@/lib/ui"

export const metadata: Metadata = {
  title: "Relatório de horas | GEAR",
  robots: { index: false, follow: false },
}

type Busca = { de?: string; ate?: string; frente?: string }

const DATA = /^\d{4}-\d{2}-\d{2}$/
const valida = (v: string | undefined, padrao: string) => (v && DATA.test(v) ? v : padrao)
const numero = "font-mono text-[11px] tabular-nums"
const th = "py-2 pr-4 font-mono text-[10px] font-normal uppercase tracking-[0.2em] text-muted-foreground"

/**
 * Relatório do período, para a prestação de contas da atividade de extensão e
 * para ver quem está participando. Soma as três origens de hora: chamada de
 * evento (033), lançamento da Gestão (033) e registro próprio aprovado (048).
 * Pendente não entra; o total delas aparece à parte, para ninguém fechar o
 * relatório sem aprovar a fila.
 *
 * Com `frente`, o recorte é da trilha: só horas marcadas nela (reunião geral e
 * lançamento da Gestão, que não têm trilha, ficam de fora) e só os membros dela
 * na conta de quem ficou sem horas.
 */
export default async function RelatorioHorasPage({ searchParams }: { searchParams: Promise<Busca> }) {
  const params = await searchParams
  const hoje = hojeISO()
  let de = valida(params.de, INICIO_EXTENSAO)
  let ate = valida(params.ate, hoje)
  if (de > ate) [de, ate] = [ate, de]
  const frente = (FRENTES as readonly string[]).includes(params.frente ?? "") ? (params.frente as string) : null
  const comFiltro = (base: string) => `${base}${frente ? `&frente=${encodeURIComponent(frente)}` : ""}`

  const supabase = await createClient()
  const [pessoasR, chamadasR, lancadasR, declaradasR, pendentesR] = await Promise.all([
    supabase.from("perfis").select("id, nome_completo, frente, cargo").eq("aprovado", true).order("nome_completo"),
    supabase
      .from("eventos_chamada")
      .select("usuario_id, dia, horas, atividade, evento:eventos(frente_vinculada)")
      .gte("dia", de)
      .lte("dia", ate),
    supabase.from("horas_lancadas").select("usuario_id, data, horas, descricao, categoria").gte("data", de).lte("data", ate),
    supabase
      .from("horas_declaradas")
      .select("usuario_id, data, horas, atividade, categoria, frente")
      .eq("status", "Aprovada")
      .gte("data", de)
      .lte("data", ate),
    supabase.from("horas_declaradas").select("horas").eq("status", "Pendente").gte("data", de).lte("data", ate),
  ])
  const erro = pessoasR.error ?? chamadasR.error ?? lancadasR.error ?? declaradasR.error

  const todasPessoas = (pessoasR.data ?? []) as { id: string; nome_completo: string | null; frente: string | null; cargo: string | null }[]
  const nome = new Map(todasPessoas.map((p) => [p.id, p.nome_completo ?? "sem nome"]))
  const pessoas = frente ? todasPessoas.filter((p) => p.frente === frente) : todasPessoas
  const nomeDe = (id: string) => nome.get(id) ?? "ex-membro"

  type ChamadaBruta = { usuario_id: string; dia: string; horas: number; atividade: string; evento: { frente_vinculada: string | null } | null }
  const chamadas = (chamadasR.data ?? []) as unknown as ChamadaBruta[]
  const registros: RegistroHora[] = [
    ...chamadas.map((c) => ({
      usuarioId: c.usuario_id,
      nome: nomeDe(c.usuario_id),
      data: c.dia,
      horas: Number(c.horas),
      categoria: "Reuniões e eventos",
      frente: c.evento?.frente_vinculada ?? null,
      atividade: c.atividade,
      origem: "Chamada" as const,
    })),
    ...((lancadasR.data ?? []) as { usuario_id: string; data: string; horas: number; descricao: string; categoria: string }[]).map((l) => ({
      usuarioId: l.usuario_id,
      nome: nomeDe(l.usuario_id),
      data: l.data,
      horas: Number(l.horas),
      categoria: l.categoria,
      frente: null,
      atividade: l.descricao,
      origem: "Lançamento da gestão" as const,
    })),
    ...((declaradasR.data ?? []) as { usuario_id: string; data: string; horas: number; atividade: string; categoria: string; frente: string | null }[]).map(
      (d) => ({
        usuarioId: d.usuario_id,
        nome: nomeDe(d.usuario_id),
        data: d.data,
        horas: Number(d.horas),
        categoria: d.categoria,
        frente: d.frente,
        atividade: d.atividade,
        origem: "Registro próprio" as const,
      }),
    ),
  ]

  const doRecorte = frente ? registros.filter((r) => r.frente === frente) : registros
  const rel = montarRelatorio(doRecorte, de, ate)
  const encontros = new Set(
    chamadas.filter((c) => !frente || c.evento?.frente_vinculada === frente).map((c) => `${c.atividade}|${c.dia}`),
  ).size
  const pendente = ((pendentesR.data ?? []) as { horas: number }[]).reduce((s, p) => s + Number(p.horas), 0)
  const comHoras = new Set(rel.pessoas.map((p) => p.usuarioId))
  const semHoras = pessoas.filter((p) => !comHoras.has(p.id))
  const categoriasUsadas = CATEGORIAS_HORA.filter((c) => rel.porCategoria.some((x) => x.categoria === c))
  const frenteDoPerfil = new Map(todasPessoas.map((p) => [p.id, p.frente]))
  const maior = (xs: { total: number }[]) => Math.max(1, ...xs.map((x) => x.total))

  const mesAtual = hoje.slice(0, 8) + "01"
  const atalhos = [
    { rotulo: "Atividade de extensão", de: INICIO_EXTENSAO, ate: hoje },
    { rotulo: "Este mês", de: mesAtual, ate: hoje },
    { rotulo: "Mês passado", de: maisDiasISO(mesAtual, -1).slice(0, 8) + "01", ate: maisDiasISO(mesAtual, -1) },
    { rotulo: "Últimos 30 dias", de: maisDiasISO(hoje, -29), ate: hoje },
  ]

  const barra = (valor: number, max: number) => (
    <span aria-hidden className="block h-1.5 bg-[var(--gear-amber)] print:bg-black" style={{ width: `${Math.max(2, (valor / max) * 100)}%` }} />
  )

  return (
    <section className={paginaMembrosLarga}>
      <PageHeader titulo="Relatório de horas">
        Horas do período por membro, trilha, tipo de atividade e mês. Entram a chamada dos eventos, os lançamentos da
        Gestão e os registros próprios já aprovados.
      </PageHeader>

      {/* Período: formulário GET, o endereço guarda a escolha e pode ser compartilhado. */}
      <form className="nao-imprimir mt-10 flex flex-wrap items-end gap-4 border border-linha p-6" method="get">
        <div>
          <label htmlFor="rel-de" className={rotuloBase}>De</label>
          <input id="rel-de" name="de" type="date" defaultValue={de} className={campoBase} />
        </div>
        <div>
          <label htmlFor="rel-ate" className={rotuloBase}>Até</label>
          <input id="rel-ate" name="ate" type="date" defaultValue={ate} className={campoBase} />
        </div>
        <div>
          <label htmlFor="rel-frente" className={rotuloBase}>Trilha</label>
          <select id="rel-frente" name="frente" defaultValue={frente ?? ""} className={campoBase}>
            <option value="" className="bg-[var(--gear-ink)]">Toda a entidade</option>
            {FRENTES.map((f) => <option key={f} value={f} className="bg-[var(--gear-ink)]">{f}</option>)}
          </select>
        </div>
        <button type="submit" className={botaoEnviar}>Ver período</button>
        <p className="w-full font-mono text-[10px] uppercase tracking-[0.15em] text-muted-foreground">
          {atalhos.map((a, i) => (
            <span key={a.rotulo}>
              {i > 0 && " · "}
              <Link href={comFiltro(`?de=${a.de}&ate=${a.ate}`)} className={linkNoTexto}>{a.rotulo}</Link>
            </span>
          ))}
        </p>
      </form>

      {erro ? (
        <ErroDados titulo="RELATÓRIO INDISPONÍVEL" erro={erro} className="mt-10 max-w-2xl">
          Se o erro fala em <code>categoria</code> ou <code>horas_declaradas</code>, falta rodar{" "}
          <code>supabase/048_horas_declaradas.sql</code>.
        </ErroDados>
      ) : (
        <article className="mt-10">
          <div className="flex flex-wrap items-start justify-between gap-4">
            <div>
              <p className="font-mono text-[10px] uppercase tracking-[0.3em] text-[var(--gear-amber)]">
                GEAR · Grupo de Extensão em Automação e Robótica · UFSCar Sorocaba
              </p>
              <h2 className="mt-3 font-sans text-2xl font-normal">
                {dataDoDia(de)} a {dataDoDia(ate)}
                {frente && <span className="text-muted-foreground"> · Trilha {frente}</span>}
              </h2>
            </div>
            <div className="nao-imprimir flex flex-wrap gap-3">
              <BotaoImprimir rotulo="Imprimir / PDF" />
              <BaixarCsv
                conteudo={csvDeHoras(rel.registros)}
                arquivo={`horas-gear-${frente ? `${frente.toLowerCase()}-` : ""}${de}-a-${ate}.csv`}
              />
            </div>
          </div>

          <dl className="mt-8 grid grid-cols-2 gap-px border border-linha bg-linha md:grid-cols-4">
            {[
              { rotulo: "Horas no período", valor: formatarHoras(rel.total) },
              { rotulo: "Membros com horas", valor: `${rel.pessoas.length} de ${pessoas.length}` },
              { rotulo: "Encontros com chamada", valor: String(encontros) },
              { rotulo: "Média por membro ativo", valor: rel.pessoas.length ? formatarHoras(rel.total / rel.pessoas.length) : "—" },
            ].map((n) => (
              <div key={n.rotulo} className="bg-background p-5">
                <dt className="font-mono text-[10px] uppercase tracking-[0.2em] text-muted-foreground">{n.rotulo}</dt>
                <dd className="mt-2 font-sans text-3xl font-light tabular-nums">{n.valor}</dd>
              </div>
            ))}
          </dl>
          {pendente > 0 && (
            <p className="mt-4 font-sans text-sm text-[var(--gear-amber)]">
              {formatarHoras(pendente)} registradas no período ainda esperam aprovação e não estão nos números.{" "}
              <Link href="/membros/administracao/horas" className="nao-imprimir underline">Aprovar</Link>
            </p>
          )}

          <Secao titulo="Por membro">
            {rel.pessoas.length === 0 ? (
              <p className="font-sans text-sm font-light text-muted-foreground">Nenhuma hora no período.</p>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full min-w-[40rem] border-collapse text-left">
                  <thead>
                    <tr className="border-b border-linha-forte">
                      <th scope="col" className={th}>Membro</th>
                      <th scope="col" className={th}>Trilha</th>
                      {categoriasUsadas.map((c) => <th key={c} scope="col" className={th}>{c}</th>)}
                      <th scope="col" className={th}>Total</th>
                    </tr>
                  </thead>
                  <tbody>
                    {rel.pessoas.map((p) => (
                      <tr key={p.usuarioId} className="border-b border-linha">
                        <td className="py-2 pr-4 font-sans text-sm">
                          {p.nome}
                          <Link
                            href={`/membros/administracao/horas/declaracao/${p.usuarioId}?de=${de}&ate=${ate}`}
                            className="nao-imprimir ml-3 font-mono text-[10px] uppercase tracking-[0.15em] text-[var(--gear-amber)] hover:underline"
                          >
                            Declaração
                          </Link>
                        </td>
                        <td className="py-2 pr-4 font-mono text-[11px] text-muted-foreground">{frenteDoPerfil.get(p.usuarioId) ?? "—"}</td>
                        {categoriasUsadas.map((c) => (
                          <td key={c} className={`py-2 pr-4 ${numero} text-muted-foreground`}>
                            {p.porCategoria[c] ? formatarHoras(p.porCategoria[c]) : "—"}
                          </td>
                        ))}
                        <td className={`py-2 pr-4 ${numero}`}>{formatarHoras(p.total)}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </Secao>

          <div className="grid grid-cols-1 gap-x-10 lg:grid-cols-3">
            <Secao titulo="Por trilha">
              <ul className="space-y-3">
                {rel.porFrente.map((f) => (
                  <li key={f.frente}>
                    <div className="flex justify-between font-sans text-sm">
                      <span>{f.frente} <span className="font-mono text-[10px] text-muted-foreground">· {f.pessoas} pessoa(s)</span></span>
                      <span className={numero}>{formatarHoras(f.total)}</span>
                    </div>
                    {barra(f.total, maior(rel.porFrente))}
                  </li>
                ))}
              </ul>
            </Secao>
            <Secao titulo="Por tipo">
              <ul className="space-y-3">
                {rel.porCategoria.map((c) => (
                  <li key={c.categoria}>
                    <div className="flex justify-between font-sans text-sm">
                      <span>{c.categoria}</span>
                      <span className={numero}>{formatarHoras(c.total)}</span>
                    </div>
                    {barra(c.total, maior(rel.porCategoria))}
                  </li>
                ))}
              </ul>
            </Secao>
            <Secao titulo="Por mês">
              <ul className="space-y-3">
                {rel.porMes.map((m) => (
                  <li key={m.mes}>
                    <div className="flex justify-between font-sans text-sm">
                      <span>{nomeDoMes(m.mes)}</span>
                      <span className={numero}>{formatarHoras(m.total)}</span>
                    </div>
                    {barra(m.total, maior(rel.porMes))}
                  </li>
                ))}
              </ul>
            </Secao>
          </div>

          {semHoras.length > 0 && (
            <Secao titulo={`Sem horas no período (${semHoras.length})`}>
              <p className="mb-3 max-w-[70ch] font-sans text-sm font-light text-muted-foreground">
                Membros aprovados sem nenhuma hora entre as duas datas. Antes de concluir que a pessoa está parada, veja
                se ela tem registro esperando aprovação ou se faltou fazer a chamada de alguma reunião.
              </p>
              <p className="font-sans text-sm">
                {semHoras.map((p) => `${p.nome_completo ?? "sem nome"}${p.frente ? ` (${p.frente})` : ""}`).join(" · ")}
              </p>
            </Secao>
          )}

          <Secao titulo="Texto para o relatório da ProEx">
            <p className="nao-imprimir mb-4 max-w-[70ch] font-sans text-sm font-light text-muted-foreground">
              Os números acima em texto corrido, para colar no relatório da atividade de extensão. Ao contrário da aba
              ProEx em Métricas, que estima a carga pela média semanal, aqui é o que foi registrado.
            </p>
            <CopiarTexto texto={textoDoRelatorio({ rel, membros: pessoas.length, encontros, frente })} />
          </Secao>

          <Secao titulo={`Atividades (${rel.registros.length})`}>
            {rel.registros.length === 0 ? (
              <p className="font-sans text-sm font-light text-muted-foreground">Nada no período.</p>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full min-w-[44rem] border-collapse text-left">
                  <thead>
                    <tr className="border-b border-linha-forte">
                      {["Data", "Membro", "Atividade", "Tipo", "Horas"].map((h) => <th key={h} scope="col" className={th}>{h}</th>)}
                    </tr>
                  </thead>
                  <tbody>
                    {rel.registros.map((r, i) => (
                      <tr key={i} className="border-b border-linha align-top">
                        <td className={`py-2 pr-4 whitespace-nowrap ${numero}`}>{dataDoDia(r.data)}</td>
                        <td className="py-2 pr-4 font-sans text-sm whitespace-nowrap">{r.nome}</td>
                        <td className="py-2 pr-4 font-sans text-sm font-light">{r.atividade}</td>
                        <td className="py-2 pr-4 font-mono text-[11px] text-muted-foreground">{r.categoria}</td>
                        <td className={`py-2 ${numero}`}>{formatarHoras(r.horas)}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </Secao>

          <p className="mt-12 font-mono text-[10px] text-muted-foreground">
            Gerado pela área de membros em {dataDoDia(hoje)}. Horas pendentes de aprovação não entram.
          </p>
        </article>
      )}
    </section>
  )
}
