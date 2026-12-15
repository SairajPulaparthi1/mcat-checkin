-- Daily check-in app: run this whole file once in Supabase -> SQL Editor.
-- BEFORE running, replace YOUR_EMAIL@gmail.com below (2 places) with your own email.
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
-- Which form it came from, and its answers: [{"key","label","value"}, ...] in the order asked.
-- 'checklist' is the original tick-list. For night rows, completed/missed hold the day's objectives.
alter table public.checkins add column if not exists kind text not null default 'checklist'
  check (kind in ('checklist', 'morning', 'night'));
alter table public.checkins add column if not exists answers jsonb not null default '[]'
  check (jsonb_typeof(answers) = 'array' and char_length(answers::text) <= 20000);

-- 2. Security: anyone with the link can submit, only admins can read
-- The admin list. Everyone on it sees the whole Mission Log, photos included.
create table if not exists public.admins (email text primary key check (email = lower(email)));
alter table public.admins enable row level security;            -- no policies: not readable or editable from the website
revoke all on public.admins from anon, authenticated;
insert into public.admins values (lower('YOUR_EMAIL@gmail.com')) on conflict do nothing;
-- Another admin: insert into public.admins values (lower('THEIR_EMAIL')) on conflict do nothing;
-- Remove one:    delete from public.admins where email = lower('THEIR_EMAIL');

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.admins where email = lower(auth.jwt() ->> 'email'))
$$;
revoke all on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

alter table public.checkins enable row level security;

drop policy if exists "anyone can submit" on public.checkins;
create policy "anyone can submit" on public.checkins
  for insert to anon, authenticated with check (kind = 'night' or photo_path is not null);  -- photo required except at night

-- Admins can mark photos accepted (and change nothing else)
drop policy if exists "owner can review" on public.checkins;
create policy "owner can review" on public.checkins
  for update to authenticated
  using (public.is_admin());
-- Table access (newer Supabase projects don't grant this automatically; the policies above still apply)
revoke all on public.checkins from anon, authenticated;
grant insert on public.checkins to anon, authenticated;
grant select on public.checkins to authenticated;
grant update (photo_accepted) on public.checkins to authenticated;

-- Photo storage: private bucket. Anyone with the link can upload; only admins can view.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('checkin-photos', 'checkin-photos', false, 5242880, array['image/jpeg'])
on conflict (id) do nothing;

drop policy if exists "anyone can upload checkin photos" on storage.objects;
create policy "anyone can upload checkin photos" on storage.objects
  for insert to anon, authenticated with check (bucket_id = 'checkin-photos');

drop policy if exists "owner can view checkin photos" on storage.objects;
create policy "owner can view checkin photos" on storage.objects
  for select to authenticated
  using (bucket_id = 'checkin-photos' and public.is_admin());

drop policy if exists "owner can read" on public.checkins;
create policy "owner can read" on public.checkins
  for select to authenticated
  using (public.is_admin());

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
  who     text := esc(new.name);
  heading text;
  subject text;
  body    text := '';
  html    text;
begin
  select decrypted_secret into api_key from vault.decrypted_secrets where name = 'resend_api_key';
  if api_key is null then return new; end if;

  if new.kind = 'morning' then
    heading := 'Dr. ' || who || '''s morning check-in';
    subject := chr(127774) || ' ' || new.name || ': morning check-in';
  elsif new.kind = 'night' then
    heading := 'Dr. ' || who || '''s night reflection';
    subject := case when total_n > 0 and done_n = total_n then chr(127765) else chr(127769) end || ' ' || new.name || ': '
      || case when total_n > 0 then format('%s/%s objectives done', done_n, total_n) else 'night reflection' end;
  else
    heading := 'Dr. ' || who || ' checked in';
    subject := format('%s %s: %s/%s done', case when done_n = total_n then chr(127765) else chr(127769) end, new.name, done_n, total_n);
  end if;
  subject := subject || ' (' || to_char(new.day, 'Mon DD') || ')';

  if new.kind = 'night' and total_n = 0 then
    body := '<p style="color:#eef0fb">No objectives were recorded for today.</p>';
  elsif new.kind <> 'morning' then
    body := format(
      '<p style="font-size:18px;color:#eef0fb"><b style="color:#f3edd7">%s of %s</b> %s done</p>'
      '<h3 style="color:#f3edd7">&#127765; Done</h3><ul style="color:#eef0fb">%s</ul>'
      '<h3 style="color:#fb7185">&#127761; Not done</h3><ul style="color:#eef0fb">%s</ul>',
      done_n, total_n, case when new.kind = 'night' then 'objectives' else 'tasks' end,
      coalesce((select string_agg('<li>' || esc(x) || '</li>', '') from unnest(new.completed) x), '<li>&mdash;</li>'),
      coalesce((select string_agg('<li>' || esc(x) || '</li>', '') from unnest(new.missed) x), '<li>&mdash;</li>'));
  end if;

  -- One block per answer; a list (the objectives) becomes bullets
  body := body || coalesce((
    select string_agg(
      '<p style="margin:12px 0 0;color:#9aa3c7;font-size:13px">' || esc(a ->> 'label') || '</p>' ||
      case when jsonb_typeof(a -> 'value') = 'array'
        then '<ul style="margin:4px 0;color:#eef0fb">' ||
             coalesce((select string_agg('<li>' || esc(v) || '</li>', '') from jsonb_array_elements_text(a -> 'value') v), '') || '</ul>'
        else '<p style="margin:2px 0;color:#eef0fb;font-size:16px">' || replace(esc(a ->> 'value'), chr(10), '<br>') || '</p>'
      end, '' order by n)
    from jsonb_array_elements(new.answers) with ordinality as t(a, n)), '');

  if new.notes is not null then
    body := body || '<h3 style="color:#5eead4">Notes</h3><p style="color:#eef0fb">' || esc(new.notes) || '</p>';
  end if;
  if new.photo_path is not null then
    body := body || '<p style="color:#9aa3c7;margin-top:18px">&#128247; Photo saved &mdash; review it in your Mission Log.</p>';
  end if;
  body := body || '<p style="margin:22px 0 6px"><a href="https://sairajpulaparthi1.github.io/mcat-checkin/history.html" '
    'style="background:#5eead4;color:#04201c;text-decoration:none;font-weight:700;padding:14px 22px;border-radius:12px;display:inline-block">'
    'Open Mission Log &rarr;</a></p>';

  html :=
    '<div style="font-family:-apple-system,Segoe UI,sans-serif;max-width:520px;background:#0b1030;color:#eef0fb;'
    'padding:24px;border-radius:16px;background-image:linear-gradient(180deg,#060a1f,#141a3d)">'
    '<div style="color:#5eead4;font-size:12px;font-weight:700;letter-spacing:.1em">&#127769; DAILY ORBIT &middot; MCAT PREP &#129658;</div>'
    '<h2 style="margin:6px 0 2px;color:#f3edd7">' || heading || '</h2>'
    '<p style="color:#9aa3c7;margin:0 0 16px">' || to_char(new.day, 'FMDay, FMMonth FMDD, YYYY') || '</p>' || body || '</div>';

  perform net.http_post(
    url     := 'https://api.resend.com/emails',
    headers := jsonb_build_object('Content-Type', 'application/json',
                                  'Authorization', 'Bearer ' || api_key),
    body    := jsonb_build_object(
      'from',    'Daily Orbit <onboarding@resend.dev>',
      'to',      jsonb_build_array('YOUR_EMAIL@gmail.com'),
      'subject', subject,
      'html',    html)
  );
  return new;
end $$;

drop trigger if exists on_checkin on public.checkins;
create trigger on_checkin after insert on public.checkins
  for each row execute function public.notify_checkin();
