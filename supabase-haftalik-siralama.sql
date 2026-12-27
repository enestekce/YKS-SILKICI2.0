-- Bir kez çalıştır. Mevcut veriyi silmez.
create table if not exists public.weekly_study (
  user_id uuid not null references auth.users(id) on delete cascade,
  week_start date not null,
  minutes integer not null default 0 check (minutes between 0 and 10080),
  primary key (user_id, week_start)
);
alter table public.weekly_study enable row level security;
drop policy if exists "weekly read by channel mates" on public.weekly_study;
create policy "weekly read by channel mates" on public.weekly_study for select to authenticated
using (user_id=auth.uid() or exists(select 1 from public.channel_members m where m.user_id=weekly_study.user_id and public.is_channel_member(m.channel_id)));
drop policy if exists "weekly manage own" on public.weekly_study;
create policy "weekly manage own" on public.weekly_study for all to authenticated
using (user_id=auth.uid()) with check (user_id=auth.uid());
