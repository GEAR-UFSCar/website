import type { Metadata } from "next"
import Link from "next/link"
import { notFound } from "next/navigation"

import { BotaoImprimir } from "@/components/membros/botao-imprimir"
import { dataDoDia, hojeISO } from "@/lib/datas"
import {
  INICIO_EXTENSAO,
  formatarHoras,
  linhasDeHoras,
  somarHoras,
  type Chamada,
  type HoraDeclarada,
  type HoraLancada,
} from "@/lib/horas"
import { createClient } from "@/lib/supabase/server"
import { paginaMembros } from "@/lib/ui"

export const metadata: Metadata = {
  title: "Declaração de horas | GEAR",
  robots: { index: false, follow: false },
}

const DATA = /^\d{4}-\d{2}-\d{2}$/

/** Número de registro estável: período + começo do id da pessoa. Reemitir o mesmo período dá o mesmo número. */
const numeroDaDeclaracao = (id: string, de: string, ate: string) =>
  `GEAR-HR-${de.replaceAll("-", "")}-${ate.replaceAll("-", "")}-${id.slice(0, 6).toUpperCase()}`

/**
 * Declaração de horas de um membro num período, emitida pela Gestão. É a
 * mesma soma de Minhas horas (chamada, lançamento e registro aprovado),
 * recortada pelas datas. O layout de administração já exige cargo, e a RLS
 * das três tabelas só entrega horas alheias a quem tem cargo.
 */
export default async function DeclaracaoPage({
  params,
  searchParams,
}: {
  params: Promise<{ id: string }>
  searchParams: Promise<{ de?: string; ate?: string }>
}) {
  const { id } = await params
  const busca = await searchParams
  const hoje = hojeISO()
  let de = busca.de && DATA.test(busca.de) ? busca.de : INICIO_EXTENSAO
  let ate = busca.ate && DATA.test(busca.ate) ? busca.ate : hoje
  if (de > ate) [de, ate] = [ate, de]

  const supabase = await createClient()
  const { data: pessoa } = await supabase.from("perfis").select("nome_completo, curso, frente").eq("id", id).maybeSingle()
  if (!pessoa) notFound()

  const [chamadas, lancadas, declaradas] = await Promise.all([
    supabase.from("eventos_chamada").select("id, dia, horas, atividade").eq("usuario_id", id).gte("dia", de).lte("dia", ate),
    supabase.from("horas_lancadas").select("id, data, horas, descricao").eq("usuario_id", id).gte("data", de).lte("data", ate),
    supabase
      .from("horas_declaradas")
      .select("id, data, horas, atividade")
      .eq("usuario_id", id)
      .eq("status", "Aprovada")
      .gte("data", de)
      .lte("data", ate),
  ])
  const linhas = linhasDeHoras(
    (chamadas.data ?? []) as unknown as Chamada[],
    (lancadas.data ?? []) as unknown as HoraLancada[],
    (declaradas.data ?? []) as unknown as HoraDeclarada[],
  ).reverse() // em papel, a ordem do tempo
  const total = somarHoras(linhas)

  return (
    <section className={paginaMembros}>
      <div className="nao-imprimir flex flex-wrap items-center justify-between gap-4">
        <Link
          href={`/membros/administracao/horas/relatorio?de=${de}&ate=${ate}`}
          className="font-mono text-[10px] uppercase tracking-[0.2em] text-muted-foreground hover:text-foreground"
        >
          ← Relatório de horas
        </Link>
        <BotaoImprimir rotulo="Imprimir / PDF" />
      </div>

      <article className="mt-10 border border-linha p-8 md:p-14 print:border-0 print:p-0">
        <p className="font-mono text-[10px] uppercase tracking-[0.3em] text-[var(--gear-amber)]">
          GEAR · Grupo de Extensão em Automação e Robótica · UFSCar Sorocaba
        </p>
        <h1 className="mt-6 font-sans text-4xl font-light">Declaração de horas</h1>

        <p className="mt-8 max-w-[70ch] font-sans text-lg font-light leading-relaxed">
          Declaramos que <strong className="font-normal">{pessoa.nome_completo ?? "—"}</strong>
          {pessoa.curso && `, estudante de ${pessoa.curso}`}, RA ____________, membro do GEAR
          {pessoa.frente && ` na trilha ${pessoa.frente}`}, cumpriu{" "}
          <strong className="font-normal">{formatarHoras(total)}</strong> em atividades de extensão do grupo entre{" "}
          {dataDoDia(de)} e {dataDoDia(ate)}, conforme a relação abaixo.
        </p>

        {linhas.length === 0 ? (
          <p className="mt-8 font-sans text-sm text-muted-foreground">Nenhuma hora registrada e aprovada no período.</p>
        ) : (
          <table className="mt-8 w-full border-collapse text-left">
            <thead>
              <tr className="border-b border-linha-forte">
                {["Data", "Atividade", "Horas"].map((h) => (
                  <th key={h} scope="col" className="py-2 pr-4 font-mono text-[10px] font-normal uppercase tracking-[0.2em] text-muted-foreground">
                    {h}
                  </th>
                ))}
              </tr>
            </thead>
            <tbody>
              {linhas.map((l) => (
                <tr key={l.chave} className="border-b border-linha align-top">
                  <td className="py-2 pr-4 whitespace-nowrap font-mono text-[11px]">{dataDoDia(l.data)}</td>
                  <td className="py-2 pr-4 font-sans text-sm">{l.descricao}</td>
                  <td className="py-2 font-mono text-[11px] tabular-nums">{formatarHoras(l.horas)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        )}

        <div className="mt-20 grid gap-12 sm:grid-cols-2">
          <p className="border-t border-foreground pt-2 font-sans text-sm">Professor(a) orientador(a)</p>
          <p className="border-t border-foreground pt-2 font-sans text-sm">Presidente do GEAR</p>
        </div>

        <p className="mt-12 font-mono text-[10px] text-muted-foreground">
          Registro {numeroDaDeclaracao(id, de, ate)} · emitida em {dataDoDia(hoje)} pela área de membros, a partir das
          horas registradas e aprovadas. Vale com as assinaturas acima.
        </p>
      </article>
    </section>
  )
}
