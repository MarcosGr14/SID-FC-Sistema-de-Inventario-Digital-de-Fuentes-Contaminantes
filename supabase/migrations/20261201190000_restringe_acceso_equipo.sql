begin;

-- Las políticas restrictivas también se aplican si queda otra política permisiva.
create policy "SID-FC equipo autorizado en fuentes"
  on public.fuentes as restrictive for all to authenticated
  using ((select auth.jwt() -> 'app_metadata' ->> 'role') in ('investigator', 'admin'));

create policy "SID-FC equipo autorizado en mediciones"
  on public.inspecciones as restrictive for all to authenticated
  using ((select auth.jwt() -> 'app_metadata' ->> 'role') in ('investigator', 'admin'));

create policy "SID-FC equipo autorizado en evidencias"
  on public.evidencias_fuente as restrictive for all to authenticated
  using ((select auth.jwt() -> 'app_metadata' ->> 'role') in ('investigator', 'admin'));

create policy "SID-FC equipo autorizado en Storage"
  on storage.objects as restrictive for all to authenticated
  using (
    bucket_id <> 'sidfc-evidencias'
    or (select auth.jwt() -> 'app_metadata' ->> 'role') in ('investigator', 'admin')
  );

commit;
