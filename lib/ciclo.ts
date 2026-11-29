import { createClientePublico } from "@/lib/supabase/publico"

/** Linha da view ciclo_publico (038): o próximo ciclo ou o que está aberto. */
export type CicloPublico = {
  titulo: string
  inscricoes_de: string
  inscricoes_ate: string
  edital_url: string | null
}

export type FaseDoCiclo = "fechado" | "anunciado" | "aberto"

/** Datas em "YYYY-MM-DD" comparam certo como texto; `hoje` é o dia em Brasília. */
export function faseDoCiclo(ciclo: CicloPublico | null, hoje: string): FaseDoCiclo {
  if (!ciclo || ciclo.inscricoes_ate < hoje) return "fechado"
  return ciclo.inscricoes_de > hoje ? "anunciado" : "aberto"
}

/** Ciclo público atual, ou null sem banco/sem ciclo (cai em "fechado", o seguro). Só no servidor. */
export async function cicloAtual(): Promise<CicloPublico | null> {
  const supabase = createClientePublico()
  if (!supabase) return null
  const { data } = await supabase.from("ciclo_publico").select("*").maybeSingle()
  return (data as CicloPublico | null) ?? null
}
