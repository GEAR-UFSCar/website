/**
 * Tradução de erro de banco para frase que um membro consegue ler.
 *
 * O PROBLEMA (SEC-08 da auditoria)
 * Vinte e dois pontos da área de membros renderizavam `error.message` cru. A
 * mensagem do Postgres é escrita para quem administra o banco, não para quem
 * usa o site: ela nomeia tabela, coluna, política e constraint. Num ambiente
 * de desenvolvimento isso economiza meia hora; em produção é um mapa do
 * esquema entregue a qualquer pessoa que consiga uma sessão — inclusive a que
 * está esperando aprovação.
 *
 * A REGRA
 * A frase segura aparece sempre. O texto cru do Postgres aparece só em
 * desenvolvimento. Não é o mesmo que esconder o erro: o membro continua
 * sabendo que falhou e o que fazer a respeito — só não recebe o nome da
 * constraint junto.
 */

/** Formato mínimo comum a PostgrestError e AuthError. */
export type ErroDeDados = {
  message: string
  code?: string
  details?: string | null
  hint?: string | null
}

/**
 * Vale no servidor e no cliente: o Next substitui `process.env.NODE_ENV` no
 * bundle em tempo de build, então o ramo de desenvolvimento nem chega ao
 * JavaScript que o navegador baixa em produção.
 */
export const EM_DESENVOLVIMENTO = process.env.NODE_ENV !== "production"

/*
 * Códigos que a área de membros realmente produz. Cada um foi visto em
 * alguma tela — não é a tabela inteira do Postgres copiada.
 *
 * 42501 é o mais importante: é o que a RLS devolve, e é o único caso em que a
 * resposta honesta ("você não tem permissão") é também a resposta útil.
 */
const POR_CODIGO: Record<string, string> = {
  // RLS negou. Desde a migração 014 isto quase sempre significa "conta ainda
  // não aprovada", e não "erro".
  "42501": "Você não tem permissão para isto. Se acabou de se cadastrar, sua conta ainda aguarda aprovação da diretoria.",
  // Tabela ou função que não existe: falta rodar uma migração.
  "42P01": "Esta parte do sistema ainda não foi instalada no banco.",
  "42883": "Esta parte do sistema ainda não foi instalada no banco.",
  // Unicidade.
  "23505": "Já existe um registro igual a esse.",
  // CHECK — inclui os limites de tamanho da migração 015.
  "23514": "Algum campo está fora do formato aceito.",
  // Chave estrangeira.
  "23503": "Esse registro depende de outro que não existe mais.",
  // NOT NULL.
  "23502": "Falta preencher um campo obrigatório.",
  // Texto maior que o limite da coluna.
  "22001": "Um dos campos passou do tamanho máximo.",
  // Trava da diretoria (migração 024): a mudança deixaria a entidade sem
  // Presidente nem Vice. A frase diz o que fazer, não só o que deu errado.
  GE001: "Esta é a última pessoa da diretoria. Promova outra pessoa a Presidente ou Vice antes de tirar este cargo ou esta aprovação.",
  // Código de patrimônio (migração 029): é a etiqueta colada no item.
  GE003: "O código de um item é a etiqueta dele e não muda. Para corrigir, baixe o item e cadastre outro.",
  // 032: retirar item que não está Disponível, ou devolver o que não está com você
  GE004: "Este item mudou de situação: alguém já retirou ou ele não está com você. Recarregue a página.",
  // 042: fluxo de tarefa. Cada frase diz o que fazer, não só o que deu errado.
  GE010: "Diga quando a tarefa fica pronta: o campo \"Pronto quando…\" é obrigatório.",
  GE011: "Para enviar à revisão, cole o link da evidência (repositório, vídeo ou relatório).",
  GE012: "Ninguém revisa o próprio trabalho. Outra pessoa revisora precisa fazer isto.",
  GE013: "A tarefa mudou de estado enquanto você olhava. Recarregue a página.",
  GE014: "Revisar é de quem tem formação Principal ou Avançada.",
  GE015: "Para pedir ajustes, escreva o que precisa mudar.",
  // 043: Academia e fila de revisão.
  GE016: "Competência precisa de código (ex.: EMB-01) e critério de aceite.",
  GE017: "Outra pessoa revisora já pegou este item. Ele libera para você quando passar de 48 h na fila.",
  // 044: assumir, bloqueio e gastos. GE018/GE019 mostram o texto do banco (ver abaixo).
  GE018: "Esta tarefa já tem responsável.",
  GE019: "Você já tem uma tarefa desse tipo em andamento.",
  GE020: "Para marcar bloqueio, diga o que está bloqueando.",
  GE021: "Informe o valor do gasto.",
  GE022: "Anexe o comprovante do gasto (link ou arquivo).",
  GE023: "A data precisa estar entre hoje e 90 dias atrás.",
  GE024: "Para recusar, escreva o motivo: a pessoa precisa saber o que corrigir.",
  GE025: "Este registro já foi revisado e não muda mais.",
  GE026: "Com este registro o dia passa de 16 h. Confira as horas desse dia.",
  // PostgREST.
  PGRST116: "Registro não encontrado.",
  PGRST301: "Sua sessão expirou. Entre novamente.",
  PGRST204: "O formulário mandou um campo que o banco não conhece.",
}

/** Códigos cujo texto vem do próprio banco (044). */
const TEXTO_DO_BANCO = new Set(["GE018", "GE019"])

/** Último recurso: nem código conhecido, nem nada a dizer de específico. */
const GENERICA = "Não foi possível carregar agora. Tente de novo em instantes."

/**
 * A frase que vai para a tela, em qualquer ambiente.
 *
 * Deliberadamente NÃO cai para `erro.message` quando o código é desconhecido:
 * seria o vazamento de volta pela porta dos fundos, e o caso desconhecido é
 * justamente o que ninguém revisou.
 */
export function mensagemSegura(erro: ErroDeDados | null | undefined): string {
  if (!erro) return GENERICA
  // Frases escritas por nós na 044, com o nome de quem tem a tarefa ou o título da
  // outra tarefa: é o que a pessoa precisa saber e não expõe esquema nenhum.
  if (erro.code && TEXTO_DO_BANCO.has(erro.code) && erro.message) return erro.message
  if (erro.code && POR_CODIGO[erro.code]) return POR_CODIGO[erro.code]

  /*
   * Erro de autenticação do Supabase não traz `code` nos fluxos antigos, e a
   * mensagem dele é redigida para o usuário final, não para o DBA. Só que ela
   * vem em inglês — por isso os casos que o formulário de entrada produz de
   * fato estão traduzidos aqui, e o resto cai na genérica.
   */
  const bruta = erro.message?.toLowerCase() ?? ""
  if (bruta.includes("invalid login credentials")) return "E-mail ou senha incorretos."
  if (bruta.includes("email not confirmed")) return "Confirme seu e-mail antes de entrar."
  if (bruta.includes("user already registered")) return "Já existe conta com esse e-mail."
  if (bruta.includes("password should be")) return "A senha precisa ter pelo menos 8 caracteres."
  if (bruta.includes("rate limit") || bruta.includes("too many"))
    return "Tentativas demais em pouco tempo. Espere um minuto e tente de novo."
  if (bruta.includes("fetch") || bruta.includes("network"))
    return "Sem conexão com o servidor. Verifique a internet e tente de novo."

  return GENERICA
}

/**
 * O texto cru, e só em desenvolvimento. Em produção devolve `null`, e quem
 * chama renderiza nada — o `null` é o que garante que não existe caminho de
 * código capaz de imprimir isto em produção por descuido.
 */
export function detalheTecnico(erro: ErroDeDados | null | undefined): string | null {
  if (!EM_DESENVOLVIMENTO || !erro) return null
  return [erro.code, erro.message, erro.details, erro.hint].filter(Boolean).join(" · ")
}
