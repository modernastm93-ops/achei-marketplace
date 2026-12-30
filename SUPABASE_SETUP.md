# Configuração do Supabase — ACHEI

## Objetivo
Conectar o PWA a autenticação real, PostgreSQL compartilhado, favoritos por conta e imagens públicas de anúncios.

## Custo
Comece no plano Free. No momento da consulta, ele inclui 50.000 usuários ativos mensais, 500 MB de banco e 1 GB de armazenamento de arquivos. Projetos gratuitos podem pausar após uma semana de inatividade. Confira os limites atuais antes de colocar o marketplace em produção: https://supabase.com/pricing

Não habilite plano pago, add-ons ou serviços com cobrança sem decisão explícita.

## Criar projeto
1. Acesse https://supabase.com/dashboard
2. Entre ou crie uma conta.
3. Clique em New project.
4. Nome: achei-marketplace
5. Escolha uma senha forte para o banco e guarde-a em local seguro.
6. Selecione Free e crie o projeto.

## Aplicar o banco e as regras de segurança
1. Abra SQL Editor no projeto.
2. Clique em New query.
3. Copie todo o conteúdo de `supabase/schema.sql`.
4. Execute a consulta.
5. Confira se foram criadas as tabelas `profiles`, `listings`, `listing_images` e `favorites`.

O SQL habilita Row Level Security (RLS). Visitantes só podem consultar anúncios publicados. Somente usuários autenticados podem criar anúncios e gerenciar os próprios favoritos. As imagens ficam em bucket público para visualização, mas o upload exige login e usa uma pasta identificada pelo UID do usuário.

## Configurar autenticação
1. Abra Authentication → URL Configuration.
2. Em Site URL, informe: `https://modernastm93-ops.github.io/achei-marketplace/`
3. Adicione a mesma URL em Redirect URLs.
4. Mantenha confirmação de e-mail ativada para o lançamento, depois valide o fluxo de e-mail.

## Obter as chaves públicas do projeto
Abra Project Settings → API Keys (ou Data API, conforme a interface).
Precisaremos somente de:
- Project URL
- Publishable key (ou a chave anon legada)

Nunca compartilhe a `service_role` key, senha do banco ou qualquer chave secreta. A publishable/anon key é destinada ao frontend e a segurança dos dados depende das políticas RLS.

## Próxima etapa no código
Depois de fornecer Project URL e publishable/anon key, integrar:
- cadastro e confirmação por e-mail;
- login, logout e recuperação de senha;
- sessão persistente;
- perfis vinculados a auth.users;
- anúncios e fotos compartilhados;
- favoritos sincronizados por usuário;
- painel Meus anúncios.

A configuração do backend está preparada, mas o PWA ainda não está conectado até recebermos os dados públicos do projeto.
