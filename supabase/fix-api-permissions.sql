-- ACHEI: corrigir permissões da API para tabelas do marketplace.
-- Execute uma única vez no Supabase > SQL Editor > New query.

grant usage on schema public to anon, authenticated;

-- Leitura pública dos anúncios publicados (o RLS continua filtrando as linhas).
grant select on table public.listings to anon, authenticated;
grant insert, update, delete on table public.listings to authenticated;

-- Imagens associadas aos anúncios.
grant select on table public.listing_images to anon, authenticated;
grant insert, delete on table public.listing_images to authenticated;

-- Perfil e favoritos: somente usuários autenticados; o RLS limita as linhas.
grant select, insert, update on table public.profiles to authenticated;
grant select, insert, delete on table public.favorites to authenticated;

-- Permite que o cliente autenticado veja a relação de perfil usada no cartão do anúncio.
-- A política RLS existente continua limitando perfis à própria conta.
grant select on table public.profiles to anon;

-- Reafirma RLS nas tabelas sensíveis.
alter table public.profiles enable row level security;
alter table public.listings enable row level security;
alter table public.listing_images enable row level security;
alter table public.favorites enable row level security;

