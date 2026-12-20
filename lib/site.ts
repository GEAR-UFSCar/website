/**
 * URL pública do site, usada por metadata, OpenGraph, robots e sitemap.
 *
 * Ordem: variável explícita > domínio de produção da Vercel > localhost.
 * Enquanto NEXT_PUBLIC_SITE_URL não estiver definida em produção, os links
 * absolutos (og:url, og:image, sitemap) apontarão para localhost — defina-a
 * no painel da Vercel antes do deploy.
 */
export const SITE_URL =
  process.env.NEXT_PUBLIC_SITE_URL ??
  (process.env.VERCEL_PROJECT_PRODUCTION_URL
    ? `https://${process.env.VERCEL_PROJECT_PRODUCTION_URL}`
    : "http://localhost:3000")

/** Imagem padrão de compartilhamento: a foto posada da equipe. */
export const OG_IMAGE = {
  url: "/fotos/universidade-aberta/foto-01.jpg",
  width: 1600,
  height: 1200, // dimensões medidas no arquivo
  alt: "Equipe do GEAR reunida durante a Universidade Aberta UFSCar 2026",
}

/**
 * Versão do Regimento Interno (com o Código de Conduta) aceita no cadastro.
 * Gravada em termos_aceitos.versao_documento — ver supabase/012_termos_aceitos.sql.
 * Subir este número faz o próximo cadastro registrar um aceite novo; quem já
 * aceitou a versão anterior continua com o registro dela, não com esta.
 */
export const VERSAO_TERMOS = "1.0"

/**
 * Canal público da entidade. Estava repetido em parceiros.tsx, footer.tsx e
 * privacidade/page.tsx — três lugares para trocar quando o endereço mudar.
 */
/** Membros do GEAR hoje (informado pela presidência; 15 desde a entrada de Guilherme Scatolin Mota, nov/2026). */
export const TOTAL_MEMBROS = 15

export const EMAIL_CONTATO = "gearufscar@gmail.com"

/**
 * Destino terminal de quem quer entrar na GEAR.
 *
 * Enquanto não há processo seletivo aberto, o site precisava de ALGUM ponto de
 * chegada: a auditoria mostrou que /frentes e /projetos apontavam um para o
 * outro num anel fechado, e /sobre e /time não levavam a lugar nenhum. Sem um
 * destino terminal, o candidato circula e sai sem fazer nada. Desde a 037 o
 * destino é o formulário da lista de espera, não mais um mailto.
 */
export const CONTATO_INGRESSO = "/ingressar#avisar"

/** Plano B do formulário de /ingressar, quando o banco não responde. */
export const CONTATO_INGRESSO_EMAIL =
  `mailto:${EMAIL_CONTATO}?subject=${encodeURIComponent("Quero ser avisado do próximo ciclo do GEAR")}`

export const CONTATO_PARCERIA =
  `mailto:${EMAIL_CONTATO}?subject=${encodeURIComponent("Parceria GEAR")}`

/** Contato de docentes e laboratórios (orientação, espaço físico). Usado na home e em /parceiros. */
export const CONTATO_ACADEMICO =
  `mailto:${EMAIL_CONTATO}?subject=${encodeURIComponent("Orientação ou espaço para o GEAR")}`

/**
 * Vídeo do hero (loop curto do robô, mudo, até ~1,5 MB, H.264). Enquanto for
 * null, o hero mostra só a foto. Para ligar: salve em public/video/ e ponha o
 * caminho aqui, ex. "/video/rover.mp4". Só toca em tela >= 768px, sem
 * Economia de dados e sem "reduzir movimento"; no resto fica a foto.
 */
export const VIDEO_HERO: string | null = null
