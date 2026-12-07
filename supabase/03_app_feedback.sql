-- Vetora: feedback sobre o app ou o material de estudo.
-- Execute no Supabase SQL Editor depois de 01_schema.sql e 02_seed.sql.

create extension if not exists pgcrypto;

create table if not exists public.app_feedback (
  id uuid primary key default gen_random_uuid(),
  message text not null
    constraint app_feedback_message_check
    check (
      char_length(btrim(message)) between 10 and 2000
      and message ~ '[^[:space:]]'
    ),
  category text not null
    constraint app_feedback_category_check
    check (category in ('suggestion', 'content_issue', 'bug', 'other')),
  would_recommend boolean not null,
  created_at timestamptz not null default now()
);

create index if not exists app_feedback_created_at_desc_idx
  on public.app_feedback (created_at desc);

alter table public.app_feedback enable row level security;

drop policy if exists "feedback leitura publica" on public.app_feedback;
create policy "feedback leitura publica" on public.app_feedback
  for select to anon, authenticated
  using (true);

drop policy if exists "feedback insercao anonima" on public.app_feedback;
create policy "feedback insercao anonima" on public.app_feedback
  for insert to anon
  with check (
    char_length(btrim(message)) between 10 and 2000
    and message ~ '[^[:space:]]'
    and category in ('suggestion', 'content_issue', 'bug', 'other')
    and would_recommend is not null
    -- Aceita somente a data/hora padrão criada pelo servidor (DEFAULT now()).
    and created_at = transaction_timestamp()
  );

-- A tabela permite leitura pública e inserção anônima; não permite alterações
-- nem exclusões pela API pública.
revoke insert, update, delete, truncate
  on table public.app_feedback
  from anon, authenticated;
grant select on table public.app_feedback to anon, authenticated;
grant insert on table public.app_feedback to anon;

-- Exemplos demonstrativos; a verificação evita duplicá-los ao reexecutar o script.
insert into public.app_feedback (message, category, would_recommend)
select seed.message, seed.category, seed.would_recommend
from (
  values
    (
      '[DEMO] Gostaria de encontrar mais exemplos resolvidos nos módulos.',
      'suggestion',
      true
    ),
    (
      '[DEMO] Encontrei uma explicação que poderia ser mais clara.',
      'content_issue',
      true
    ),
    (
      '[DEMO] A calculadora foi simples de usar durante meus estudos.',
      'other',
      true
    )
) as seed(message, category, would_recommend)
where not exists (
  select 1
  from public.app_feedback existing
  where existing.message = seed.message
);

-- Exemplos de chamadas no terminal PowerShell (substitua os valores):
--
-- $baseUrl = "https://<project-ref>.supabase.co"
-- $anonKey = "<publishable-ou-anon-key>"
--
-- Inserção válida: espera HTTP 201 Created.
-- curl.exe -i "$baseUrl/rest/v1/app_feedback" `
--   -H "apikey: $anonKey" `
--   -H "Authorization: Bearer $anonKey" `
--   -H "Content-Type: application/json" `
--   -H "Prefer: return=representation" `
--   -d '{"message":"Gostaria de ver mais exemplos resolvidos de cálculo.","category":"suggestion","would_recommend":true}'
--
-- Inserção rejeitada pela política RLS: o timestamp não foi gerado pelo servidor.
-- Espera HTTP 403 e código PostgreSQL 42501.
-- curl.exe -i "$baseUrl/rest/v1/app_feedback" `
--   -H "apikey: $anonKey" `
--   -H "Authorization: Bearer $anonKey" `
--   -H "Content-Type: application/json" `
--   -H "Prefer: return=representation" `
--   -d '{"message":"Gostaria de ver mais exemplos resolvidos de cálculo.","category":"suggestion","would_recommend":true,"created_at":"2000-01-01T00:00:00Z"}'
