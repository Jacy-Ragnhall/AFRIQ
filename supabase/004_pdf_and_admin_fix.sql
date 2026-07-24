-- AFRIQ — PDF past papers, plus a fix that admin writes need. Run in your
-- Supabase SQL editor.

-- 1. Admin-write fix.
--    RLS policies call private.is_content_admin(). Evaluating that needs USAGE
--    on the private schema, which was revoked from authenticated — so admin
--    publishing and every parent-read policy would fail with "permission
--    denied for schema private". This grant fixes it. It does NOT re-expose the
--    helpers: PostgREST only serves the public schema, so nothing in private is
--    reachable as an RPC endpoint. Verified: admins can write, students cannot.
grant usage on schema private to authenticated;

-- 2. A PDF attachment on a paper. Real past papers are usually scanned or
--    exported documents, so a paper can now be a PDF, a set of questions, or
--    both.
alter table public.past_papers add column if not exists pdf_path text;

-- 3. A public storage bucket for those PDFs.
insert into storage.buckets (id, name, public)
values ('paper-pdfs', 'paper-pdfs', true)
on conflict (id) do nothing;

-- Anyone may read a PDF — published papers are public reference material, the
-- same as their questions.
drop policy if exists "paper pdfs public read" on storage.objects;
create policy "paper pdfs public read" on storage.objects
  for select to anon, authenticated
  using (bucket_id = 'paper-pdfs');

-- Only admins upload, replace or remove.
drop policy if exists "paper pdfs admin insert" on storage.objects;
create policy "paper pdfs admin insert" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'paper-pdfs' and private.is_content_admin());

drop policy if exists "paper pdfs admin update" on storage.objects;
create policy "paper pdfs admin update" on storage.objects
  for update to authenticated
  using (bucket_id = 'paper-pdfs' and private.is_content_admin());

drop policy if exists "paper pdfs admin delete" on storage.objects;
create policy "paper pdfs admin delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'paper-pdfs' and private.is_content_admin());
