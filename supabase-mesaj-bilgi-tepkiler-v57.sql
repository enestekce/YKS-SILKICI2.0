-- Mesaj bilgisi (iletildi / görüldü) ve emoji tepkileri.
-- Veri silmez. Supabase SQL Editor'de bir kez çalıştır.

create table if not exists public.message_receipts (
  scope text not null check (scope in ('general','direct','room')),
  message_id uuid not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  delivered_at timestamptz not null default now(),
  read_at timestamptz,
  primary key (scope, message_id, user_id)
);

create table if not exists public.message_reactions (
  scope text not null check (scope in ('general','direct','room')),
  message_id uuid not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  emoji text not null check (char_length(emoji) <= 16),
  created_at timestamptz not null default now(),
  primary key (scope, message_id, user_id)
);

create index if not exists message_receipts_message_idx on public.message_receipts(scope, message_id);
create index if not exists message_reactions_message_idx on public.message_reactions(scope, message_id);

create or replace function public.can_view_chat_item(p_scope text, p_message_id uuid)
returns boolean language sql security definer set search_path = public stable as $$
  select case p_scope
    when 'general' then exists (select 1 from public.general_messages where id = p_message_id)
    when 'direct' then exists (select 1 from public.direct_messages where id = p_message_id and (sender_id = auth.uid() or recipient_id = auth.uid()))
    when 'room' then exists (
      select 1 from public.room_messages rm
      join public.study_rooms sr on sr.id = rm.room_id
      where rm.id = p_message_id and public.is_channel_member(sr.channel_id)
    )
    else false
  end;
$$;
grant execute on function public.can_view_chat_item(text,uuid) to authenticated;

alter table public.message_receipts enable row level security;
alter table public.message_reactions enable row level security;

drop policy if exists "chat receipts visible to participants" on public.message_receipts;
drop policy if exists "users add own chat receipts" on public.message_receipts;
drop policy if exists "users update own chat receipts" on public.message_receipts;
create policy "chat receipts visible to participants" on public.message_receipts for select to authenticated using (public.can_view_chat_item(scope,message_id));
create policy "users add own chat receipts" on public.message_receipts for insert to authenticated with check (user_id=auth.uid() and public.can_view_chat_item(scope,message_id));
create policy "users update own chat receipts" on public.message_receipts for update to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid());

drop policy if exists "chat reactions visible to participants" on public.message_reactions;
drop policy if exists "users manage own chat reactions" on public.message_reactions;
create policy "chat reactions visible to participants" on public.message_reactions for select to authenticated using (public.can_view_chat_item(scope,message_id));
create policy "users manage own chat reactions" on public.message_reactions for all to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid() and public.can_view_chat_item(scope,message_id));
