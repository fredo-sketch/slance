-- SLance · 04 · Penyimpanan KTM, pembatalan project, dan pembuatan admin asli

-- ---------------------------------------------------------------- batalkan project (klien)
create or replace function public.cancel_project(p_project uuid)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v public.profiles := public._need_login();
  pr public.projects;
begin
  select * into pr from public.projects where id = p_project for update;
  if pr.id is null or pr.client_id <> v.id then raise exception 'Project tidak ditemukan.'; end if;
  if pr.status not in ('open', 'funding') then
    raise exception 'Project yang sudah berjalan tidak bisa dibatalkan sepihak. Buka sengketa jika ada masalah.';
  end if;
  update public.projects set status = 'cancelled', escrow = 'none' where id = pr.id;
  update public.applications set status = 'rejected' where project_id = pr.id and status = 'pending';
end;
$$;

revoke all on function public.cancel_project(uuid) from public, anon;
grant execute on function public.cancel_project(uuid) to authenticated;

-- ---------------------------------------------------------------- bucket KTM (privat)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('ktm', 'ktm', false, 3145728, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf'])
on conflict (id) do update
  set public = false, file_size_limit = 3145728,
      allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp', 'application/pdf'];

-- admin boleh melihat KTM hanya di "dunia" yang sama (admin uji tidak bisa membuka KTM asli)
create or replace function public._can_view_ktm(p_owner text)
returns boolean
language sql stable security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
      from public.profiles a
      join public.profiles t on t.id::text = p_owner
     where a.id = auth.uid() and a.role = 'admin' and a.is_demo = t.is_demo)
$$;
revoke all on function public._can_view_ktm(text) from public, anon;
grant execute on function public._can_view_ktm(text) to authenticated;

drop policy if exists ktm_owner_insert on storage.objects;
drop policy if exists ktm_owner_update on storage.objects;
drop policy if exists ktm_owner_delete on storage.objects;
drop policy if exists ktm_read on storage.objects;

create policy ktm_owner_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'ktm' and (storage.foldername(name))[1] = auth.uid()::text);
create policy ktm_owner_update on storage.objects for update to authenticated
  using (bucket_id = 'ktm' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'ktm' and (storage.foldername(name))[1] = auth.uid()::text);
create policy ktm_owner_delete on storage.objects for delete to authenticated
  using (bucket_id = 'ktm' and (storage.foldername(name))[1] = auth.uid()::text);
create policy ktm_read on storage.objects for select to authenticated
  using (bucket_id = 'ktm' and ((storage.foldername(name))[1] = auth.uid()::text
                                or public._can_view_ktm((storage.foldername(name))[1])));

-- ---------------------------------------------------------------- admin asli
-- Dijalankan manual dari SQL Editor Supabase (peran postgres). Tidak bisa dipanggil dari aplikasi.
--   select public.make_admin('email-anda@contoh.com');
create or replace function public.make_admin(p_email text)
returns text
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  u auth.users;
begin
  select * into u from auth.users where lower(email) = lower(btrim(p_email));
  if u.id is null then
    raise exception 'Akun % belum terdaftar. Daftar dulu lewat aplikasi, lalu jalankan ulang.', p_email;
  end if;
  if coalesce((u.raw_app_meta_data ->> 'is_demo')::boolean, false) then
    raise exception 'Akun uji tidak dapat dijadikan admin asli.';
  end if;
  delete from public.student_profiles where user_id = u.id;
  delete from public.client_profiles where user_id = u.id;
  update public.profiles set role = 'admin', verification = 'approved', is_demo = false where id = u.id;
  update auth.users
     set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb) || '{"role":"admin"}'::jsonb
   where id = u.id;
  return 'OK: ' || p_email || ' sekarang admin.';
end;
$$;
revoke all on function public.make_admin(text) from public, anon, authenticated;
