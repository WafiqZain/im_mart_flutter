


SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;


COMMENT ON SCHEMA "public" IS 'standard public schema';



CREATE EXTENSION IF NOT EXISTS "pg_stat_statements" WITH SCHEMA "extensions";






CREATE EXTENSION IF NOT EXISTS "pgcrypto" WITH SCHEMA "extensions";






CREATE EXTENSION IF NOT EXISTS "supabase_vault" WITH SCHEMA "vault";






CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA "extensions";






CREATE OR REPLACE FUNCTION "public"."admin_approve_student"("target_user_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
begin
  if not public.current_user_is_admin() then
    raise exception 'Administrator access is required.'
      using errcode = '42501';
  end if;

  update public.profiles
  set
    approval_status = 'approved',
    approved_at = now(),
    approved_by = (select auth.uid()),
    rejected_at = null,
    rejected_by = null,
    rejection_reason = null,
    updated_at = now()
  where id = target_user_id
    and role = 'student'
    and email_verified = true;

  if not found then
    raise exception 'The student account was not found or its email is not verified.';
  end if;
end;
$$;


ALTER FUNCTION "public"."admin_approve_student"("target_user_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."admin_reject_student"("target_user_id" "uuid", "reason" "text" DEFAULT NULL::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
begin
  if not public.current_user_is_admin() then
    raise exception 'Administrator access is required.'
      using errcode = '42501';
  end if;

  update public.profiles
  set
    approval_status = 'rejected',
    rejected_at = now(),
    rejected_by = (select auth.uid()),
    rejection_reason = nullif(trim(reason), ''),
    approved_at = null,
    approved_by = null,
    updated_at = now()
  where id = target_user_id
    and role = 'student';

  if not found then
    raise exception 'The student account was not found.';
  end if;
end;
$$;


ALTER FUNCTION "public"."admin_reject_student"("target_user_id" "uuid", "reason" "text") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."admin_return_student_to_pending"("target_user_id" "uuid") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
begin
  if not public.current_user_is_admin() then
    raise exception 'Administrator access is required.'
      using errcode = '42501';
  end if;

  update public.profiles
  set
    approval_status = 'pending',
    approved_at = null,
    approved_by = null,
    rejected_at = null,
    rejected_by = null,
    rejection_reason = null,
    updated_at = now()
  where id = target_user_id
    and role = 'student';

  if not found then
    raise exception 'The student account was not found.';
  end if;
end;
$$;


ALTER FUNCTION "public"."admin_return_student_to_pending"("target_user_id" "uuid") OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."current_user_is_admin"() RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
  select exists (
    select 1
    from public.profiles p
    where p.id = (select auth.uid())
      and p.role = 'admin'
      and p.approval_status = 'approved'
  );
$$;


ALTER FUNCTION "public"."current_user_is_admin"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."current_user_is_approved"() RETURNS boolean
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
  select exists (
    select 1
    from public.profiles p
    where p.id = (select auth.uid())
      and p.approval_status = 'approved'
  );
$$;


ALTER FUNCTION "public"."current_user_is_approved"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."handle_new_user"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
declare
  generated_student_id text;
begin
  generated_student_id := split_part(lower(new.email), '@', 1);

  insert into public.profiles (
    id,
    full_name,
    username,
    email,
    student_id,
    phone_number,
    role,
    approval_status,
    email_verified,
    email_verified_at
  ) values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(
      nullif(new.raw_user_meta_data ->> 'username', ''),
      generated_student_id
    ),
    lower(new.email),
    coalesce(
      nullif(new.raw_user_meta_data ->> 'student_id', ''),
      generated_student_id
    ),
    nullif(new.raw_user_meta_data ->> 'phone_number', ''),
    'student',
    'pending',
    new.email_confirmed_at is not null,
    new.email_confirmed_at
  )
  on conflict (id) do update set
    full_name = excluded.full_name,
    username = excluded.username,
    email = excluded.email,
    student_id = excluded.student_id,
    phone_number = coalesce(
      excluded.phone_number,
      public.profiles.phone_number
    ),
    email_verified = excluded.email_verified,
    email_verified_at = excluded.email_verified_at;

  return new;
end;
$$;


ALTER FUNCTION "public"."handle_new_user"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."rls_auto_enable"() RETURNS "event_trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'pg_catalog'
    AS $$
DECLARE
  cmd record;
BEGIN
  FOR cmd IN
    SELECT *
    FROM pg_event_trigger_ddl_commands()
    WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
      AND object_type IN ('table','partitioned table')
  LOOP
     IF cmd.schema_name IS NOT NULL AND cmd.schema_name IN ('public') AND cmd.schema_name NOT IN ('pg_catalog','information_schema') AND cmd.schema_name NOT LIKE 'pg_toast%' AND cmd.schema_name NOT LIKE 'pg_temp%' THEN
      BEGIN
        EXECUTE format('alter table if exists %s enable row level security', cmd.object_identity);
        RAISE LOG 'rls_auto_enable: enabled RLS on %', cmd.object_identity;
      EXCEPTION
        WHEN OTHERS THEN
          RAISE LOG 'rls_auto_enable: failed to enable RLS on %', cmd.object_identity;
      END;
     ELSE
        RAISE LOG 'rls_auto_enable: skip % (either system schema or not in enforced list: %.)', cmd.object_identity, cmd.schema_name;
     END IF;
  END LOOP;
END;
$$;


ALTER FUNCTION "public"."rls_auto_enable"() OWNER TO "postgres";


CREATE OR REPLACE FUNCTION "public"."sync_user_email_verification"() RETURNS "trigger"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
begin
  update public.profiles
  set
    email_verified = new.email_confirmed_at is not null,
    email_verified_at = new.email_confirmed_at,
    updated_at = now()
  where id = new.id;

  return new;
end;
$$;


ALTER FUNCTION "public"."sync_user_email_verification"() OWNER TO "postgres";

SET default_tablespace = '';

SET default_table_access_method = "heap";


CREATE TABLE IF NOT EXISTS "public"."categories" (
    "id" bigint NOT NULL,
    "name" "text" NOT NULL,
    "icon" "text",
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."categories" OWNER TO "postgres";


ALTER TABLE "public"."categories" ALTER COLUMN "id" ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME "public"."categories_id_seq"
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);



CREATE TABLE IF NOT EXISTS "public"."favorites" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "user_id" "uuid" NOT NULL,
    "product_id" "uuid" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."favorites" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."product_images" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "product_id" "uuid" NOT NULL,
    "image_url" "text" NOT NULL,
    "sort_order" integer DEFAULT 0 NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);


ALTER TABLE "public"."product_images" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."product_reports" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "product_id" "uuid" NOT NULL,
    "reporter_id" "uuid" NOT NULL,
    "reason" "text" NOT NULL,
    "description" "text",
    "status" "text" DEFAULT 'pending'::"text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "reviewed_at" timestamp with time zone,
    "updated_at" timestamp with time zone DEFAULT "now"(),
    "admin_notes" "text"
);


ALTER TABLE "public"."product_reports" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."products" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "seller_id" "uuid" NOT NULL,
    "category_id" bigint NOT NULL,
    "title" "text" NOT NULL,
    "description" "text" DEFAULT ''::"text" NOT NULL,
    "price" numeric(10,2) NOT NULL,
    "quantity" integer DEFAULT 1 NOT NULL,
    "condition" "text" NOT NULL,
    "meeting_location" "text",
    "pickup_method" "text" DEFAULT 'Meet-up'::"text" NOT NULL,
    "status" "text" DEFAULT 'Available'::"text" NOT NULL,
    "marketplace_type" "text" DEFAULT 'OTHERS'::"text" NOT NULL,
    "seller_display_name" "text" DEFAULT 'Unknown seller'::"text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "products_marketplace_type_check" CHECK (("marketplace_type" = ANY (ARRAY['CSR'::"text", 'ETR'::"text", 'OTHERS'::"text"]))),
    CONSTRAINT "products_price_check" CHECK (("price" >= (0)::numeric)),
    CONSTRAINT "products_quantity_check" CHECK (("quantity" > 0)),
    CONSTRAINT "products_status_check" CHECK (("status" = ANY (ARRAY['Available'::"text", 'Reserved'::"text", 'Sold'::"text"])))
);


ALTER TABLE "public"."products" OWNER TO "postgres";


CREATE TABLE IF NOT EXISTS "public"."profiles" (
    "id" "uuid" NOT NULL,
    "full_name" "text" DEFAULT ''::"text" NOT NULL,
    "username" "text" NOT NULL,
    "email" "text" NOT NULL,
    "student_id" "text" NOT NULL,
    "phone_number" "text",
    "profile_image_url" "text",
    "role" "text" DEFAULT 'student'::"text" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    "approval_status" "text" DEFAULT 'pending'::"text" NOT NULL,
    "email_verified" boolean DEFAULT false NOT NULL,
    "email_verified_at" timestamp with time zone,
    "approved_at" timestamp with time zone,
    "approved_by" "uuid",
    "rejected_at" timestamp with time zone,
    "rejected_by" "uuid",
    "rejection_reason" "text",
    CONSTRAINT "profiles_approval_status_check" CHECK (("approval_status" = ANY (ARRAY['pending'::"text", 'approved'::"text", 'rejected'::"text"]))),
    CONSTRAINT "profiles_role_check" CHECK (("role" = ANY (ARRAY['student'::"text", 'admin'::"text"])))
);


ALTER TABLE "public"."profiles" OWNER TO "postgres";


ALTER TABLE ONLY "public"."categories"
    ADD CONSTRAINT "categories_name_key" UNIQUE ("name");



ALTER TABLE ONLY "public"."categories"
    ADD CONSTRAINT "categories_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."favorites"
    ADD CONSTRAINT "favorites_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."favorites"
    ADD CONSTRAINT "favorites_user_product_unique" UNIQUE ("user_id", "product_id");



ALTER TABLE ONLY "public"."product_images"
    ADD CONSTRAINT "product_images_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."product_reports"
    ADD CONSTRAINT "product_reports_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."products"
    ADD CONSTRAINT "products_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_email_key" UNIQUE ("email");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_pkey" PRIMARY KEY ("id");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_student_id_key" UNIQUE ("student_id");



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_username_key" UNIQUE ("username");



ALTER TABLE ONLY "public"."product_reports"
    ADD CONSTRAINT "unique_listing_report" UNIQUE ("reporter_id", "product_id");



CREATE INDEX "product_images_product_idx" ON "public"."product_images" USING "btree" ("product_id");



CREATE INDEX "product_reports_product_idx" ON "public"."product_reports" USING "btree" ("product_id");



CREATE INDEX "product_reports_reporter_idx" ON "public"."product_reports" USING "btree" ("reporter_id");



CREATE INDEX "products_category_idx" ON "public"."products" USING "btree" ("category_id");



CREATE INDEX "products_marketplace_created_idx" ON "public"."products" USING "btree" ("marketplace_type", "created_at" DESC);



CREATE INDEX "products_seller_idx" ON "public"."products" USING "btree" ("seller_id");



CREATE INDEX "profiles_approval_status_idx" ON "public"."profiles" USING "btree" ("approval_status");



CREATE INDEX "profiles_email_verified_idx" ON "public"."profiles" USING "btree" ("email_verified");



CREATE INDEX "profiles_role_approval_idx" ON "public"."profiles" USING "btree" ("role", "approval_status");



ALTER TABLE ONLY "public"."favorites"
    ADD CONSTRAINT "favorites_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "public"."products"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."favorites"
    ADD CONSTRAINT "favorites_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."product_images"
    ADD CONSTRAINT "product_images_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "public"."products"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."product_reports"
    ADD CONSTRAINT "product_reports_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "public"."products"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."product_reports"
    ADD CONSTRAINT "product_reports_reporter_id_fkey" FOREIGN KEY ("reporter_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."products"
    ADD CONSTRAINT "products_category_id_fkey" FOREIGN KEY ("category_id") REFERENCES "public"."categories"("id") ON DELETE RESTRICT;



ALTER TABLE ONLY "public"."products"
    ADD CONSTRAINT "products_seller_id_fkey" FOREIGN KEY ("seller_id") REFERENCES "public"."profiles"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_approved_by_fkey" FOREIGN KEY ("approved_by") REFERENCES "public"."profiles"("id") ON DELETE SET NULL;



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_id_fkey" FOREIGN KEY ("id") REFERENCES "auth"."users"("id") ON DELETE CASCADE;



ALTER TABLE ONLY "public"."profiles"
    ADD CONSTRAINT "profiles_rejected_by_fkey" FOREIGN KEY ("rejected_by") REFERENCES "public"."profiles"("id") ON DELETE SET NULL;



CREATE POLICY "Admin can delete reports" ON "public"."product_reports" FOR DELETE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM "public"."profiles"
  WHERE (("profiles"."id" = "auth"."uid"()) AND ("profiles"."role" = 'admin'::"text")))));



CREATE POLICY "Admin can update reports" ON "public"."product_reports" FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM "public"."profiles"
  WHERE (("profiles"."id" = "auth"."uid"()) AND ("profiles"."role" = 'admin'::"text"))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM "public"."profiles"
  WHERE (("profiles"."id" = "auth"."uid"()) AND ("profiles"."role" = 'admin'::"text")))));



CREATE POLICY "Approved users can read categories" ON "public"."categories" FOR SELECT TO "authenticated" USING ("public"."current_user_is_approved"());



CREATE POLICY "Approved users can read product images" ON "public"."product_images" FOR SELECT TO "authenticated" USING ("public"."current_user_is_approved"());



CREATE POLICY "Approved users can read products" ON "public"."products" FOR SELECT TO "authenticated" USING ("public"."current_user_is_approved"());



CREATE POLICY "Approved users delete images for own products" ON "public"."product_images" FOR DELETE TO "authenticated" USING (("public"."current_user_is_approved"() AND (EXISTS ( SELECT 1
   FROM "public"."products" "p"
  WHERE (("p"."id" = "product_images"."product_id") AND ("p"."seller_id" = ( SELECT "auth"."uid"() AS "uid")))))));



CREATE POLICY "Approved users delete own favorites" ON "public"."favorites" FOR DELETE TO "authenticated" USING (("public"."current_user_is_approved"() AND ("user_id" = ( SELECT "auth"."uid"() AS "uid"))));



CREATE POLICY "Approved users delete own products" ON "public"."products" FOR DELETE TO "authenticated" USING (("public"."current_user_is_approved"() AND ("seller_id" = ( SELECT "auth"."uid"() AS "uid"))));



CREATE POLICY "Approved users insert images for own products" ON "public"."product_images" FOR INSERT TO "authenticated" WITH CHECK (("public"."current_user_is_approved"() AND (EXISTS ( SELECT 1
   FROM "public"."products" "p"
  WHERE (("p"."id" = "product_images"."product_id") AND ("p"."seller_id" = ( SELECT "auth"."uid"() AS "uid")))))));



CREATE POLICY "Approved users insert own favorites" ON "public"."favorites" FOR INSERT TO "authenticated" WITH CHECK (("public"."current_user_is_approved"() AND ("user_id" = ( SELECT "auth"."uid"() AS "uid"))));



CREATE POLICY "Approved users insert own products" ON "public"."products" FOR INSERT TO "authenticated" WITH CHECK (("public"."current_user_is_approved"() AND ("seller_id" = ( SELECT "auth"."uid"() AS "uid"))));



CREATE POLICY "Approved users read own favorites" ON "public"."favorites" FOR SELECT TO "authenticated" USING (("public"."current_user_is_approved"() AND ("user_id" = ( SELECT "auth"."uid"() AS "uid"))));



CREATE POLICY "Approved users update own editable profile fields" ON "public"."profiles" FOR UPDATE TO "authenticated" USING ((("id" = ( SELECT "auth"."uid"() AS "uid")) AND "public"."current_user_is_approved"())) WITH CHECK ((("id" = ( SELECT "auth"."uid"() AS "uid")) AND "public"."current_user_is_approved"()));



CREATE POLICY "Approved users update own products" ON "public"."products" FOR UPDATE TO "authenticated" USING (("public"."current_user_is_approved"() AND ("seller_id" = ( SELECT "auth"."uid"() AS "uid")))) WITH CHECK (("public"."current_user_is_approved"() AND ("seller_id" = ( SELECT "auth"."uid"() AS "uid"))));



CREATE POLICY "Students can submit reports" ON "public"."product_reports" FOR INSERT TO "authenticated" WITH CHECK (("auth"."uid"() = "reporter_id"));



CREATE POLICY "Students can view own reports" ON "public"."product_reports" FOR SELECT TO "authenticated" USING ((("auth"."uid"() = "reporter_id") OR (EXISTS ( SELECT 1
   FROM "public"."profiles"
  WHERE (("profiles"."id" = "auth"."uid"()) AND ("profiles"."role" = 'admin'::"text"))))));



CREATE POLICY "Users read own profile or approved sellers" ON "public"."profiles" FOR SELECT TO "authenticated" USING ((("id" = ( SELECT "auth"."uid"() AS "uid")) OR "public"."current_user_is_admin"() OR ("public"."current_user_is_approved"() AND ("approval_status" = 'approved'::"text"))));



ALTER TABLE "public"."categories" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."favorites" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."product_images" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."product_reports" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."products" ENABLE ROW LEVEL SECURITY;


ALTER TABLE "public"."profiles" ENABLE ROW LEVEL SECURITY;




ALTER PUBLICATION "supabase_realtime" OWNER TO "postgres";


GRANT USAGE ON SCHEMA "public" TO "postgres";
GRANT USAGE ON SCHEMA "public" TO "anon";
GRANT USAGE ON SCHEMA "public" TO "authenticated";
GRANT USAGE ON SCHEMA "public" TO "service_role";






















































































































































REVOKE ALL ON FUNCTION "public"."admin_approve_student"("target_user_id" "uuid") FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."admin_approve_student"("target_user_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."admin_approve_student"("target_user_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."admin_approve_student"("target_user_id" "uuid") TO "service_role";



REVOKE ALL ON FUNCTION "public"."admin_reject_student"("target_user_id" "uuid", "reason" "text") FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."admin_reject_student"("target_user_id" "uuid", "reason" "text") TO "anon";
GRANT ALL ON FUNCTION "public"."admin_reject_student"("target_user_id" "uuid", "reason" "text") TO "authenticated";
GRANT ALL ON FUNCTION "public"."admin_reject_student"("target_user_id" "uuid", "reason" "text") TO "service_role";



REVOKE ALL ON FUNCTION "public"."admin_return_student_to_pending"("target_user_id" "uuid") FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."admin_return_student_to_pending"("target_user_id" "uuid") TO "anon";
GRANT ALL ON FUNCTION "public"."admin_return_student_to_pending"("target_user_id" "uuid") TO "authenticated";
GRANT ALL ON FUNCTION "public"."admin_return_student_to_pending"("target_user_id" "uuid") TO "service_role";



REVOKE ALL ON FUNCTION "public"."current_user_is_admin"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."current_user_is_admin"() TO "anon";
GRANT ALL ON FUNCTION "public"."current_user_is_admin"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."current_user_is_admin"() TO "service_role";



REVOKE ALL ON FUNCTION "public"."current_user_is_approved"() FROM PUBLIC;
GRANT ALL ON FUNCTION "public"."current_user_is_approved"() TO "anon";
GRANT ALL ON FUNCTION "public"."current_user_is_approved"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."current_user_is_approved"() TO "service_role";



GRANT ALL ON FUNCTION "public"."handle_new_user"() TO "anon";
GRANT ALL ON FUNCTION "public"."handle_new_user"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."handle_new_user"() TO "service_role";



GRANT ALL ON FUNCTION "public"."rls_auto_enable"() TO "anon";
GRANT ALL ON FUNCTION "public"."rls_auto_enable"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."rls_auto_enable"() TO "service_role";



GRANT ALL ON FUNCTION "public"."sync_user_email_verification"() TO "anon";
GRANT ALL ON FUNCTION "public"."sync_user_email_verification"() TO "authenticated";
GRANT ALL ON FUNCTION "public"."sync_user_email_verification"() TO "service_role";


















GRANT ALL ON TABLE "public"."categories" TO "anon";
GRANT ALL ON TABLE "public"."categories" TO "authenticated";
GRANT ALL ON TABLE "public"."categories" TO "service_role";



GRANT ALL ON SEQUENCE "public"."categories_id_seq" TO "anon";
GRANT ALL ON SEQUENCE "public"."categories_id_seq" TO "authenticated";
GRANT ALL ON SEQUENCE "public"."categories_id_seq" TO "service_role";



GRANT ALL ON TABLE "public"."favorites" TO "anon";
GRANT ALL ON TABLE "public"."favorites" TO "authenticated";
GRANT ALL ON TABLE "public"."favorites" TO "service_role";



GRANT ALL ON TABLE "public"."product_images" TO "anon";
GRANT ALL ON TABLE "public"."product_images" TO "authenticated";
GRANT ALL ON TABLE "public"."product_images" TO "service_role";



GRANT ALL ON TABLE "public"."product_reports" TO "anon";
GRANT ALL ON TABLE "public"."product_reports" TO "authenticated";
GRANT ALL ON TABLE "public"."product_reports" TO "service_role";



GRANT ALL ON TABLE "public"."products" TO "anon";
GRANT ALL ON TABLE "public"."products" TO "authenticated";
GRANT ALL ON TABLE "public"."products" TO "service_role";



GRANT ALL ON TABLE "public"."profiles" TO "anon";
GRANT SELECT,INSERT,REFERENCES,DELETE,TRIGGER,TRUNCATE,MAINTAIN ON TABLE "public"."profiles" TO "authenticated";
GRANT ALL ON TABLE "public"."profiles" TO "service_role";



GRANT UPDATE("full_name") ON TABLE "public"."profiles" TO "authenticated";



GRANT UPDATE("username") ON TABLE "public"."profiles" TO "authenticated";



GRANT UPDATE("phone_number") ON TABLE "public"."profiles" TO "authenticated";



GRANT UPDATE("profile_image_url") ON TABLE "public"."profiles" TO "authenticated";



GRANT UPDATE("updated_at") ON TABLE "public"."profiles" TO "authenticated";









ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON SEQUENCES TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON FUNCTIONS TO "service_role";






ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "postgres";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "anon";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "authenticated";
ALTER DEFAULT PRIVILEGES FOR ROLE "postgres" IN SCHEMA "public" GRANT ALL ON TABLES TO "service_role";