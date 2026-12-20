"use client"

import { useEffect, useState } from "react"
import type React from "react"
import { useRouter } from "next/navigation"

import { createClient } from "@/lib/supabase/client"
import { botaoEnviar, botaoSecundario, campoBase, rotuloBase } from "@/lib/ui"

type Fator = { id: string; status: string; created_at: string; factor_type: string }
type Cadastro = { id: string; qr: string; segredo: string }

/** O SVG do QR pode vir pronto como data URL ou cru, conforme a versão do Supabase. */
const comoImagem = (qr: string) => (qr.startsWith("data:") ? qr : `data:image/svg+xml;utf-8,${encodeURIComponent(qr)}`)

/**
 * Ativar e desativar a verificação em duas etapas (TOTP: Google Authenticator,
 * Microsoft Authenticator, 1Password, Authy…). O que torna obrigatório o
 * código no login é o próprio Supabase mais o banco (050), não esta tela.
 */
export function DuasEtapas() {
  const router = useRouter()
  const [fatores, setFatores] = useState<Fator[] | null>(null)
  const [cadastro, setCadastro] = useState<Cadastro | null>(null)
  const [codigo, setCodigo] = useState("")
  const [msg, setMsg] = useState<string | null>(null)
  const [ocupado, setOcupado] = useState(false)
  const [confirmandoDesligar, setConfirmandoDesligar] = useState(false)
  const [versao, setVersao] = useState(0)

  useEffect(() => {
    let vivo = true
    createClient()
      .auth.mfa.listFactors()
      .then(({ data }) => {
        if (vivo) setFatores(((data?.all ?? []) as Fator[]).filter((f) => f.factor_type === "totp"))
      })
    return () => {
      vivo = false
    }
  }, [versao])

  const ativo = fatores?.find((f) => f.status === "verified")

  const comecar = async () => {
    setMsg(null)
    setOcupado(true)
    const supabase = createClient()
    // tentativa anterior abandonada no meio: limpa antes de começar outra
    for (const f of fatores?.filter((x) => x.status !== "verified") ?? []) {
      await supabase.auth.mfa.unenroll({ factorId: f.id })
    }
    const { data, error } = await supabase.auth.mfa.enroll({ factorType: "totp", friendlyName: `GEAR ${Date.now()}` })
    setOcupado(false)
    if (error || !data) return setMsg("Não deu para começar agora. Recarregue a página e tente de novo.")
    setCadastro({ id: data.id, qr: data.totp.qr_code, segredo: data.totp.secret })
  }

  const confirmar = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault()
    if (!cadastro) return
    setMsg(null)
    setOcupado(true)
    const { error } = await createClient().auth.mfa.challengeAndVerify({ factorId: cadastro.id, code: codigo.trim() })
    setOcupado(false)
    if (error) return setMsg("Código não confere. Use o que está na tela do app agora e confira se o relógio do celular está certo.")
    setCadastro(null)
    setCodigo("")
    setMsg("Verificação ativada. A partir do próximo login, o site vai pedir o código do app.")
    setVersao((v) => v + 1)
    router.refresh()
  }

  const desligar = async () => {
    if (!ativo) return
    setMsg(null)
    setOcupado(true)
    const { error } = await createClient().auth.mfa.unenroll({ factorId: ativo.id })
    setOcupado(false)
    setConfirmandoDesligar(false)
    if (error) return setMsg("Não deu para desativar. Saia, entre de novo com o código e tente outra vez.")
    setMsg("Verificação desativada.")
    setVersao((v) => v + 1)
    router.refresh()
  }

  if (fatores === null) return <p className="font-mono text-[11px] text-muted-foreground">Carregando…</p>

  return (
    <div className="border border-linha p-6 md:p-8">
      {ativo ? (
        <>
          <p className="font-sans text-lg">
            <span className="text-[var(--gear-amber)]">Ativada</span> desde{" "}
            {new Date(ativo.created_at).toLocaleDateString("pt-BR", { timeZone: "America/Sao_Paulo" })}.
          </p>
          <p className="mt-2 max-w-[62ch] font-sans text-sm font-light text-muted-foreground">
            Todo login pede o código do app. Se trocar de celular, desative aqui antes e ative de novo no aparelho novo.
          </p>
          {!confirmandoDesligar ? (
            <button type="button" onClick={() => setConfirmandoDesligar(true)} className={`mt-6 ${botaoSecundario}`}>
              Desativar
            </button>
          ) : (
            <div className="mt-6 flex flex-wrap gap-3">
              <button type="button" disabled={ocupado} onClick={desligar} className={botaoSecundario}>
                Confirmar: desativar
              </button>
              <button type="button" onClick={() => setConfirmandoDesligar(false)} className="font-mono text-[10px] uppercase tracking-[0.2em] text-muted-foreground">
                Cancelar
              </button>
            </div>
          )}
        </>
      ) : cadastro ? (
        <form onSubmit={confirmar} className="space-y-6">
          <ol className="list-decimal space-y-2 pl-5 font-sans text-sm font-light">
            <li>Abra o app de autenticação no celular (Google Authenticator, Microsoft Authenticator, 1Password…).</li>
            <li>Toque em adicionar conta e leia o código abaixo com a câmera.</li>
            <li>Digite o código de 6 dígitos que o app mostrar.</li>
          </ol>
          {/* data: é permitido em img-src na CSP da área de membros */}
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src={comoImagem(cadastro.qr)} alt="Código QR para o app de autenticação" width={200} height={200} className="bg-white p-3" />
          <details className="font-mono text-[11px] text-muted-foreground">
            <summary className="cursor-pointer">Não consigo ler o QR</summary>
            <p className="mt-2">Digite esta chave no app, como conta do tipo &quot;baseada em tempo&quot;:</p>
            <p className="mt-1 select-all break-all text-foreground">{cadastro.segredo}</p>
          </details>
          <div>
            <label htmlFor="ativar-codigo" className={rotuloBase}>Código do app</label>
            <input
              id="ativar-codigo"
              inputMode="numeric"
              autoComplete="one-time-code"
              pattern="[0-9]{6}"
              maxLength={6}
              required
              value={codigo}
              onChange={(e) => setCodigo(e.target.value.replace(/\D/g, ""))}
              className={`${campoBase} max-w-40 tracking-[0.4em] tabular-nums`}
            />
          </div>
          <button type="submit" disabled={ocupado || codigo.length !== 6} className={botaoEnviar}>
            {ocupado ? "Conferindo…" : "Ativar"}
          </button>
        </form>
      ) : (
        <>
          <p className="font-sans text-lg">Desativada.</p>
          <p className="mt-2 max-w-[62ch] font-sans text-sm font-light text-muted-foreground">
            Com ela, quem descobrir sua senha ainda precisa do seu celular para entrar. Leva um minuto.
          </p>
          <button type="button" disabled={ocupado} onClick={comecar} className={`mt-6 ${botaoEnviar}`}>
            {ocupado ? "Preparando…" : "Ativar verificação em duas etapas"}
          </button>
        </>
      )}
      {msg && <p role="status" className="mt-4 font-mono text-[11px] text-[var(--gear-amber)]">{msg}</p>}
    </div>
  )
}
