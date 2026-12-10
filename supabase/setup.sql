-- Daily check-in app: run this whole file once in Supabase → SQL Editor.
-- BEFORE running, replace YOUR_EMAIL@gmail.com below (4 places) with your own email.
-- Safe to run again after changes: it only adds what's missing.

create extension if not exists pg_net;

-- 1. Table: one row per submission
create table if not exists public.checkins (
  id         bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  day        date not null,
  name       text not null check (char_length(name) between 1 and 60),
  completed  text[] not null default '{}',
  missed     text[] not null default '{}',
  notes      text check (char_length(notes) <= 2000)
);
alter table public.checkins add column if not exists photo_path text;               -- webcam photo in storage
alter table public.checkins add column if not exists photo_accepted boolean not null default false;

-- 2. Security: anyone with the link can submit, only you can read
alter table public.checkins enable row level security;

drop policy if exists "anyone can submit" on public.checkins;
create policy "anyone can submit" on public.checkins
  for insert to anon, authenticated with check (photo_path is not null);  -- photo is required

-- You can mark photos accepted (and change nothing else)
drop policy if exists "owner can review" on public.checkins;
create policy "owner can review" on public.checkins
  for update to authenticated
  using ((auth.jwt() ->> 'email') = 'YOUR_EMAIL@gmail.com');
-- Table access (newer Supabase projects don't grant this automatically; the policies above still apply)
revoke all on public.checkins from anon, authenticated;
grant insert on public.checkins to anon, authenticated;
grant select on public.checkins to authenticated;
grant update (photo_accepted) on public.checkins to authenticated;

-- Photo storage: private bucket. Anyone with the link can upload; only you can view.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('checkin-photos', 'checkin-photos', false, 5242880, array['image/jpeg'])
on conflict (id) do nothing;

drop policy if exists "anyone can upload checkin photos" on storage.objects;
create policy "anyone can upload checkin photos" on storage.objects
  for insert to anon, authenticated with check (bucket_id = 'checkin-photos');

drop policy if exists "owner can view checkin photos" on storage.objects;
create policy "owner can view checkin photos" on storage.objects
  for select to authenticated
  using (bucket_id = 'checkin-photos' and (auth.jwt() ->> 'email') = 'YOUR_EMAIL@gmail.com');

drop policy if exists "owner can read" on public.checkins;
create policy "owner can read" on public.checkins
  for select to authenticated
  using ((auth.jwt() ->> 'email') = 'YOUR_EMAIL@gmail.com');

-- 3. Email you on every submission (via Resend; key is kept in Supabase Vault)
create or replace function public.esc(t text) returns text language sql immutable as $$
  select replace(replace(replace(coalesce(t, ''), '&', '&amp;'), '<', '&lt;'), '>', '&gt;')
$$;

create or replace function public.notify_checkin() returns trigger
language plpgsql security definer set search_path = public, extensions as $$
declare
  api_key text;
  done_n  int := coalesce(array_length(new.completed, 1), 0);
  total_n int := done_n + coalesce(array_length(new.missed, 1), 0);
  html    text;
begin
  select decrypted_secret into api_key from vault.decrypted_secrets where name = 'resend_api_key';
  if api_key is null then return new; end if;

  html := format(
    '<div style="font-family:-apple-system,Segoe UI,sans-serif;max-width:520px;background:#0b1030;color:#eef0fb;'
    'padding:24px;border-radius:16px;background-image:linear-gradient(180deg,#060a1f,#141a3d)">'
    '<div style="color:#5eead4;font-size:12px;font-weight:700;letter-spacing:.1em">&#127769; DAILY ORBIT &middot; MCAT PREP &#129658;</div>'
    '<h2 style="margin:6px 0 2px;color:#f3edd7">Dr. %s checked in</h2>'
    '<p style="color:#9aa3c7;margin:0 0 16px">%s</p>'
    '<p style="font-size:18px;color:#eef0fb"><b style="color:#f3edd7">%s of %s</b> tasks done</p>'
    '<h3 style="color:#f3edd7">&#127765; Done</h3><ul style="color:#eef0fb">%s</ul>'
    '<h3 style="color:#fb7185">&#127761; Not done</h3><ul style="color:#eef0fb">%s</ul>'
    '<h3 style="color:#5eead4">Notes</h3><p style="color:#eef0fb">%s</p>'
    '<p style="color:#9aa3c7;margin-top:18px">&#128247; Photo saved &mdash; review it in your Mission Log.</p></div>',
    esc(new.name),
    to_char(new.day, 'FMDay, FMMonth FMDD, YYYY'),
    done_n, total_n,
    coalesce((select string_agg('<li>' || esc(x) || '</li>', '') from unnest(new.completed) x), '<li>&mdash;</li>'),
    coalesce((select string_agg('<li>' || esc(x) || '</li>', '') from unnest(new.missed) x), '<li>&mdash;</li>'),
    coalesce(nullif(esc(new.notes), ''), '&mdash;')
  );

  perform net.http_post(
    url     := 'https://api.resend.com/emails',
    headers := jsonb_build_object('Content-Type', 'application/json',
                                  'Authorization', 'Bearer ' || api_key),
    body    := jsonb_build_object(
      'from',    'Daily Orbit <onboarding@resend.dev>',
      'to',      jsonb_build_array('YOUR_EMAIL@gmail.com'),
      'subject', format('%s %s: %s/%s done (%s)', case when done_n = total_n then chr(127765) else chr(127769) end,
                        new.name, done_n, total_n, to_char(new.day, 'Mon DD')),
      'html',    html)
  );
  return new;
end $$;

drop trigger if exists on_checkin on public.checkins;
create trigger on_checkin after insert on public.checkins
  for each row execute function public.notify_checkin();
