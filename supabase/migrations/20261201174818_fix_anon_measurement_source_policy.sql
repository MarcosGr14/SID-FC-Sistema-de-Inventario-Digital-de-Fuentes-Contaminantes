begin;

-- RLS policies that join sources from the anon role need column-level access
-- to every referenced column. The archive timestamp is null on all public
-- source rows because the source policy filters archived rows out.
grant select (archivado_en) on table public.fuentes to anon;

-- Remove the intermediate trigger implementation; publication is evaluated
-- directly against the related source in both policies below.
drop trigger if exists despublica_mediciones_si_fuente_es_privada
  on public.fuentes;
drop function if exists public.despublica_mediciones_si_fuente_es_privada();

drop policy if exists "Consulta pública de mediciones aprobadas"
  on public.inspecciones;
create policy "Consulta pública de mediciones aprobadas" on public.inspecciones
  for select to anon
  using (
    publicado_en is not null
    and exists (
      select f.id from public.fuentes f
      where f.id = fuente_id
        and f.publicado_en is not null
        and f.archivado_en is null
    )
  );

-- Keep archived records hidden from authenticated researchers. Referencing
-- f.id avoids requiring a table-level SELECT grant for anon.
drop policy if exists "Solo mediciones activas" on public.inspecciones;
create policy "Solo mediciones activas" on public.inspecciones as restrictive
  for select to anon, authenticated using (
    exists (
      select f.id from public.fuentes f
      where f.id = fuente_id and f.archivado_en is null
    )
  );

-- An administrator may publish a measurement only while its source is both
-- approved and active. Authenticated researchers have table-level SELECT.
drop policy if exists "Administradores publican mediciones" on public.inspecciones;
create policy "Administradores publican mediciones" on public.inspecciones
  for update to authenticated
  using ((select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin')
  with check (
    (select auth.jwt() -> 'app_metadata' ->> 'role') = 'admin'
    and (
      publicado_en is null
      or exists (
        select 1 from public.fuentes f
        where f.id = fuente_id
          and f.publicado_en is not null
          and f.archivado_en is null
      )
    )
  );

commit;
