import Link from "next/link"
import { Surge } from "@/components/surge"

import { CONTATO_INGRESSO, TOTAL_MEMBROS } from "@/lib/site"
import { botaoPrimario, botaoSecundario } from "@/lib/ui"

type Membro = {
  nome: string
  cargo?: string
  /** Sigla do placeholder quando a regra automática colidiria com outra pessoa. */
  sigla?: string
}

type Grupo = {
  frente: string
  membros: Membro[]
}

/*
 * Iniciais: com nome composto, inicial do primeiro + do último (Julio Cezar →
 * JC). Com só o primeiro nome, uma letra colidiria (Michael/Mateus), então
 * entram as duas primeiras. Quando ainda assim duas pessoas caem na mesma
 * sigla (João/Joanna → JO), o card informa a sua em `sigla`.
 */
const iniciais = (membro: Membro) => {
  if (membro.sigla) return membro.sigla
  const partes = membro.nome.trim().split(/\s+/)
  if (partes.length > 1) return `${partes[0][0]}${partes[partes.length - 1][0]}`.toUpperCase()
  return membro.nome.slice(0, 2).toUpperCase()
}

/*
 * Estrutura definida pela Presidência em nov/2026: cada trilha tem diretor e
 * vice, e Marketing tem uma responsável (Regimento, arts. 19 e 22). Quem tem
 * cargo vem primeiro no grupo, e o cargo aparece no card; o resto do time diz
 * só a trilha em que está.
 *
 * Os cargos que o sistema da área de membros aceita moram em
 * lib/administracao.ts (CARGOS), espelhando o CHECK de `perfis.cargo`.
 */
const grupos: Grupo[] = [
  {
    frente: "Presidência",
    membros: [
      { nome: "Michael", cargo: "Presidente" },
      { nome: "Alan", cargo: "Vice-Presidente" },
    ],
  },
  {
    frente: "Competição",
    membros: [
      { nome: "João", cargo: "Diretor de Competição" },
      { nome: "Joanna", cargo: "Vice-diretora de Competição · Marketing", sigla: "JN" },
      { nome: "Nasser" },
    ],
  },
  {
    frente: "Pesquisa",
    membros: [
      { nome: "Mateus Bau", cargo: "Diretor de Pesquisa" },
      { nome: "Pedro", cargo: "Vice-diretor de Pesquisa" },
      { nome: "Thomaz" },
      { nome: "Guilherme" },
    ],
  },
  {
    frente: "Projetos",
    membros: [
      { nome: "Julio Cezar", cargo: "Diretor de Projetos" },
      { nome: "Luiza", cargo: "Vice-diretora de Projetos" },
      { nome: "Elis" },
      { nome: "Guilherme Scatolin Mota" },
    ],
  },
]

const TOTAL_NO_SITE = grupos.reduce((soma, g) => soma + g.membros.length, 0)

const orientador = [
  { label: "Nome", valor: "Prof. Iago Pacheco Gomes" },
  { label: "Função", valor: "ORIENTAÇÃO INSTITUCIONAL" },
  { label: "Vínculo", valor: "UFSCar Sorocaba" },
]

function Card({ membro, index }: { membro: Membro; index: number }) {
  return (
    <Surge delay={index * 0.08} className="group border border-linha p-6 transition-colors duration-300 hover:border-[var(--gear-amber)]">
      {/* Placeholder da foto, substituir por <Image> quando houver retrato */}
      <div className="w-16 h-16 flex items-center justify-center border border-[var(--gear-amber)] bg-[var(--gear-navy)]">
        <span className="font-mono text-lg tracking-widest text-[var(--gear-amber)]">
          {iniciais(membro)}
        </span>
      </div>

      <h3 className="mt-5 font-sans text-2xl md:text-3xl font-light tracking-tight">{membro.nome}</h3>
      {membro.cargo && (
        <p className="mt-2 font-mono text-[10px] tracking-[0.25em] uppercase text-muted-foreground">
          {membro.cargo}
        </p>
      )}
    </Surge>
  )
}

export function Time() {
  return (
    <>
      {/* Cabeçalho */}
      <section className="relative mx-auto max-w-6xl px-8 md:px-12 pt-40 pb-24 md:pt-48 md:pb-32">
        <Surge delay={0.1}>
          <p className="font-mono text-xs tracking-[0.3em] text-muted-foreground mb-4">
            {TOTAL_MEMBROS} MEMBROS
          </p>
          <h1 className="font-sans text-5xl md:text-7xl lg:text-8xl font-light tracking-tight text-balance">
            O time
          </h1>
          <p className="mt-6 font-sans text-base font-light text-muted-foreground">
            Abaixo, {TOTAL_NO_SITE} dos {TOTAL_MEMBROS} membros, por frente.
          </p>
        </Surge>
      </section>

      {/* Grupos por frente */}
      {grupos.map((grupo) => (
        <section key={grupo.frente} className="relative mx-auto max-w-6xl px-8 md:px-12 py-16 md:py-20">
          <Surge className="border-t border-linha pt-10 mb-12">
            <h2 className="font-sans text-3xl md:text-5xl font-medium uppercase tracking-tight">{grupo.frente}</h2>
          </Surge>

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-6">
            {grupo.membros.map((membro, index) => (
              <Card key={membro.nome} membro={membro} index={index} />
            ))}
          </div>
        </section>
      ))}

      {/* Orientação institucional */}
      <section className="relative mx-auto max-w-6xl px-8 md:px-12 py-24 md:py-32">
        <Surge className="border-t border-linha pt-10 mb-12">
          <h2 className="font-sans text-3xl md:text-5xl font-medium uppercase tracking-tight">Quem orienta</h2>
        </Surge>

        <div className="flex flex-col lg:flex-row gap-12 lg:gap-16">
          <Surge as="p" delay={0.1} className="max-w-2xl font-sans text-lg md:text-xl font-light leading-relaxed text-muted-foreground">
            A atividade de extensão do GEAR é orientada pelo{" "}
            <span className="text-foreground">Prof. Iago Pacheco Gomes</span>, docente da UFSCar
            Sorocaba. A orientação docente separa grupo de extensão registrado de coletivo informal, e
            dá respaldo institucional ao que é produzido aqui.
          </Surge>

          <Surge delay={0.2} className="w-full max-w-sm shrink-0 border border-[var(--gear-amber)] bg-[var(--gear-navy)] p-6">
            <p className="font-mono text-[10px] md:text-[9px] tracking-[0.3em] text-[var(--gear-amber)]">ORIENTADOR</p>
            <dl className="mt-4 space-y-4">
              {orientador.map((linha) => (
                <div key={linha.label}>
                  <dt className="font-mono text-[10px] md:text-[9px] tracking-[0.2em] uppercase text-muted-foreground">
                    {linha.label}
                  </dt>
                  <dd className="font-mono text-[11px] text-foreground mt-1">{linha.valor}</dd>
                </div>
              ))}
            </dl>
          </Surge>
        </div>

        {/*
         * Destino terminal do candidato. Sem processo seletivo aberto, esta é a
         * única porta de entrada do site, quem se identificou com o time
         * precisa poder agir aqui, não voltar para o começo.
         */}
        <Surge className="mt-16 flex flex-col sm:flex-row gap-5">
          <a href={CONTATO_INGRESSO} data-cursor-hover className={`text-center ${botaoPrimario}`}>
            Quero ser avisado
          </a>
          <Link href="/projetos" data-cursor-hover className={`text-center ${botaoSecundario}`}>
            Ver os projetos
          </Link>
        </Surge>
      </section>
    </>
  )
}
