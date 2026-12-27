-- Canlı Pomodoro / Kronometre eşitlemesi için bir kez çalıştır.
-- Veri silmez; yalnızca eksik sayaç alanlarını ve canlı güncelleme yayınını ekler.

alter table public.community_presence
  add column if not exists state text not null default 'idle'
  check (state in ('idle', 'active', 'paused'));

alter table public.community_presence
  add column if not exists elapsed_seconds integer not null default 0;

alter table public.community_presence replica identity full;

do $$
begin
  alter publication supabase_realtime add table public.community_presence;
exception
  when duplicate_object then null;
end $$;
