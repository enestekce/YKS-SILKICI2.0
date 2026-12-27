-- Bir kez çalıştır. Veri silmez.
alter table public.user_presence add column if not exists timer_until timestamptz;
drop policy if exists "channel members read presence" on public.community_presence;
create policy "channel members read presence" on public.community_presence for select to authenticated
using (user_id=auth.uid() or exists(select 1 from public.channel_members m where m.user_id=community_presence.user_id and public.is_channel_member(m.channel_id)));
