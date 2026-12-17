-- ZERFIC community security/performance hardening
-- Applied to the connected Supabase project on 2026-12-17.
-- Safe to run on the existing community schema; does not recreate or delete user data.

CREATE SCHEMA IF NOT EXISTS private;
REVOKE ALL ON SCHEMA private FROM PUBLIC, anon;
GRANT USAGE ON SCHEMA private TO authenticated;

CREATE OR REPLACE FUNCTION private.zerfic_pair_blocked(a uuid, b uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND ((SELECT auth.uid()) = a OR (SELECT auth.uid()) = b)
    AND EXISTS (
      SELECT 1
      FROM public.community_blocks AS cb
      WHERE (cb.blocker_id = a AND cb.blocked_id = b)
         OR (cb.blocker_id = b AND cb.blocked_id = a)
    );
$function$;
REVOKE ALL ON FUNCTION private.zerfic_pair_blocked(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.zerfic_pair_blocked(uuid, uuid) TO authenticated;

-- Keep the legacy public helper inaccessible; community policies use private helper.
REVOKE ALL ON FUNCTION public.zerfic_pair_blocked(uuid, uuid) FROM PUBLIC, anon, authenticated;

-- Foreign-key lookup indexes.
CREATE INDEX IF NOT EXISTS community_blocks_blocked_id_idx ON public.community_blocks(blocked_id);
CREATE INDEX IF NOT EXISTS community_comments_post_id_idx ON public.community_comments(post_id);
CREATE INDEX IF NOT EXISTS community_comments_user_id_idx ON public.community_comments(user_id);
CREATE INDEX IF NOT EXISTS community_friend_requests_receiver_id_idx ON public.community_friend_requests(receiver_id);
CREATE INDEX IF NOT EXISTS community_friendships_user_b_idx ON public.community_friendships(user_b);
CREATE INDEX IF NOT EXISTS community_likes_user_id_idx ON public.community_likes(user_id);
CREATE INDEX IF NOT EXISTS community_messages_receiver_id_idx ON public.community_messages(receiver_id);
CREATE INDEX IF NOT EXISTS community_messages_sender_id_idx ON public.community_messages(sender_id);
CREATE INDEX IF NOT EXISTS community_posts_user_id_idx ON public.community_posts(user_id);
CREATE INDEX IF NOT EXISTS community_reports_post_id_idx ON public.community_reports(post_id);
CREATE INDEX IF NOT EXISTS community_reports_reporter_id_idx ON public.community_reports(reporter_id);
CREATE INDEX IF NOT EXISTS community_reports_target_user_id_idx ON public.community_reports(target_user_id);
CREATE INDEX IF NOT EXISTS community_saved_posts_post_id_idx ON public.community_saved_posts(post_id);

-- RLS policies: evaluate auth.uid() once per statement and enforce blocks in both directions.
DROP POLICY IF EXISTS zerfic_blocks_read ON public.community_blocks;
CREATE POLICY zerfic_blocks_read ON public.community_blocks FOR SELECT TO authenticated
USING ((SELECT auth.uid()) = blocker_id);
DROP POLICY IF EXISTS zerfic_blocks_insert ON public.community_blocks;
CREATE POLICY zerfic_blocks_insert ON public.community_blocks FOR INSERT TO authenticated
WITH CHECK ((SELECT auth.uid()) = blocker_id);
DROP POLICY IF EXISTS zerfic_blocks_delete ON public.community_blocks;
CREATE POLICY zerfic_blocks_delete ON public.community_blocks FOR DELETE TO authenticated
USING ((SELECT auth.uid()) = blocker_id);

DROP POLICY IF EXISTS zerfic_comments_read ON public.community_comments;
CREATE POLICY zerfic_comments_read ON public.community_comments FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS zerfic_comments_insert ON public.community_comments;
CREATE POLICY zerfic_comments_insert ON public.community_comments FOR INSERT TO authenticated
WITH CHECK ((SELECT auth.uid()) = user_id);
DROP POLICY IF EXISTS zerfic_comments_delete ON public.community_comments;
CREATE POLICY zerfic_comments_delete ON public.community_comments FOR DELETE TO authenticated
USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS zerfic_requests_read ON public.community_friend_requests;
CREATE POLICY zerfic_requests_read ON public.community_friend_requests FOR SELECT TO authenticated
USING ((SELECT auth.uid()) = sender_id OR (SELECT auth.uid()) = receiver_id);
DROP POLICY IF EXISTS zerfic_requests_insert ON public.community_friend_requests;
CREATE POLICY zerfic_requests_insert ON public.community_friend_requests FOR INSERT TO authenticated
WITH CHECK ((SELECT auth.uid()) = sender_id AND NOT private.zerfic_pair_blocked((SELECT auth.uid()), receiver_id));
DROP POLICY IF EXISTS zerfic_requests_update ON public.community_friend_requests;
CREATE POLICY zerfic_requests_update ON public.community_friend_requests FOR UPDATE TO authenticated
USING ((SELECT auth.uid()) = receiver_id AND status = 'pending')
WITH CHECK ((SELECT auth.uid()) = receiver_id AND status IN ('accepted', 'declined'));

DROP POLICY IF EXISTS zerfic_friendships_read ON public.community_friendships;
CREATE POLICY zerfic_friendships_read ON public.community_friendships FOR SELECT TO authenticated
USING ((SELECT auth.uid()) = user_a OR (SELECT auth.uid()) = user_b);

DROP POLICY IF EXISTS zerfic_likes_read ON public.community_likes;
CREATE POLICY zerfic_likes_read ON public.community_likes FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS zerfic_likes_insert ON public.community_likes;
CREATE POLICY zerfic_likes_insert ON public.community_likes FOR INSERT TO authenticated
WITH CHECK ((SELECT auth.uid()) = user_id);
DROP POLICY IF EXISTS zerfic_likes_delete ON public.community_likes;
CREATE POLICY zerfic_likes_delete ON public.community_likes FOR DELETE TO authenticated
USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS zerfic_messages_read ON public.community_messages;
CREATE POLICY zerfic_messages_read ON public.community_messages FOR SELECT TO authenticated
USING (
  ((SELECT auth.uid()) = sender_id OR (SELECT auth.uid()) = receiver_id)
  AND EXISTS (
    SELECT 1 FROM public.community_friendships AS f
    WHERE f.user_a = LEAST(community_messages.sender_id, community_messages.receiver_id)
      AND f.user_b = GREATEST(community_messages.sender_id, community_messages.receiver_id)
  )
  AND NOT private.zerfic_pair_blocked(sender_id, receiver_id)
);
DROP POLICY IF EXISTS zerfic_messages_insert ON public.community_messages;
CREATE POLICY zerfic_messages_insert ON public.community_messages FOR INSERT TO authenticated
WITH CHECK (
  (SELECT auth.uid()) = sender_id
  AND EXISTS (
    SELECT 1 FROM public.community_friendships AS f
    WHERE f.user_a = LEAST(community_messages.sender_id, community_messages.receiver_id)
      AND f.user_b = GREATEST(community_messages.sender_id, community_messages.receiver_id)
  )
  AND NOT private.zerfic_pair_blocked(sender_id, receiver_id)
);

DROP POLICY IF EXISTS zerfic_posts_read ON public.community_posts;
CREATE POLICY zerfic_posts_read ON public.community_posts FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS zerfic_posts_insert ON public.community_posts;
CREATE POLICY zerfic_posts_insert ON public.community_posts FOR INSERT TO authenticated
WITH CHECK ((SELECT auth.uid()) = user_id);
DROP POLICY IF EXISTS zerfic_posts_update ON public.community_posts;
CREATE POLICY zerfic_posts_update ON public.community_posts FOR UPDATE TO authenticated
USING ((SELECT auth.uid()) = user_id) WITH CHECK ((SELECT auth.uid()) = user_id);
DROP POLICY IF EXISTS zerfic_posts_delete ON public.community_posts;
CREATE POLICY zerfic_posts_delete ON public.community_posts FOR DELETE TO authenticated
USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS zerfic_profiles_read ON public.community_profiles;
CREATE POLICY zerfic_profiles_read ON public.community_profiles FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS zerfic_profiles_update ON public.community_profiles;
CREATE POLICY zerfic_profiles_update ON public.community_profiles FOR UPDATE TO authenticated
USING ((SELECT auth.uid()) = user_id) WITH CHECK ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS zerfic_reports_insert ON public.community_reports;
CREATE POLICY zerfic_reports_insert ON public.community_reports FOR INSERT TO authenticated
WITH CHECK ((SELECT auth.uid()) = reporter_id);
DROP POLICY IF EXISTS zerfic_reports_read_own ON public.community_reports;
CREATE POLICY zerfic_reports_read_own ON public.community_reports FOR SELECT TO authenticated
USING ((SELECT auth.uid()) = reporter_id);

DROP POLICY IF EXISTS zerfic_saved_read ON public.community_saved_posts;
CREATE POLICY zerfic_saved_read ON public.community_saved_posts FOR SELECT TO authenticated
USING ((SELECT auth.uid()) = user_id);
DROP POLICY IF EXISTS zerfic_saved_insert ON public.community_saved_posts;
CREATE POLICY zerfic_saved_insert ON public.community_saved_posts FOR INSERT TO authenticated
WITH CHECK ((SELECT auth.uid()) = user_id);
DROP POLICY IF EXISTS zerfic_saved_delete ON public.community_saved_posts;
CREATE POLICY zerfic_saved_delete ON public.community_saved_posts FOR DELETE TO authenticated
USING ((SELECT auth.uid()) = user_id);

-- Harden SECURITY DEFINER trigger functions with an empty search_path.
CREATE OR REPLACE FUNCTION public.zerfic_profile_on_signup()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  INSERT INTO public.community_profiles (user_id, display_name, country)
  VALUES (
    NEW.id,
    LEFT(COALESCE(NULLIF(BTRIM(NEW.raw_user_meta_data ->> 'display_name'), ''), 'ZERFIC Member'), 60),
    LEFT(COALESCE(NEW.raw_user_meta_data ->> 'country', ''), 80)
  )
  ON CONFLICT (user_id) DO NOTHING;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.zerfic_accept_friend_request()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
BEGIN
  IF NEW.status = 'accepted' AND OLD.status = 'pending' THEN
    IF private.zerfic_pair_blocked(NEW.sender_id, NEW.receiver_id) THEN
      RAISE EXCEPTION 'Cannot accept a friend request while either user has blocked the other';
    END IF;
    INSERT INTO public.community_friendships (user_a, user_b)
    VALUES (LEAST(NEW.sender_id, NEW.receiver_id), GREATEST(NEW.sender_id, NEW.receiver_id))
    ON CONFLICT (user_a, user_b) DO NOTHING;
    NEW.responded_at := now();
  ELSIF NEW.status = 'declined' AND OLD.status = 'pending' THEN
    NEW.responded_at := now();
  END IF;
  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.zerfic_guard_friend_request()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $function$
BEGIN
  IF NEW.sender_id <> OLD.sender_id
     OR NEW.receiver_id <> OLD.receiver_id
     OR OLD.status <> 'pending'
     OR NEW.status NOT IN ('accepted', 'declined') THEN
    RAISE EXCEPTION 'Invalid friend request update';
  END IF;
  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION public.zerfic_profile_on_signup() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.zerfic_accept_friend_request() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.zerfic_guard_friend_request() FROM PUBLIC, anon, authenticated;

-- Remove unnecessary elevated table privileges; ordinary CRUD remains governed by RLS.
REVOKE TRUNCATE, REFERENCES, TRIGGER ON
  public.community_blocks, public.community_comments, public.community_friend_requests,
  public.community_friendships, public.community_likes, public.community_messages,
  public.community_posts, public.community_profiles, public.community_reports,
  public.community_saved_posts
FROM anon, authenticated;
