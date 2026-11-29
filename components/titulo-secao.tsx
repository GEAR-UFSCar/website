import type { ReactNode } from "react"

/*
 * Título de seção da home: índice em mono + título em caixa alta e peso médio.
 * Antes todo título era o mesmo itálico light ("O que é o GEAR", "O que existe
 * hoje"...), a assinatura do template. O índice expõe a ordem da página, que é
 * parte da linguagem brutalista; o itálico fica reservado às chamadas.
 */
export function TituloSecao({ indice, children }: { indice: string; children: ReactNode }) {
  return (
    <h2 className="flex items-baseline gap-4 font-sans text-3xl font-medium uppercase tracking-tight md:text-5xl">
      <span className="font-mono text-xs tracking-[0.2em] text-[var(--gear-amber)] md:text-sm">[{indice}]</span>
      <span className="text-balance">{children}</span>
    </h2>
  )
}
