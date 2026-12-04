import type { Metadata } from "next"
import Link from "next/link"

import { BotaoApagar } from "@/components/membros/botao-apagar"
import { BotaoImprimir } from "@/components/membros/botao-imprimir"
import { Pilula } from "@/components/membros/pilula"
import { Recolhivel } from "@/components/membros/recolhivel"
import { Secao } from "@/components/membros/secao"
import { RegistrarHorasForm } from "@/components/horas-membro"
import { ErroDados } from "@/components/erro-dados"
import { EstadoVazio } from "@/components/membros/estado-vazio"
import { PageHeader } from "@/components/membros/page-header"
import { dataDoDia, hojeISO } from "@/lib/datas"
import { formatarHoras, linhasDeHoras, maisDiasISO, somarHoras, type Chamada, type HoraDeclarada, type HoraLancada } from "@/lib/horas"
import { createClient } from "@/lib/supabase/server"
import { exigirMembroAprovado } from "@/lib/supabase/sessao"
import { paginaMembros } from "@/lib/ui"

export const metadata: Metadata = {
  title: "Minhas horas | GEAR",
  robots: { index: false, follow: false },
}

type Declarada = HoraDeclarada & { categoria: string; status: "Pendente" | "Aprovada" | "Recusada"; motivo: string | null }

/**
 * Horas de extensão de quem está logado: presença em evento e lançamento da
 * Gestão (033), mais o que a própria pessoa registrou e foi aprovado (048). A
 * declaração sai pelo diálogo de impressão; ela é um extrato, e só vale com a
 * assinatura da Presidência.
 */
export default async function HorasPage() {
  const { user, perfil } = await exigirMembroAprovado()

  const supabase = await createClient()
  const hoje = hojeISO()
  const [chamadas, lancadas, declaradasR, tarefasR] = await Promise.all([
    supabase.from("eventos_chamada").select("id, dia, horas, atividade").eq("usuario_id", user.id),
    supabase.from("horas_lancadas").select("id, data, horas, descricao").eq("usuario_id", user.id),
    supabase
      .from("horas_declaradas")
      .select("id, data, horas, atividade, categoria, status, motivo")
      .eq("usuario_id", user.id)
      .order("data", { ascending: false }),
    // para ligar a hora à tarefa: as minhas, as mais recentes primeiro
    supabase
      .from("sprint_tarefas")
      .select("id, titulo")
      .eq("responsavel_id", user.id)
      .order("created_at", { ascending: false })
      .limit(30),
  ])
  const erro = chamadas.error ?? lancadas.error
  // sem a 048 a tabela não existe: o extrato continua, só o registro próprio some
  const semRegistroProprio = Boolean(declaradasR.error)
  const declaradas = (declaradasR.data ?? []) as unknown as Declarada[]
  const aprovadas = declaradas.filter((d) => d.status === "Aprovada")
  const pendentes = declaradas.filter((d) => d.status === "Pendente")
  const recusadas = declaradas.filter((d) => d.status === "Recusada")
  const linhas = linhasDeHoras(
    (chamadas.data ?? []) as unknown as Chamada[],
    (lancadas.data ?? []) as unknown as HoraLancada[],
    aprovadas,
  )
  const total = somarHoras(linhas)
  const aguardando = somarHoras(pendentes)

  return (
    <section className={paginaMembros}>
      <PageHeader titulo="Minhas horas">
        Registre aqui o que você fez fora das reuniões: montar, programar, estudar, oficina. Cada registro conta no
        total depois que alguém com cargo aprova. Reuniões e eventos entram pela chamada, não precisa registrar.
      </PageHeader>

      {/* Tudo daqui até o extrato é de tela: "Gerar declaração" imprime só o extrato. */}
      <div className="nao-imprimir">
      {semRegistroProprio ? (
        <ErroDados titulo="REGISTRO DE HORAS INDISPONÍVEL" erro={declaradasR.error!} className="mt-10 max-w-2xl">
          Falta rodar <code>supabase/048_horas_declaradas.sql</code>.
        </ErroDados>
      ) : (
        <Recolhivel rotulo="Registrar horas" aberto={declaradas.length === 0} className="mt-10">
          <RegistrarHorasForm
            tarefas={(tarefasR.data ?? []) as { id: string; titulo: string }[]}
            hoje={hoje}
            minimo={maisDiasISO(hoje, -90)}
          />
        </Recolhivel>
      )}

      {(pendentes.length > 0 || recusadas.length > 0) && (
        <Secao titulo={pendentes.length ? `Aguardando aprovação (${formatarHoras(aguardando)})` : "Recusadas"}>
          <ul className="border border-linha">
            {[...pendentes, ...recusadas].map((d) => (
              <li key={d.id} className="flex flex-wrap items-center gap-x-4 gap-y-2 border-b border-linha px-5 py-3 last:border-b-0">
                <span className="font-mono text-[11px] text-muted-foreground">{dataDoDia(d.data)}</span>
                <span className="flex-1 font-sans text-sm">
                  {d.atividade}
                  <span className="ml-2 font-mono text-[10px] uppercase tracking-[0.15em] text-muted-foreground">{d.categoria}</span>
                  {d.motivo && <span className="mt-1 block font-sans text-sm text-[var(--gear-amber)]">Recusada: {d.motivo}</span>}
                </span>
                <span className="font-mono text-[11px] tabular-nums">{formatarHoras(Number(d.horas))}</span>
                <Pilula tom={d.status === "Recusada" ? "alerta" : "neutro"}>{d.status}</Pilula>
                {d.status === "Pendente" && (
                  <BotaoApagar tabela="horas_declaradas" id={d.id} descricao={`${formatarHoras(Number(d.horas))} em ${dataDoDia(d.data)}`} />
                )}
              </li>
            ))}
          </ul>
          {recusadas.length > 0 && (
            <p className="mt-3 font-sans text-sm font-light text-muted-foreground">
              Registro recusado fica aqui como histórico. Corrija registrando de novo, com o que faltou.
            </p>
          )}
        </Secao>
      )}
      </div>

      {erro ? (
        <ErroDados titulo="HORAS INDISPONÍVEIS" erro={erro} className="mt-10 max-w-2xl">
          Falta rodar <code>supabase/033_tarefas_horas_caixa_selecao.sql</code> ou a{" "}
          <code>supabase/034_horas_sobrevivem_ao_evento.sql</code>.
        </ErroDados>
      ) : linhas.length === 0 ? (
        <div className="mt-10">
          <EstadoVazio>Nenhuma hora aprovada ainda.</EstadoVazio>
        </div>
      ) : (
        <>
          <div className="mt-10 flex flex-wrap items-center justify-between gap-4">
            <p className="font-sans text-5xl font-light tabular-nums">{formatarHoras(total)}</p>
            <BotaoImprimir rotulo="Gerar declaração" />
          </div>

          {/* A declaração é o próprio extrato com cabeçalho e linha de assinatura. */}
          <article className="mt-10 border border-linha p-6 md:p-10 print:border-0 print:p-0">
            <p className="font-mono text-[10px] uppercase tracking-[0.3em] text-[var(--gear-amber)]">
              GEAR · Grupo de Extensão em Automação e Robótica · UFSCar Sorocaba
            </p>
            <h2 className="mt-4 font-sans text-2xl font-normal">Extrato de horas de extensão</h2>
            <p className="mt-4 max-w-[70ch] font-sans text-sm font-light leading-relaxed">
              {perfil?.nome_completo}
              {perfil?.curso && `, ${perfil.curso}`}, registra {formatarHoras(total)} em atividades do GEAR,
              conforme a relação abaixo, emitida em {dataDoDia(hoje)}.
            </p>

            <table className="mt-8 w-full border-collapse text-left">
              <thead>
                <tr className="border-b border-linha-forte">
                  {["Data", "Atividade", "Origem", "Horas"].map((h) => (
                    <th key={h} scope="col" className="py-2 pr-4 font-mono text-[10px] font-normal uppercase tracking-[0.2em] text-muted-foreground">
                      {h}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {linhas.map((l) => (
                  <tr key={l.chave} className="border-b border-linha">
                    <td className="py-2 pr-4 font-mono text-[11px] whitespace-nowrap">{dataDoDia(l.data)}</td>
                    <td className="py-2 pr-4 font-sans text-sm">
                      {l.descricao}
                      {l.origem === "Evento" && (
                        <Link
                          href={`/membros/horas/certificado/${l.chave}`}
                          className="nao-imprimir ml-3 font-mono text-[10px] uppercase tracking-[0.15em] text-[var(--gear-amber)] hover:underline"
                        >
                          Certificado
                        </Link>
                      )}
                    </td>
                    <td className="py-2 pr-4 font-mono text-[11px] text-muted-foreground">{l.origem}</td>
                    <td className="py-2 font-mono text-[11px] tabular-nums">{formatarHoras(l.horas)}</td>
                  </tr>
                ))}
              </tbody>
            </table>

            <p className="mt-16 max-w-xs border-t border-foreground pt-2 font-sans text-sm">Presidência do GEAR</p>
            <p className="mt-2 font-mono text-[10px] text-muted-foreground">
              Gerado pela área de membros. Vale como declaração com a assinatura acima.
            </p>
          </article>
        </>
      )}
    </section>
  )
}
