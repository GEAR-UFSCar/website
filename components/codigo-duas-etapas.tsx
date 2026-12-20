"use client"

import { useState } from "react"
import type React from "react"
import { useRouter } from "next/navigation"

import { createClient } from "@/lib/supabase/client"
import { botaoPrimario, campoGrande, rotuloBase } from "@/lib/ui"

/**
 * Segunda etapa do login: o código de 6 dígitos do app de autenticação. Só
 * aparece para quem ativou a verificação (o proxy manda para cá quem tem fator
 * confirmado e ainda está em aal1). Confirmado o código, a sessão vira aal2.
 */
export function CodigoDuasEtapas({ proximo }: { proximo: string }) {
  const router = useRouter()
  const [codigo, setCodigo] = useState("")
  const [erro, setErro] = useState<string | null>(null)
  const [carregando, setCarregando] = useState(false)

  const enviar = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault()
    setErro(null)
    setCarregando(true)
    const supabase = createClient()
    const { data, error } = await supabase.auth.mfa.listFactors()
    const fator = data?.totp.find((f) => f.status === "verified")
    if (error || !fator) {
      // sem fator confirmado não há o que pedir: segue
      router.refresh()
      router.push(proximo)
      return
    }
    const { error: erroCodigo } = await supabase.auth.mfa.challengeAndVerify({ factorId: fator.id, code: codigo.trim() })
    if (erroCodigo) {
      setErro("Código inválido ou vencido. Use o código que está na tela agora; se continuar falhando, confira se o relógio do celular está certo.")
      setCodigo("")
      setCarregando(false)
      return
    }
    router.refresh()
    router.push(proximo)
  }

  const sair = async () => {
    await createClient().auth.signOut()
    router.refresh()
    router.push("/entrar")
  }

  return (
    <form onSubmit={enviar} className="mt-12 space-y-6">
      <div>
        <label htmlFor="codigo-2fa" className={rotuloBase}>Código do app de autenticação</label>
        <input
          id="codigo-2fa"
          inputMode="numeric"
          autoComplete="one-time-code"
          pattern="[0-9]{6}"
          maxLength={6}
          required
          autoFocus
          value={codigo}
          onChange={(e) => setCodigo(e.target.value.replace(/\D/g, ""))}
          className={`${campoGrande} tracking-[0.5em] tabular-nums`}
        />
      </div>
      {erro && <p role="alert" className="font-mono text-[11px] leading-relaxed text-[var(--gear-amber)]">{erro}</p>}
      <button type="submit" disabled={carregando || codigo.length !== 6} className={`w-full ${botaoPrimario}`}>
        {carregando ? "Conferindo…" : "Entrar"}
      </button>
      <button type="button" onClick={sair} className="w-full font-mono text-[10px] uppercase tracking-[0.2em] text-muted-foreground hover:text-foreground">
        Sair e entrar com outra conta
      </button>
    </form>
  )
}
