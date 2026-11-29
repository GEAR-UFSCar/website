import Link from "next/link"
import { ArrowUpRight } from "lucide-react"

import { CONTATO_ACADEMICO } from "@/lib/site"
import { Engrenagem } from "@/components/engrenagem"
import { TituloSecao } from "@/components/titulo-secao"

/*
 * Os dois públicos que a home ignorava. Professor e laboratório trazem
 * orientação e espaço físico; empresa traz apoio. Cada um tem um destino
 * só, sem tour: o e-mail com assunto próprio e /parceiros.
 */
const blocos = [
  {
    rotulo: "Para professores e laboratórios",
    titulo: "Orientação e espaço de bancada",
    texto:
      "Procuramos docentes dispostos a orientar projetos e espaço físico para montar e testar os robôs. O GEAR é atividade de extensão registrada na ProEx-UFSCar.",
    acao: "Falar com a gente",
    href: CONTATO_ACADEMICO,
    externo: true,
  },
  {
    rotulo: "Para empresas",
    titulo: "Equipamento, verba, serviço ou mentoria",
    texto:
      "Apoio não precisa ser dinheiro. A proposta, os níveis e as regras de transparência estão na página de parceiros.",
    acao: "Ver parceria",
    href: "/parceiros",
    externo: false,
  },
]

export function Publicos() {
  return (
    <section className="relative overflow-hidden border-t border-linha">
      <Engrenagem lenta className="pointer-events-none absolute -right-24 -top-24 h-80 w-80 text-[var(--gear-slate)] opacity-40 md:h-[28rem] md:w-[28rem]" />

      <div className="relative px-8 pt-24 md:px-12">
        <TituloSecao indice="05">Quem mais pode somar</TituloSecao>
      </div>

      <div className="relative mt-16 grid grid-cols-1 border-t border-linha md:grid-cols-2">
        {blocos.map((b, i) => {
          const classe =
            "group inline-flex items-center gap-3 font-mono text-sm uppercase tracking-widest text-[var(--gear-amber)]"
          const conteudo = (
            <>
              {b.acao}
              <ArrowUpRight aria-hidden="true" className="h-4 w-4 transition-transform group-hover:-translate-y-0.5 group-hover:translate-x-0.5" />
            </>
          )
          return (
            <div key={b.rotulo} className={`flex flex-col p-8 md:p-12 ${i ? "border-t border-linha md:border-l md:border-t-0" : ""}`}>
              <p className="font-mono text-xs uppercase tracking-[0.2em] text-muted-foreground">{b.rotulo}</p>
              <h3 className="mt-6 max-w-[16ch] font-sans text-3xl font-medium uppercase leading-tight tracking-tight md:text-4xl">
                {b.titulo}
              </h3>
              <p className="mt-6 max-w-[48ch] flex-1 font-sans text-base font-light leading-relaxed text-muted-foreground md:text-lg">
                {b.texto}
              </p>
              <div className="mt-10">
                {b.externo ? (
                  <a href={b.href} data-cursor-hover className={classe}>{conteudo}</a>
                ) : (
                  <Link href={b.href} data-cursor-hover className={classe}>{conteudo}</Link>
                )}
              </div>
            </div>
          )
        })}
      </div>
    </section>
  )
}
