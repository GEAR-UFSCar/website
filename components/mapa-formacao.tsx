import Link from "next/link"

import type { ItemDoMapa, mapaDaFormacao, SituacaoNoMapa } from "@/lib/academia"

const rotulo = "font-mono text-[10px] uppercase tracking-[0.25em] text-muted-foreground"

/** O que cada camada da formação é, em uma linha (Regimento: Fundamental → Principal → Avançada). */
const SOBRE: Record<string, string> = {
  Fundamental: "Todo membro, do zero. Fecha com o Projeto de Validação.",
  Principal: "Depois da validação, escolhidas conforme a trilha.",
  Avançada: "Aprofundamento, competição de alto nível e pesquisa.",
}

const MARCA: Record<SituacaoNoMapa, { simbolo: string; cor: string; leitura: string }> = {
  aprovada: { simbolo: "✓", cor: "text-[var(--gear-amber)]", leitura: "comprovada" },
  "em-revisao": { simbolo: "◆", cor: "text-[var(--gear-amber)]", leitura: "comprovação em revisão" },
  estudando: { simbolo: "●", cor: "text-foreground", leitura: "estudando" },
  nova: { simbolo: "○", cor: "text-muted-foreground", leitura: "não começada" },
}

type Props = {
  mapa: ReturnType<typeof mapaDaFormacao>
  /** Esconde o cartão de próximo passo quando a página já mostra "continuar de onde parou". */
  mostrarProxima: boolean
}

/**
 * Mapa da formação (051): as competências com código em três colunas, na
 * ordem do currículo, com a situação de quem vê. É a resposta a "o que eu
 * estudo agora?" sem precisar de filtro. O catálogo com filtros continua
 * abaixo, para quem quer procurar.
 */
export function MapaFormacao({ mapa, mostrarProxima }: Props) {
  if (mapa.total === 0) return null

  return (
    <section aria-labelledby="mapa-titulo" className="mt-10">
      <div className="flex flex-wrap items-baseline justify-between gap-2">
        <h2 id="mapa-titulo" className="font-sans text-xl">Mapa da formação</h2>
        <p className={rotulo}>
          {mapa.aprovadas} de {mapa.total} competências comprovadas
        </p>
      </div>

      {mostrarProxima && mapa.proxima && (
        <Link
          href={`/membros/aprendizagem/${mapa.proxima.id}`}
          className="mt-4 flex flex-wrap items-center justify-between gap-3 border border-[var(--gear-amber)] p-4 transition-colors hover:bg-[var(--gear-navy)]"
        >
          <span>
            <span className={rotulo}>{mapa.aprovadas === 0 ? "Comece por aqui" : "Próximo passo recomendado"}</span>
            <span className="mt-1 block font-sans text-base">
              {mapa.proxima.codigo} · {mapa.proxima.titulo}
            </span>
          </span>
          <span className="font-mono text-[11px] uppercase tracking-[0.2em] text-[var(--gear-amber)]">Abrir →</span>
        </Link>
      )}

      <div className="mt-6 grid gap-px border border-linha bg-linha md:grid-cols-3">
        {mapa.colunas.map((coluna, i) => (
          <div key={coluna.nivel} className="bg-[var(--gear-ink)] p-4">
            <p className="font-mono text-[11px] uppercase tracking-[0.2em] text-[var(--gear-amber)]">
              {String(i + 1).padStart(2, "0")} · {coluna.nivel}
            </p>
            <p className="mt-1 font-sans text-xs font-light text-muted-foreground">{SOBRE[coluna.nivel]}</p>
            {coluna.itens.length === 0 ? (
              <p className="mt-4 font-sans text-sm font-light text-muted-foreground">Ainda sem competências.</p>
            ) : (
              <ol className="mt-4 flex flex-col gap-1">
                {coluna.itens.map((item) => (
                  <Linha key={item.id} item={item} />
                ))}
              </ol>
            )}
          </div>
        ))}
      </div>

      <p className="mt-3 font-sans text-xs font-light text-muted-foreground">
        ○ não começada · ● estudando · ◆ em revisão · ✓ comprovada. A ordem é uma recomendação: você pode estudar
        qualquer competência, e o aviso &quot;antes&quot; só indica o que costuma ajudar.
      </p>
    </section>
  )
}

function Linha({ item }: { item: ItemDoMapa }) {
  const marca = MARCA[item.situacao]
  return (
    <li>
      <Link
        href={`/membros/aprendizagem/${item.id}`}
        className="group flex min-h-11 items-start gap-3 px-2 py-2 transition-colors hover:bg-[var(--gear-navy)] focus-visible:bg-[var(--gear-navy)]"
      >
        <span aria-hidden className={`mt-0.5 w-3 font-mono text-xs ${marca.cor}`}>{marca.simbolo}</span>
        <span className="min-w-0 flex-1">
          <span className="block font-sans text-sm group-hover:text-[var(--gear-amber)]">
            <span className="font-mono text-[11px] text-muted-foreground">{item.codigo}</span> {item.titulo}
          </span>
          {item.pct > 0 && item.pct < 100 && (
            <span className="mt-1 block h-0.5 bg-linha" aria-hidden>
              <span className="block h-0.5 bg-[var(--gear-amber)]" style={{ width: `${item.pct}%` }} />
            </span>
          )}
          {item.falta && item.situacao === "nova" && (
            <span className="mt-0.5 block font-mono text-[10px] text-muted-foreground">antes: {item.falta}</span>
          )}
          <span className="sr-only">
            {" "}({marca.leitura}{item.pct > 0 && item.pct < 100 ? `, ${item.pct}% das lições` : ""})
          </span>
        </span>
      </Link>
    </li>
  )
}
