-- Vetora: fotos anexadas a feedbacks enviados pelo app.
-- Execute no Supabase SQL Editor depois de 03_app_feedback.sql.

alter table public.app_feedback
  add column if not exists photo_path text;

-- Normalize paths from earlier uploads that included the bucket id.
update public.app_feedback
set photo_path = substr(
  photo_path,
  length('app-feedback-photos/') + 1
)
where left(photo_path, length('app-feedback-photos/')) =
  'app-feedback-photos/';

insert into storage.buckets (id, name, public)
values ('app-feedback-photos', 'app-feedback-photos', true)
on conflict (id) do update
set name = excluded.name,
    public = excluded.public;

drop policy if exists "feedback photos leitura publica"
  on storage.objects;
create policy "feedback photos leitura publica"
  on storage.objects
  for select
  to anon, authenticated
  using (bucket_id = 'app-feedback-photos');

drop policy if exists "feedback photos insercao publica"
  on storage.objects;
create policy "feedback photos insercao publica"
  on storage.objects
  for insert
  to anon, authenticated
  with check (bucket_id = 'app-feedback-photos');

drop policy if exists "feedback photos atualizacao publica"
  on storage.objects;
create policy "feedback photos atualizacao publica"
  on storage.objects
  for update
  to anon, authenticated
  using (bucket_id = 'app-feedback-photos')
  with check (bucket_id = 'app-feedback-photos');
