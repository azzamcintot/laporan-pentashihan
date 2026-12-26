-- =====================================================================
-- Pengaturan database untuk "Generator Laporan Pentashihan Master Mushaf"
-- Jalankan seluruh isi file ini di: Supabase dashboard > SQL Editor > New query
-- Cukup dijalankan SEKALI saat pengaturan awal.
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- Tabel proyek (satu baris = satu naskah)
-- ---------------------------------------------------------------------
create table if not exists projects (
  id uuid primary key default gen_random_uuid(),
  no_naskah text not null default '',
  pentashih text not null default '',
  waktu text not null default '',
  penandatangan text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  downloaded_at timestamptz
);

-- ---------------------------------------------------------------------
-- Tabel temuan (banyak baris per proyek)
-- ---------------------------------------------------------------------
create table if not exists findings (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references projects(id) on delete cascade,
  juz text not null default '',
  surah text not null default '',
  ayat text not null default '',
  halaman text not null default '',
  salah_mode text not null default 'teks',
  salah_teks text not null default '',
  salah_gambar text,
  benar_mode text not null default 'teks',
  benar_teks text not null default '',
  benar_gambar text,
  keterangan text not null default '',
  dilaporkan_oleh text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists findings_project_id_idx on findings(project_id);

-- ---------------------------------------------------------------------
-- Perbarui updated_at otomatis setiap baris diubah (dipakai untuk urutan
-- "terbaru" di daftar proyek).
-- ---------------------------------------------------------------------
create or replace function set_updated_at() returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

drop trigger if exists trg_projects_updated on projects;
create trigger trg_projects_updated before update on projects
  for each row execute function set_updated_at();

drop trigger if exists trg_findings_updated on findings;
create trigger trg_findings_updated before update on findings
  for each row execute function set_updated_at();

-- ---------------------------------------------------------------------
-- Keamanan baris (RLS): hanya orang yang sudah login (tim) yang boleh
-- membaca/menulis. Tidak ada pembedaan peran -- semua anggota setara,
-- semua bisa menambah, mengubah, menghapus, dan mengunduh.
-- ---------------------------------------------------------------------
alter table projects enable row level security;
alter table findings enable row level security;

drop policy if exists "tim_akses_penuh" on projects;
create policy "tim_akses_penuh" on projects
  for all to authenticated using (true) with check (true);

drop policy if exists "tim_akses_penuh" on findings;
create policy "tim_akses_penuh" on findings
  for all to authenticated using (true) with check (true);

-- ---------------------------------------------------------------------
-- Realtime: supaya perubahan dari satu perangkat langsung terlihat
-- di perangkat lain tanpa perlu memuat ulang halaman.
-- ---------------------------------------------------------------------
alter publication supabase_realtime add table projects;
alter publication supabase_realtime add table findings;

-- =====================================================================
-- SELESAI menjalankan skrip ini. Langkah berikutnya (lewat dashboard,
-- bukan SQL): Authentication > Users > Add user, buat SATU akun untuk
-- dipakai bersama seluruh tim (centang "Auto Confirm User"). Lalu salin
-- Project URL dan anon public key dari Settings > API ke file config.js.
-- =====================================================================
