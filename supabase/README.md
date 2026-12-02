# Setup Supabase untuk PadelGo

Aplikasi **100% live backend** — tidak ada mock data. Seluruh data
(auth, lapangan, slot, booking, pesanan admin, QRIS, foto) diambil
dari Supabase. Kredensial ada di `lib/config/supabase_config.dart`
(Project URL + publishable/anon key — aman untuk publik karena
dilindungi Row Level Security).

## Langkah Setup

1. **Buat project** di https://supabase.com → *New project* (gratis).

2. **Jalankan skema**
   - Dashboard → **SQL Editor** → *New query*
   - Copy-paste seluruh isi `schema.sql` → **Run**
   - Ini membuat tabel `profiles`, `courts`, `bookings`, `closed_slots`,
     trigger profil otomatis, RLS policy, dan seed PadelGo Court A.

3. **Matikan konfirmasi email** (untuk development)
   - Dashboard → **Authentication** → **Providers** → Email
   - Matikan *"Confirm email"* → Save
   - (Bisa dinyalakan lagi nanti untuk production)

4. **Tempel credentials**
   - Dashboard → **Settings** → **API**
   - Copy *Project URL* dan *anon public key* ke
     `lib/config/supabase_config.dart`

5. **Buat akun admin**
   - Daftar akun via halaman registrasi di app (atau dashboard
     **Authentication → Users → Add user**)
   - Jalankan di SQL Editor:
     ```sql
     update public.profiles
     set role = 'admin'
     where email = 'email-admin-kamu@contoh.com';
     ```
   - Login dengan email tsb — `AuthProvider` membaca role dari database.

## Catatan

- `booking_code` (misal `PG-123456`) dipakai sebagai ID tiket & QR check-in.
- Status booking: `pending` → `confirmed` (admin konfirmasi) →
  `completed`/`cancelled`. `pending`+`confirmed` menempati slot.
- Update status booking hanya bisa dilakukan admin (RLS
  `bookings_update`); user tidak bisa mengubah status dari klien.
- Bukti bayar diunggah ke bucket Storage `payment-proofs`; foto
  profil ke bucket `avatars`; gambar QRIS ke `payment-assets`.
