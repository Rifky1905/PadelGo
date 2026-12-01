-- ============================================================
-- Migrasi 005 — Lengkapi CRUD transaksi
-- Tambah policy DELETE untuk bookings (khusus admin).
-- Jalankan di Supabase Dashboard → SQL Editor → Run
-- (hanya jika database sudah dibuat sebelumnya)
-- ============================================================

-- bookings: admin boleh menghapus pesanan permanen.
-- Policy `courts_admin_write` (for all) sudah mencakup
-- INSERT/UPDATE/DELETE untuk tabel master courts — tidak perlu
-- policy tambahan di sana.
drop policy if exists "bookings_delete" on public.bookings;
create policy "bookings_delete" on public.bookings
  for delete using (public.is_admin());
