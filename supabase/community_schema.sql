-- ZERFIC MEDIA Community schema v2
-- Run this entire script once in Supabase Dashboard > SQL Editor > New query.
create extension if not exists pgcrypto;

create table if not exists public.community_profiles(
 user_id uuid primary key references auth.users(id) on delete cascade,
 display_name text not null default 'ZERFIC Member' check(char_length(display_name) between 1 and 60),
 country text not null default '' check(char_length(country)<=80),
 interests text not null default '' check(char_length(interests)<=300),
 created_at timestamptz not null default now()
);
create table if not exists public.community_posts(
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references auth.users(id) on delete cascade,
 body text not null check(char_length(body) between 1 and 5000),
 category text not null default 'Discussion' check(char_length(category)<=40),
 created_at timestamptz not null default now(),
 updated_at timestamptz
);
create table if not exists public.community_comments(
 id uuid primary key default gen_random_uuid(),
 post_id uuid not null references public.community_posts(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 body text not null check(char_length(body) between 1 and 2000),
 created_at timestamptz not null default now()
);
create table if not exists public.community_likes(
 post_id uuid not null references public.community_posts(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 created_at timestamptz not null default now(),
 primary key(post_id,user_id)
);
create table if not exists public.community_friend_requests(
 id uuid primary key default gen_random_uuid(),
 sender_id uuid not null references auth.users(id) on delete cascade,
 receiver_id uuid not null references auth.users(id) on delete cascade,
 status text not null default 'pending' check(status in ('pending','accepted','declined')),
 created_at timestamptz not null default now(),
 responded_at timestamptz,
 check(sender_id<>receiver_id),
 unique(sender_id,receiver_id)
);
alter table public.community_friend_requests add column if not exists responded_at timestamptz;
alter table public.community_friend_requests drop constraint if exists community_friend_requests_sender_id_receiver_id_key;
create unique index if not exists community_friend_requests_one_pending on public.community_friend_requests(sender_id,receiver_id) where status='pending';

create table if not exists public.community_friendships(
 id uuid primary key default gen_random_uuid(),
 user_a uuid not null references auth.users(id) on delete cascade,
 user_b uuid not null references auth.users(id) on delete cascade,
 created_at timestamptz not null default now(),
 check(user_a<user_b),
 unique(user_a,user_b)
);
create table if not exists public.community_messages(
 id uuid primary key default gen_random_uuid(),
 sender_id uuid not null references auth.users(id) on delete cascade,
 receiver_id uuid not null references auth.users(id) on delete cascade,
 body text not null check(char_length(body) between 1 and 4000),
 created_at timestamptz not null default now(),
 check(sender_id<>receiver_id)
);
create table if not exists public.community_saved_posts(
 user_id uuid not null references auth.users(id) on delete cascade,
 post_id uuid not null references public.community_posts(id) on delete cascade,
 created_at timestamptz not null default now(),
 primary key(user_id,post_id)
);
create table if not exists public.community_blocks(
 blocker_id uuid not null references auth.users(id) on delete cascade,
 blocked_id uuid not null references auth.users(id) on delete cascade,
 created_at timestamptz not null default now(),
 primary key(blocker_id,blocked_id),
 check(blocker_id<>blocked_id)
);
create table if not exists public.community_reports(
 id uuid primary key default gen_random_uuid(),
 reporter_id uuid not null references auth.users(id) on delete cascade,
 target_user_id uuid references auth.users(id) on delete set null,
 post_id uuid references public.community_posts(id) on delete set null,
 reason text not null check(char_length(reason) between 3 and 1000),
 status text not null default 'pending' check(status in ('pending','reviewed','resolved')),
 created_at timestamptz not null default now(),
 check(target_user_id is not null or post_id is not null)
);

create or replace function public.zerfic_profile_on_signup()
returns trigger language plpgsql security definer set search_path=public
as $$
begin
 insert into public.community_profiles(user_id,display_name,country)
 values(new.id,coalesce(nullif(new.raw_user_meta_data->>'display_name',''),'ZERFIC Member'),
        coalesce(new.raw_user_meta_data->>'country',''))
 on conflict(user_id) do nothing;
 return new;
end;
$$;
drop trigger if exists zerfic_auth_profile on auth.users;
create trigger zerfic_auth_profile after insert on auth.users
for each row execute function public.zerfic_profile_on_signup();

create or replace function public.zerfic_accept_friend_request()
returns trigger language plpgsql security definer set search_path=public
as $$
begin
 if new.status='accepted' and old.status='pending' then
  insert into public.community_friendships(user_a,user_b)
  values(least(new.sender_id,new.receiver_id),greatest(new.sender_id,new.receiver_id))
  on conflict(user_a,user_b) do nothing;
  new.responded_at=now();
 elsif new.status in ('declined') and old.status='pending' then
  new.responded_at=now();
 end if;
 return new;
end;
$$;
drop trigger if exists zerfic_friend_accepted on public.community_friend_requests;
create trigger zerfic_friend_accepted before update of status on public.community_friend_requests
for each row execute function public.zerfic_accept_friend_request();

create or replace function public.zerfic_guard_friend_request()
returns trigger language plpgsql set search_path=public
as $$
begin
 if new.sender_id<>old.sender_id or new.receiver_id<>old.receiver_id or old.status<>'pending'
    or new.status not in ('accepted','declined') then
  raise exception 'Invalid friend request update';
 end if;
 return new;
end;
$$;
drop trigger if exists zerfic_friend_request_guard on public.community_friend_requests;
create trigger zerfic_friend_request_guard before update on public.community_friend_requests
for each row execute function public.zerfic_guard_friend_request();

create or replace function public.zerfic_pair_blocked(a uuid,b uuid)
returns boolean language sql stable security definer set search_path=public
as $
 select exists(
  select 1 from public.community_blocks
  where (blocker_id=a and blocked_id=b) or (blocker_id=b and blocked_id=a)
 );
$;
revoke all on function public.zerfic_pair_blocked(uuid,uuid) from public;
grant execute on function public.zerfic_pair_blocked(uuid,uuid) to authenticated;

alter table public.community_profiles enable row level security;
alter table public.community_posts enable row level security;
alter table public.community_comments enable row level security;
alter table public.community_likes enable row level security;
alter table public.community_friend_requests enable row level security;
alter table public.community_friendships enable row level security;
alter table public.community_messages enable row level security;
alter table public.community_saved_posts enable row level security;
alter table public.community_blocks enable row level security;
alter table public.community_reports enable row level security;

drop policy if exists "zerfic_profiles_read" on public.community_profiles;
create policy "zerfic_profiles_read" on public.community_profiles for select to authenticated using(true);
drop policy if exists "zerfic_profiles_update" on public.community_profiles;
create policy "zerfic_profiles_update" on public.community_profiles for update to authenticated using(auth.uid()=user_id) with check(auth.uid()=user_id);

drop policy if exists "zerfic_posts_read" on public.community_posts;
create policy "zerfic_posts_read" on public.community_posts for select to authenticated using(true);
drop policy if exists "zerfic_posts_insert" on public.community_posts;
create policy "zerfic_posts_insert" on public.community_posts for insert to authenticated with check(auth.uid()=user_id);
drop policy if exists "zerfic_posts_update" on public.community_posts;
create policy "zerfic_posts_update" on public.community_posts for update to authenticated using(auth.uid()=user_id) with check(auth.uid()=user_id);
drop policy if exists "zerfic_posts_delete" on public.community_posts;
create policy "zerfic_posts_delete" on public.community_posts for delete to authenticated using(auth.uid()=user_id);

drop policy if exists "zerfic_comments_read" on public.community_comments;
create policy "zerfic_comments_read" on public.community_comments for select to authenticated using(true);
drop policy if exists "zerfic_comments_insert" on public.community_comments;
create policy "zerfic_comments_insert" on public.community_comments for insert to authenticated with check(auth.uid()=user_id);
drop policy if exists "zerfic_comments_delete" on public.community_comments;
create policy "zerfic_comments_delete" on public.community_comments for delete to authenticated using(auth.uid()=user_id);

drop policy if exists "zerfic_likes_read" on public.community_likes;
create policy "zerfic_likes_read" on public.community_likes for select to authenticated using(true);
drop policy if exists "zerfic_likes_insert" on public.community_likes;
create policy "zerfic_likes_insert" on public.community_likes for insert to authenticated with check(auth.uid()=user_id);
drop policy if exists "zerfic_likes_delete" on public.community_likes;
create policy "zerfic_likes_delete" on public.community_likes for delete to authenticated using(auth.uid()=user_id);

drop policy if exists "zerfic_requests_read" on public.community_friend_requests;
create policy "zerfic_requests_read" on public.community_friend_requests for select to authenticated using(auth.uid()=sender_id or auth.uid()=receiver_id);
drop policy if exists "zerfic_requests_insert" on public.community_friend_requests;
create policy "zerfic_requests_insert" on public.community_friend_requests for insert to authenticated
with check(auth.uid()=sender_id and not public.zerfic_pair_blocked(auth.uid(),receiver_id));
drop policy if exists "zerfic_requests_update" on public.community_friend_requests;
create policy "zerfic_requests_update" on public.community_friend_requests for update to authenticated
using(auth.uid()=receiver_id and status='pending') with check(auth.uid()=receiver_id and status in ('accepted','declined'));

drop policy if exists "zerfic_friendships_read" on public.community_friendships;
create policy "zerfic_friendships_read" on public.community_friendships for select to authenticated using(auth.uid()=user_a or auth.uid()=user_b);

drop policy if exists "zerfic_messages_read" on public.community_messages;
create policy "zerfic_messages_read" on public.community_messages for select to authenticated
using((auth.uid()=sender_id or auth.uid()=receiver_id) and exists(
 select 1 from public.community_friendships f
 where (f.user_a=least(sender_id,receiver_id) and f.user_b=greatest(sender_id,receiver_id))
) and not public.zerfic_pair_blocked(sender_id,receiver_id));
drop policy if exists "zerfic_messages_insert" on public.community_messages;
create policy "zerfic_messages_insert" on public.community_messages for insert to authenticated
with check(auth.uid()=sender_id and exists(
 select 1 from public.community_friendships f
 where f.user_a=least(sender_id,receiver_id) and f.user_b=greatest(sender_id,receiver_id)
) and not exists(select 1 from public.community_blocks b where
 (b.blocker_id=sender_id and b.blocked_id=receiver_id) or (b.blocker_id=receiver_id and b.blocked_id=sender_id)));

drop policy if exists "zerfic_saved_read" on public.community_saved_posts;
create policy "zerfic_saved_read" on public.community_saved_posts for select to authenticated using(auth.uid()=user_id);
drop policy if exists "zerfic_saved_insert" on public.community_saved_posts;
create policy "zerfic_saved_insert" on public.community_saved_posts for insert to authenticated with check(auth.uid()=user_id);
drop policy if exists "zerfic_saved_delete" on public.community_saved_posts;
create policy "zerfic_saved_delete" on public.community_saved_posts for delete to authenticated using(auth.uid()=user_id);

drop policy if exists "zerfic_blocks_read" on public.community_blocks;
create policy "zerfic_blocks_read" on public.community_blocks for select to authenticated using(auth.uid()=blocker_id);
drop policy if exists "zerfic_blocks_insert" on public.community_blocks;
create policy "zerfic_blocks_insert" on public.community_blocks for insert to authenticated with check(auth.uid()=blocker_id);
drop policy if exists "zerfic_blocks_delete" on public.community_blocks;
create policy "zerfic_blocks_delete" on public.community_blocks for delete to authenticated using(auth.uid()=blocker_id);

drop policy if exists "zerfic_reports_insert" on public.community_reports;
create policy "zerfic_reports_insert" on public.community_reports for insert to authenticated with check(auth.uid()=reporter_id);
drop policy if exists "zerfic_reports_read_own" on public.community_reports;
create policy "zerfic_reports_read_own" on public.community_reports for select to authenticated using(auth.uid()=reporter_id);

-- Explicit grants for the Supabase authenticated role; RLS remains the access boundary.
revoke all on public.community_profiles,public.community_posts,public.community_comments,
 public.community_likes,public.community_friend_requests,public.community_friendships,
 public.community_messages,public.community_saved_posts,public.community_blocks,
 public.community_reports from anon;
grant select,insert,update,delete on public.community_profiles,public.community_posts,
 public.community_comments,public.community_likes,public.community_friend_requests,
 public.community_friendships,public.community_messages,public.community_saved_posts,
 public.community_blocks,public.community_reports to authenticated;
