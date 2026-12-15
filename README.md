# Controle de RH escolar

Site para controle de servidores por unidade escolar: quadro com busca e filtros,
cadastro e edição, alertas de contratos REDA e licenças, visão por unidade,
histórico de alterações e gestão de acessos. Login com e-mail e senha.

- **Site:** GitHub Pages (gratuito)
- **Login e banco de dados:** Supabase (plano gratuito)

## Papéis

| Papel | Pode |
|---|---|
| Leitura | ver quadro, alertas e unidades |
| Editor | tudo acima + cadastrar, editar, excluir, importar e ver o histórico |
| Administrador | tudo acima + autorizar e remover pessoas |

Só e-mails autorizados por um administrador conseguem criar senha. Mesmo que alguém
descubra o endereço do site, sem login autorizado o banco não entrega nenhum dado.

## Configuração (uma vez só)

### 1. Supabase
1. Crie uma conta em https://supabase.com e um projeto novo (região São Paulo).
2. Abra **SQL Editor**, cole o conteúdo de `supabase/schema.sql`,
   **troque `SEU_EMAIL_AQUI@exemplo.com` pelo seu e-mail** e clique em *Run*.
3. Ainda no SQL Editor, rode o arquivo `dados-iniciais.sql` (entregue à parte,
   fora deste repositório) para carregar os servidores.
4. Em **Authentication > URL Configuration**, coloque o endereço do site
   (ex.: `https://SEU_USUARIO.github.io/rh-escolas/`) em *Site URL* e em *Redirect URLs*.
5. Em **Project Settings > API**, copie a *Project URL* e a chave *anon public* (ou a *publishable key*, sb_publishable_...)
   e cole em `config.js`.

### 2. GitHub Pages
1. Envie estes arquivos para um repositório no GitHub.
2. Em **Settings > Pages**, escolha *Deploy from a branch*, branch `main`, pasta `/ (root)`.
3. Em um ou dois minutos o site estará em `https://SEU_USUARIO.github.io/NOME_DO_REPOSITORIO/`.

### 3. Primeiro acesso
Abra o site, clique em **Primeiro acesso? Criar senha**, use o e-mail que você colocou
no `schema.sql` e confirme pelo link enviado ao seu e-mail. Depois, na aba **Acessos**,
autorize as demais pessoas da equipe.

## Importante
- **Nunca** coloque arquivos com dados de servidores (CSV, SQL de dados) neste repositório:
  repositórios do GitHub Pages gratuito são públicos.
- O plano gratuito do Supabase pausa projetos sem uso por 7 dias; basta entrar no painel
  do Supabase e clicar em *Restore* se isso acontecer.
