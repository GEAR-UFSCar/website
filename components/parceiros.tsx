import Image from "next/image"
import Link from "next/link"
import { Surge } from "@/components/surge"
import { MarqueeLogos, type ParceiroLogo } from "@/components/marquee-row"
import logoNta from "@/public/nta-logo.png"
import logoMaxDrone from "@/public/maxdrone-logo.png"

import { CONTATO_ACADEMICO, CONTATO_PARCERIA, EMAIL_CONTATO } from "@/lib/site"
import { NIVEIS, RESPONSAVEL_PATROCINIO, VALOR } from "@/lib/parceiros"
import { Aviso } from "@/components/aviso"
import { botaoPrimario, linkNoTexto } from "@/lib/ui"



/*
 * Quem já apoia.
 *
 * Com poucos parceiros a faixa de rolagem não se sustenta: o marquee repete
 * os mesmos logos quatro vezes só para ter largura, e o que lê na tela é
 * repetição forçada, não diversidade. Por isso a seção 03 mostra cards fixos,
 * lado a lado, enquanto houver menos de MIN_PARCEIROS_FAIXA, e volta para
 * <MarqueeLogos> a partir daí, sem mexer neste array, que já está no formato
 * final. Decisão da diretoria em 06/11/2026, com NTA e Max Drone.
 *
 * O logo vem por import estático: se o arquivo sumir do repositório, o build
 * quebra, em vez de a página ir ao ar com um retângulo vazio.
 */
const parceiros: ParceiroLogo[] = [
  { nome: "NTA, Núcleo de Tecnologia Assistiva", logo: logoNta, url: "https://www.nta.ufscar.br/" },
  { nome: "Max Drone Brasil", logo: logoMaxDrone, url: "https://www.maxdrone.com.br/" },
]

/** A partir de quantos parceiros a seção vira faixa rolando. */
const MIN_PARCEIROS_FAIXA = 6



export function Parceiros() {
  return (
    <>
      {/* Cabeçalho */}
      <section className="relative mx-auto max-w-6xl px-8 md:px-12 pt-40 pb-24 md:pt-48 md:pb-32">
        <Surge delay={0.1}>
          <h1 className="font-sans text-5xl md:text-7xl lg:text-8xl font-light tracking-tight text-balance">
            Apoie quem constrói
          </h1>
        </Surge>
      </section>

      {/* 01, Proposta de valor */}
      <section className="relative mx-auto max-w-6xl px-8 md:px-12 py-24 md:py-32">
        <Surge className="mb-16">
          <h2 className="font-sans text-3xl md:text-5xl font-medium uppercase tracking-tight">Proposta de valor</h2>
        </Surge>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
          {VALOR.map((bloco, index) => (
            <Surge key={bloco.titulo} delay={index * 0.1} className="border border-linha p-7 transition-colors duration-300 hover:border-[var(--gear-amber)]">
              <p className="font-mono text-[10px] tracking-[0.25em] uppercase text-[var(--gear-amber)]">
                0{index + 1}
              </p>
              <h3 className="mt-4 font-sans text-2xl md:text-3xl font-light tracking-tight">{bloco.titulo}</h3>
              <p className="mt-4 font-sans text-sm md:text-base font-light leading-relaxed text-muted-foreground">
                {bloco.texto}
              </p>
            </Surge>
          ))}
        </div>
      </section>

      {/* 03, Parceiros, quem já apoia vem antes de como apoiar */}
      <section className="relative overflow-hidden py-24 md:py-32">
        <Surge className="px-8 md:px-12 mb-16 mx-auto max-w-6xl">
          <h2 className="font-sans text-3xl md:text-5xl font-medium uppercase tracking-tight">Quem já está junto</h2>
        </Surge>

        {parceiros.length >= MIN_PARCEIROS_FAIXA ? (
          <MarqueeLogos items={parceiros} />
        ) : (
          <div className="mx-auto flex max-w-6xl flex-wrap items-start justify-center gap-x-10 gap-y-12 px-8 md:gap-x-16 md:px-12">
            {parceiros.map((parceiro, index) => (
              <Surge key={parceiro.nome} delay={index * 0.1} className="flex flex-col items-center">
                <a
                  href={parceiro.url}
                  target="_blank"
                  rel="noopener noreferrer"
                  data-cursor-hover
                  /*
                   * A placa clara é a mesma decisão do marquee: o PNG do NTA é
                   * azul sólido com fundo transparente e some contra o ink do
                   * site. O suporte é da nossa paleta (--gear-fog), a marca
                   * continua deles, recolorir logo de terceiro não nos cabe.
                   * A altura é a mesma para todos os logos; a largura acompanha
                   * a proporção de cada um.
                   */
                  className="group inline-block rounded border border-linha bg-[var(--gear-fog)] px-8 py-6 md:px-12 md:py-10 transition duration-300 hover:border-[var(--gear-amber)] hover:scale-[1.02]"
                >
                  <Image
                    src={parceiro.logo}
                    alt={`${parceiro.nome}, abre o site do parceiro`}
                    /* h-* com w-auto define as duas dimensões em CSS, que é
                       como o next/image aceita redimensionamento sem avisar de
                       proporção. */
                    className="h-16 w-auto md:h-24"
                  />
                </a>
                <p className="mt-6 text-center font-mono text-[10px] tracking-[0.25em] uppercase text-muted-foreground">
                  {parceiro.nome}
                </p>
              </Surge>
            ))}
          </div>
        )}
      </section>

      {/* 04, Níveis de patrocínio */}
      <section className="relative mx-auto max-w-6xl px-8 md:px-12 py-24 md:py-32">
        <Surge className="mb-16">
          <h2 className="font-sans text-3xl md:text-5xl font-medium uppercase tracking-tight">Níveis de patrocínio</h2>
        </Surge>

        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
          {NIVEIS.map((nivel, index) => (
            <Surge key={nivel.nome} delay={index * 0.1} className={`flex flex-col border p-7 transition-colors duration-300 ${
                nivel.destaque
                  ? "border-[var(--gear-amber)] bg-[var(--gear-navy)]"
                  : "border-linha hover:border-[var(--gear-amber)]"
              }`}>
              <p className="font-mono text-[10px] tracking-[0.25em] uppercase text-[var(--gear-amber)]">
                {nivel.apoioIndividual ? "Apoio individual" : `Nível 0${index}`}
              </p>
              <h3 className="mt-4 font-sans text-2xl md:text-3xl font-light tracking-tight uppercase">
                {nivel.nome}
              </h3>

              {nivel.herda && (
                <p className="mt-4 border-t border-linha pt-4 font-mono text-[10px] tracking-[0.2em] uppercase text-muted-foreground">
                  {nivel.herda}
                </p>
              )}

              <ul className={`space-y-3 ${nivel.herda ? "mt-4" : "mt-6 border-t border-linha pt-6"}`}>
                {nivel.beneficios.map((beneficio) => (
                  <li key={beneficio} className="flex gap-3">
                    <span aria-hidden="true" className="mt-2 h-px w-3 shrink-0 bg-[var(--gear-amber)]" />
                    <span className="font-sans text-sm md:text-base font-light leading-relaxed text-muted-foreground">
                      {beneficio}
                    </span>
                  </li>
                ))}
              </ul>
            </Surge>
          ))}
        </div>

        <Surge as="p" delay={0.2} className="mt-10 max-w-2xl font-sans text-sm md:text-base font-light leading-relaxed text-muted-foreground">
          Valores e contrapartidas adicionais são definidos em conversa direta; entre em contato pelo
          e-mail abaixo. Para levar a proposta a um comitê interno, há uma versão imprimível com
          tudo o que está nesta página:{" "}
          <Link
            href="/parceiros/proposta"
            data-cursor-hover
            className={linkNoTexto}
          >
            proposta de patrocínio
          </Link>
          .
        </Surge>

        {/* Sem nome designado, a linha não aparece: pendência interna não é conteúdo público. */}
        {RESPONSAVEL_PATROCINIO.nome && (
          <p className="mt-6 max-w-2xl font-mono text-[10px] md:text-[9px] tracking-[0.2em] uppercase text-muted-foreground">
            Responde por patrocínio: {RESPONSAVEL_PATROCINIO.nome}, {RESPONSAVEL_PATROCINIO.cargo}
          </p>
        )}
      </section>

      {/* Como o apoio funciona, com transparência (Plano de Patrocínio e Política de Parcerias) */}
      <section className="relative mx-auto max-w-6xl px-8 md:px-12 py-24 md:py-32">
        <Surge className="mb-16">
          <h2 className="font-sans text-3xl md:text-5xl font-medium uppercase tracking-tight">Como o apoio funciona</h2>
        </Surge>

        <div className="grid grid-cols-1 gap-12 md:grid-cols-2">
          <Surge delay={0.1}>
            <ul className="space-y-4">
              {[
                "O GEAR não tem CNPJ nem conta própria. O apoio é formalizado por instrumento da UFSCar ou de sua fundação de apoio, e nenhum compromisso vale antes disso.",
                "Os recursos são aplicados só nos fins do grupo, e nenhuma vantagem é paga a membros.",
                "Prestamos contas por relatório, com o uso dos recursos e os resultados alcançados.",
                "Quem apoia não interfere na gestão, na seleção de membros nem na escolha dos projetos.",
              ].map((texto) => (
                <li key={texto} className="flex gap-3">
                  <span aria-hidden="true" className="mt-2.5 h-px w-3 shrink-0 bg-[var(--gear-amber)]" />
                  <span className="font-sans text-sm md:text-base font-light leading-relaxed text-muted-foreground">
                    {texto}
                  </span>
                </li>
              ))}
            </ul>
          </Surge>

          <Surge delay={0.2} className="border border-linha p-7">
            <p className="font-mono text-[10px] tracking-[0.25em] uppercase text-[var(--gear-amber)]">
              O que não oferecemos
            </p>
            <p className="mt-4 font-sans text-sm md:text-base font-light leading-relaxed text-muted-foreground">
              Exclusividade de mercado, acesso a dados pessoais dos membros, participação na seleção de
              estudantes, certificação de terceiros em nome da UFSCar e titularidade automática dos
              resultados dos projetos. Os resultados científicos seguem a política da UFSCar e o acordo
              firmado, e o direito de publicação acadêmica é preservado.
            </p>
          </Surge>
        </div>
      </section>

      {/* Contato */}
      <section className="relative mx-auto max-w-6xl px-8 md:px-12 py-24 md:py-32">
        <Surge className="mb-16">
          <h2 className="font-sans text-3xl md:text-5xl font-medium uppercase tracking-tight">Falar com a gente</h2>
        </Surge>

        <Surge delay={0.1} className="max-w-3xl">
          <p className="font-sans text-lg md:text-xl font-light leading-relaxed text-muted-foreground">
            Apoio pode ser equipamento, verba, serviço ou mentoria técnica. Não precisa ser dinheiro.
            Escreva dizendo o que faz sentido para a sua empresa e respondemos com o que isso destrava
            em qual projeto, de forma específica.
          </p>

          {/* Professores e laboratórios não tinham nenhuma linha no site, e é deles que vêm orientação e espaço. */}
          <p className="mt-6 font-sans text-lg md:text-xl font-light leading-relaxed text-muted-foreground">
            É professor ou responde por um laboratório? Também procuramos docentes dispostos a orientar
            projetos e espaço físico para montar e testar os robôs.{" "}
            <a
              href={CONTATO_ACADEMICO}
              data-cursor-hover
              className={linkNoTexto}
            >
              Escreva para a gente
            </a>
            .
          </p>

          {EMAIL_CONTATO ? (
            <a
              href={CONTATO_PARCERIA}
              data-cursor-hover
              className={`mt-10 inline-block ${botaoPrimario}`}
            >
              {EMAIL_CONTATO}
            </a>
          ) : (
            <Aviso titulo="CANAL AINDA NÃO PUBLICADO" className="mt-10">
              O endereço de contato do grupo ainda não foi definido nesta página. Preencher a constante{" "}
              <span className="font-mono text-foreground">EMAIL_CONTATO</span> publica o botão de
              e-mail automaticamente no lugar deste aviso.
            </Aviso>
          )}
        </Surge>
      </section>
    </>
  )
}
