import { createClientePublico } from "@/lib/supabase/publico"
import type { CicloPublico } from "@/lib/ciclo"

/*
 * Fora de lib/ciclo.ts de propósito: aquele arquivo é regra pura, importada
 * pelos testes em Node sem o alias "@/". Esta busca no banco é só do servidor.
 */
/** Ciclo público atual, ou null sem banco/sem ciclo (cai em "fechado", o seguro). */
export async function cicloAtual(): Promise<CicloPublico | null> {
  const supabase = createClientePublico()
  if (!supabase) return null
  const { data } = await supabase.from("ciclo_publico").select("*").maybeSingle()
  return (data as CicloPublico | null) ?? null
}
