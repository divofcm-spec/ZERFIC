-- ZERFIC MEDIA community schema. Run in Supabase > SQL Editor.
create extension if not exists pgcrypto;
create table if not exists public.community_profiles(user_id uuid primary key references auth.users(id) on delete cascade,display_name text not null default 'ZERFIC Member',country text not null default '',interests text not null default '',created_at timestamptz not null default now());
create table if not exists public.community_posts(id uuid primary key default gen_random_uuid(),user_id uuid not null references auth.users(id) on delete cascade,body text not null check(char_length(body) between 1 and 5000),category text not null default 'Discussion',created_at timestamptz not null default now());
create table if not exists public.community_comments(id uuid primary key default gen_random_uuid(),post_id uuid not null references public.community_posts(id) on delete cascade,user_id uuid not null references auth.users(id) on delete cascade,body text not null check(char_length(body) between 1 and 2000),created_at timestamptz not null default now());
create table if not exists public.community_likes(post_id uuid not null references public.community_posts(id) on delete cascade,user_id uuid not null references auth.users(id) on delete cascade,created_at timestamptz not null default now(),primary key(post_id,user_id));
create table if not exists public.community_friend_requests(id uuid primary key default gen_random_uuid(),sender_id uuid not null references auth.users(id) on delete cascade,receiver_id uuid not null references auth.users(id) on delete cascade,status text not null default 'pending' check(status in ('pending','accepted','declined')),created_at timestamptz not null default now(),check(sender_id<>receiver_id),unique(sender_id,receiver_id));
create table if not exists public.community_friendships(id uuid primary key default gen_random_uuid(),user_a uuid not null references auth.users(id) on delete cascade,user_b uuid not null references auth.users(id) on delete cascade,created_at timestamptz not null default now(),check(user_a<>user_b),unique(user_a,user_b));
create table if not exists public.community_messages(id uuid primary key default gen_random_uuid(),sender_id uuid not null references auth.users(id) on delete cascade,receiver_id uuid not null references auth.users(id) on delete cascade,body text not null check(char_length(body) between 1 and 4000),created_at timestamptz not null default now(),check(sender_id<>receiver_id));

create or replace function public.zerfic_profile_on_signup() returns trigger language plpgsql security definer set search_path=public as $$
begin insert into public.community_profiles(user_id,display_name,country,interests) values(new.id,coalesce(new.raw_user_meta_data->>'display_name','ZERFIC Member'),coalesce(new.raw_user_meta_data->>'country',''),coalesce(new.raw_user_meta_data->>'interests','')) on conflict(user_id) do nothing; return new; end; $$;
drop trigger if exists zerfic_auth_profile on auth.users;
create trigger zerfic_auth_profile after insert on auth.users for each row execute procedure public.zerfic_profile_on_signup();

create or replace function public.zerfic_accept_friend_request() returns trigger language plpgsql security definer set search_path=public as $$
begin if new.status='accepted' and old.status='pending' then insert into public.community_friendships(user_a,user_b) values(least(new.sender_id,new.receiver_id),greatest(new.sender_id,new.receiver_id)) on conflict(user_a,user_b) do nothing; end if; return new; end; $$;
drop trigger if exists zerfic_friend_accepted on public.community_friend_requests;
create trigger zerfic_friend_accepted after update of status on public.community_friend_requests for each row execute procedure public.zerfic_accept_friend_request();

alter table public.community_profiles enable row level security;
alter table public.community_posts enable row level security;
alter table public.community_comments enable row level security;
alter table public.community_likes enable row level security;
alter table public.community_friend_requests enable row level security;
alter table public.community_friendships enable row level security;
alter table public.community_messages enable row level security;

drop policy if exists "profiles visible to signed in" on public.community_profiles;
create policy "profiles visible to signed in" on public.community_profiles for select to authenticated using(true);
drop policy if exists "profile owner updates" on public.community_profiles;
create policy "profile owner updates" on public.community_profiles for update to authenticated using(auth.uid()=user_id) with check(auth.uid()=user_id);
drop policy if exists "posts visible to signed in" on public.community_posts;
create policy "posts visible to signed in" on public.community_posts for select to authenticated using(true);
drop policy if exists "members create own posts" on public.community_posts;
create policy "members create own posts" on public.community_posts for insert to authenticated with check(auth.uid()=user_id);
drop policy if exists "authors edit own posts" on public.community_posts;
create policy "authors edit own posts" on public.community_posts for update to authenticated using(auth.uid()=user_id) with check(auth.uid()=user_id);
drop policy if exists "authors delete own posts" on public.community_posts;
create policy "authors delete own posts" on public.community_posts for delete to authenticated using(auth.uid()=user_id);
drop policy if exists "comments visible to signed in" on public.community_comments;
create policy "comments visible to signed in" on public.community_comments for select to authenticated using(true);
drop policy if exists "members comment as self" on public.community_comments;
create policy "members comment as self" on public.community_comments for insert to authenticated with check(auth.uid()=user_id);
drop policy if exists "authors delete own comments" on public.community_comments;
create policy "authors delete own comments" on public.community_comments for delete to authenticated using(auth.uid()=user_id);
drop policy if exists "likes visible to signed in" on public.community_likes;
create policy "likes visible to signed in" on public.community_likes for select to authenticated using(true);
drop policy if exists "members like as self" on public.community_likes;
create policy "members like as self" on public.community_likes for insert to authenticated with check(auth.uid()=user_id);
drop policy if exists "members unlike as self" on public.community_likes;
create policy "members unlike as self" on public.community_likes for delete to authenticated using(auth.uid()=user_id);
drop policy if exists "participants view friend requests" on public.community_friend_requests;
create policy "participants view friend requests" on public.community_friend_requests for select to authenticated using(auth.uid()=sender_id or auth.uid()=receiver_id);
drop policy if exists "sender creates request" on public.community_friend_requests;
create policy "sender creates request" on public.community_friend_requests for insert to authenticated with check(auth.uid()=sender_id);
drop policy if exists "receiver responds request" on public.community_friend_requests;
create policy "receiver responds request" on public.community_friend_requests for update to authenticated using(auth.uid()=receiver_id) with check(auth.uid()=receiver_id and status in ('accepted','declined'));
drop policy if exists "friends visible to members" on public.community_friendships;
create policy "friends visible to members" on public.community_friendships for select to authenticated using(auth.uid()=user_a or auth.uid()=user_b);
drop policy if exists "message participants view" on public.community_messages;
create policy "message participants view" on public.community_messages for select to authenticated using(auth.uid()=sender_id or auth.uid()=receiver_id);
drop policy if exists "sender sends message" on public.community_messages;
create policy "sender sends message" on public.community_messages for insert to authenticated with check(auth.uid()=sender_id);
