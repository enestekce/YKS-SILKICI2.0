-- Bir kez, tamamını çalıştır. Hiçbir kullanıcı verisini silmez.
create or replace function public.yks_load_account_data(p_token text)
returns jsonb language plpgsql security definer set search_path=public as $$
declare v_id uuid; v jsonb;
begin
  v_id:=public.yks_session_account(p_token);
  if v_id is null then raise exception 'Oturumun sona ermiş.'; end if;
  select jsonb_build_object('data',data,'updated_at',updated_at) into v from public.yks_account_data where account_id=v_id;
  return v;
end; $$;
grant execute on function public.yks_load_account_data(text) to anon,authenticated;

create index if not exists yks_session_token_idx on public.yks_account_sessions(token_hash);
create or replace function public.yks_new_session(p_account_id uuid)
returns text language plpgsql security definer set search_path=public as $$
declare v_token text:=encode(extensions.gen_random_bytes(32),'hex');
begin
  delete from public.yks_account_sessions where expires_at<now();
  insert into public.yks_account_sessions(account_id,token_hash) values(p_account_id,encode(extensions.digest(v_token,'sha256'),'hex'));
  return v_token;
end; $$;
create or replace function public.yks_session_account(p_token text)
returns uuid language sql security definer set search_path=public stable as $$
  select coalesce(
    (select account_id from public.yks_account_sessions where token_hash=encode(extensions.digest(p_token,'sha256'),'hex') and expires_at>now()),
    (select account_id from public.yks_account_sessions where token_hash like '$2%' and expires_at>now() and extensions.crypt(p_token,token_hash)=token_hash limit 1));
$$;
revoke execute on function public.yks_new_session(uuid), public.yks_session_account(text) from public,anon,authenticated;

create or replace function public.join_channel_by_invite(p_code text)
returns uuid language plpgsql security definer set search_path=public as $$
declare target_id uuid;
begin
  select id into target_id from public.channels where invite_code=trim(p_code) and privacy<>'private';
  if target_id is null then raise exception 'Davet kodu geçersiz.'; end if;
  insert into public.channel_members(channel_id,user_id,role) values(target_id,auth.uid(),'member') on conflict do nothing;
  return target_id;
end; $$;

drop policy if exists "friend requests sender insert" on public.friend_requests;
drop policy if exists "friend requests recipient update" on public.friend_requests;
