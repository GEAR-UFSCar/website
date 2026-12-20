"use client"

import { useState } from "react"
import type React from "react"
import { useRouter } from "next/navigation"

import { createClient } from "@/lib/supabase/client"
import { mensagemSegura } from "@/lib/erros"
import { CATEGORIAS_DO_MEMBRO, EXEMPLO_CATEGORIA, formatarHoras, type CategoriaHora } from "@/lib/horas"
import { botaoEnviar, botaoSecundario, campoBase, rotuloBase } from "@/lib/ui"

type TarefaMinha = { id: string; titulo: string }

/**
 * O membro registra o que fez (048). Nasce Pendente: conta no total depois que
 * alguém com cargo aprovar. Reunião e evento não aparecem aqui, entram pela
 * chamada, para a mesma hora não ser contada duas vezes.
 */
export function RegistrarHorasForm({ tarefas, hoje, minimo }: { tarefas: TarefaMinha[]; hoje: string; minimo: string }) {
  const router = useRouter()
  const vazio = { data: hoje, horas: "", categoria: "Desenvolvimento" as CategoriaHora, atividade: "", tarefa_id: "" }
  const [campos, setCampos] = useState(vazio)
  const [salvando, setSalvando] = useState(false)
  const [msg, setMsg] = useState<string | null>(null)

  const set = (k: keyof typeof campos) => (e: React.ChangeEvent<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>) =>
    setCampos((a) => ({ ...a, [k]: e.target.value }))

  const enviar = async (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault()
    setMsg(null)
    setSalvando(true)
    const { error } = await createClient()
      .from("horas_declaradas")
      .insert({
        data: campos.data,
        horas: Number(campos.horas),
        categoria: campos.categoria,
        atividade: campos.atividade.trim(),
        tarefa_id: campos.tarefa_id || null,
      })
    setSalvando(false)
    if (error) return setMsg(mensagemSegura(error))
    setMsg(`${formatarHoras(Number(campos.horas))} registradas. Contam no total depois da aprovação.`)
    setCampos({ ...vazio, data: campos.data, categoria: campos.categoria })
    router.refresh()
  }

  return (
    <form onSubmit={enviar} className="space-y-5 border border-linha p-6">
      <div className="grid grid-cols-1 gap-5 md:grid-cols-3">
        <div>
          <label htmlFor="hora-data" className={rotuloBase}>Dia</label>
          <input id="hora-data" type="date" required min={minimo} max={hoje} value={campos.data} onChange={set("data")} className={campoBase} />
        </div>
        <div>
          <label htmlFor="hora-horas" className={rotuloBase}>Horas</label>
          <input
            id="hora-horas"
            type="number"
            inputMode="decimal"
            min={0.25}
            max={12}
            step={0.25}
            required
            placeholder="1,5"
            value={campos.horas}
            onChange={set("horas")}
            className={campoBase}
          />
        </div>
        <div>
          <label htmlFor="hora-categoria" className={rotuloBase}>Tipo</label>
          <select id="hora-categoria" value={campos.categoria} onChange={set("categoria")} className={campoBase}>
            {CATEGORIAS_DO_MEMBRO.map((c) => (
              <option key={c} value={c} className="bg-[var(--gear-ink)]">{c}</option>
            ))}
          </select>
          <p className="mt-1 font-mono text-[10px] text-muted-foreground">{EXEMPLO_CATEGORIA[campos.categoria]}</p>
        </div>
        <div className="md:col-span-3">
          <label htmlFor="hora-atividade" className={rotuloBase}>O que você fez</label>
          <textarea
            id="hora-atividade"
            required
            minLength={3}
            maxLength={300}
            rows={2}
            placeholder="Soldei os sensores de linha e testei a leitura no Arduino"
            value={campos.atividade}
            onChange={set("atividade")}
            className={campoBase}
          />
        </div>
        {tarefas.length > 0 && (
          <div className="md:col-span-3">
            <label htmlFor="hora-tarefa" className={rotuloBase}>Tarefa (opcional)</label>
            <select id="hora-tarefa" value={campos.tarefa_id} onChange={set("tarefa_id")} className={campoBase}>
              <option value="" className="bg-[var(--gear-ink)]">Nenhuma</option>
              {tarefas.map((t) => (
                <option key={t.id} value={t.id} className="bg-[var(--gear-ink)]">{t.titulo}</option>
              ))}
            </select>
          </div>
        )}
      </div>
      {msg && <p role="status" className="font-mono text-[11px] text-[var(--gear-amber)]">{msg}</p>}
      <button type="submit" disabled={salvando} className={botaoEnviar}>{salvando ? "Salvando…" : "Registrar horas"}</button>
    </form>
  )
}

export type HoraPendente = {
  id: string
  data: string
  horas: number
  categoria: string
  atividade: string
  frente: string | null
  nome: string
  tarefa: string | null
}

/**
 * Fila de aprovação da Gestão. Marca várias e aprova de uma vez; recusar pede
 * um motivo, que chega a quem registrou. A própria pessoa não aparece aqui.
 */
export function AprovarHoras({ pendentes }: { pendentes: HoraPendente[] }) {
  const router = useRouter()
  const [marcadas, setMarcadas] = useState<ReadonlySet<string>>(new Set())
  const [motivo, setMotivo] = useState("")
  const [recusando, setRecusando] = useState(false)
  const [ocupado, setOcupado] = useState(false)
  const [msg, setMsg] = useState<string | null>(null)

  const alternar = (id: string) =>
    setMarcadas((a) => {
      const n = new Set(a)
      if (n.has(id)) n.delete(id)
      else n.add(id)
      return n
    })
  const todas = marcadas.size === pendentes.length && pendentes.length > 0

  const revisar = async (aprovar: boolean) => {
    if (marcadas.size === 0) return
    setMsg(null)
    setOcupado(true)
    const { data, error } = await createClient().rpc("revisar_horas", {
      ids: [...marcadas],
      aprovar,
      motivo: aprovar ? null : motivo,
    })
    setOcupado(false)
    if (error) return setMsg(mensagemSegura(error))
    setMsg(`${data ?? 0} registro(s) ${aprovar ? "aprovado(s)" : "recusado(s)"}.`)
    setMarcadas(new Set())
    setMotivo("")
    setRecusando(false)
    router.refresh()
  }

  if (pendentes.length === 0) {
    return <p className="font-sans text-sm font-light text-muted-foreground">Nada esperando aprovação.</p>
  }

  return (
    <div>
      <label className="mb-2 flex min-h-11 cursor-pointer items-center gap-3 font-mono text-[10px] uppercase tracking-[0.15em] text-muted-foreground">
        <input
          type="checkbox"
          checked={todas}
          onChange={() => setMarcadas(todas ? new Set() : new Set(pendentes.map((p) => p.id)))}
          className="h-5 w-5 accent-[var(--gear-amber)]"
        />
        Marcar todas ({pendentes.length})
      </label>
      <ul className="border border-linha">
        {pendentes.map((p) => (
          <li key={p.id} className="border-b border-linha last:border-b-0">
            <label className="flex cursor-pointer items-start gap-4 px-5 py-3">
              <input
                type="checkbox"
                checked={marcadas.has(p.id)}
                onChange={() => alternar(p.id)}
                className="mt-1 h-5 w-5 shrink-0 accent-[var(--gear-amber)]"
              />
              <span className="flex-1">
                <span className="block font-sans text-sm">
                  {p.nome} · <span className="tabular-nums">{formatarHoras(p.horas)}</span>
                </span>
                <span className="mt-1 block font-sans text-sm font-light text-muted-foreground">{p.atividade}</span>
                <span className="mt-1 block font-mono text-[10px] uppercase tracking-[0.15em] text-muted-foreground">
                  {p.data.split("-").reverse().join("/")} · {p.categoria}
                  {p.frente && ` · ${p.frente}`}
                  {p.tarefa && ` · tarefa: ${p.tarefa}`}
                </span>
              </span>
            </label>
          </li>
        ))}
      </ul>

      <div className="mt-4 flex flex-wrap items-start gap-3">
        <button type="button" disabled={ocupado || marcadas.size === 0} onClick={() => revisar(true)} className={botaoEnviar}>
          Aprovar {marcadas.size > 0 ? `(${marcadas.size})` : ""}
        </button>
        {!recusando ? (
          <button type="button" disabled={ocupado || marcadas.size === 0} onClick={() => setRecusando(true)} className={botaoSecundario}>
            Recusar…
          </button>
        ) : (
          <div className="flex w-full flex-col gap-2 sm:w-auto sm:flex-row">
            <label htmlFor="recusa-motivo" className="sr-only">Motivo da recusa</label>
            <input
              id="recusa-motivo"
              maxLength={500}
              placeholder="O que a pessoa precisa corrigir"
              value={motivo}
              onChange={(e) => setMotivo(e.target.value)}
              className={`${campoBase} sm:w-80`}
            />
            <button type="button" disabled={ocupado || !motivo.trim()} onClick={() => revisar(false)} className={botaoSecundario}>
              Recusar ({marcadas.size})
            </button>
          </div>
        )}
      </div>
      {msg && <p role="status" className="mt-3 font-mono text-[11px] text-[var(--gear-amber)]">{msg}</p>}
    </div>
  )
}

/** Baixa o CSV montado no servidor. O BOM faz o Excel ler os acentos. */
export function BaixarCsv({ conteudo, arquivo }: { conteudo: string; arquivo: string }) {
  const baixar = () => {
    const url = URL.createObjectURL(new Blob(["﻿" + conteudo], { type: "text/csv;charset=utf-8" }))
    const a = document.createElement("a")
    a.href = url
    a.download = arquivo
    a.click()
    URL.revokeObjectURL(url)
  }
  return (
    <button type="button" onClick={baixar} data-cursor-hover className={`nao-imprimir ${botaoSecundario}`}>
      Baixar planilha (CSV)
    </button>
  )
}

/** Mostra um texto pronto e copia com um clique; sem permissão de área de transferência, o texto continua selecionável. */
export function CopiarTexto({ texto, rotulo = "Copiar texto" }: { texto: string; rotulo?: string }) {
  const [copiado, setCopiado] = useState(false)
  const copiar = async () => {
    try {
      await navigator.clipboard.writeText(texto)
      setCopiado(true)
      setTimeout(() => setCopiado(false), 2500)
    } catch {
      setCopiado(false)
    }
  }
  return (
    <div>
      <button type="button" onClick={copiar} data-cursor-hover className={`nao-imprimir ${botaoSecundario}`}>
        {copiado ? "Copiado" : rotulo}
      </button>
      <pre className="mt-4 max-w-3xl overflow-x-auto whitespace-pre-wrap border border-linha bg-[var(--gear-navy)] p-6 font-mono text-[12px] leading-relaxed text-foreground print:bg-transparent">
        {texto}
      </pre>
    </div>
  )
}
