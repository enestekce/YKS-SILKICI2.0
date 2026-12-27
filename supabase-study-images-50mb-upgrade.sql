-- YKS Silkici görsel yükleme iyileştirmesi.
-- Supabase Dashboard > SQL Editor'da TAMAMINI yalnızca bir kez çalıştır.
-- Görsel kayıt sayısını sınırlamaz; tek görsel için üst sınırı 50 MB yapar.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'study-images',
  'study-images',
  true,
  52428800,
  array['image/jpeg','image/png','image/webp','image/gif','image/heic','image/heif']
)
on conflict (id) do update
set public = true,
    file_size_limit = 52428800,
    allowed_mime_types = array['image/jpeg','image/png','image/webp','image/gif','image/heic','image/heif'];

drop policy if exists "study images own upload" on storage.objects;
drop policy if exists "study images own update" on storage.objects;
drop policy if exists "study images own delete" on storage.objects;

create policy "study images own upload"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'study-images'
  and (storage.foldername(name))[2] = auth.uid()::text
);

create policy "study images own update"
on storage.objects for update to authenticated
using (
  bucket_id = 'study-images'
  and (storage.foldername(name))[2] = auth.uid()::text
)
with check (
  bucket_id = 'study-images'
  and (storage.foldername(name))[2] = auth.uid()::text
);

create policy "study images own delete"
on storage.objects for delete to authenticated
using (
  bucket_id = 'study-images'
  and (storage.foldername(name))[2] = auth.uid()::text
);
