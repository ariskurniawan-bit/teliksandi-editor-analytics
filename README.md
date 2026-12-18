# Teliksandi Editor Analytics (`teliksandi_editor_analytics`) v1.0.0

**[English](#english) | [Bahasa Indonesia](#bahasa-indonesia) | [Français](#français)**

---

## English

**Teliksandi Editor Analytics** is an EPM plugin for **EPrints 3.3.x** that turns raw EPrints `history` logs and revision XML snapshots into an instant, searchable editorial performance and subject-mapping dashboard.

### Why It Matters (Key Benefits)
1. **Exact Subject-per-Editor Attribution (Revision XML Diff):** Stock EPrints `history` only logs that a record's `subjects` field was edited (`modify`), not *which* subject codes were chosen. This plugin compares `revisions/N.xml` against `N-1.xml` to accurately record every subject added (`+`) or removed (`-`) by each individual editor—even when multiple editors work on the same item.
2. **Fair Editorial KPI Measurement:** Distinguishes **unique items subjected** from **total subject edit events** alongside **approvals to live archive**, **returns to work area**, and **other metadata edits**.
3. **Rich Multi-Dimensional Filtering:** Filter in real time by **date range** (custom dates or This Month / 90 Days / This Year / All Years), **staff role** (`Editor` / `Admin`), **specific editor**, **faculty/division**, **change type**, and **subject code/name search**.
4. **Role-Based Privacy & Zero Server Lag:** Admins see all editors; Editors see their own performance by default (`editor_can_view_all => 0`). Pre-aggregated indexed MySQL tables (`teliksandi_ea_events`, `teliksandi_ea_subjects`) keep dashboard queries instantaneous without full scans on `history`.
5. **Audit & Reporting Ready:** Includes 3 UTF-8 BOM Excel CSV exports (Editor Summary, Subject × Editor Mapping, Item Drill-Down Log) and a bilingual **English & Bahasa Indonesia** UI.

### Installation & Initial Backfill
1. Upload `dist/teliksandi_editor_analytics-1.0.0.epm` via **Admin → System Tools → EPrints Bazaar** and click **Enable**.
2. Run initial historical backfill once (safe to re-run):
   `perl archives/<repoid>/bin/sync_teliksandi_editor_analytics <repoid> --rebuild --verbose`
3. Open **Editor Analytics** from the workspace sidebar or **Admin → System Tools → Editor Analytics**.

Developed by **Aris Kurniawan** — UPT Perpustakaan Universitas Jenderal Soedirman (UNSOED), Indonesia.

---

## Bahasa Indonesia

**Teliksandi Editor Analytics** adalah plugin EPM untuk **EPrints 3.3.x** yang mengolah riwayat `history` dan arsip XML revisi menjadi dasbor analitik kinerja editor serta pemetaan subjek secara akurat dan cepat.

### Manfaat Utama Plugin
1. **Memetakan Subjek Secara Akurat per Editor (*Revision XML Diff*):** Riwayat bawaan EPrints hanya mencatat bahwa kolom `subjects` diubah, tanpa merinci subjek apa yang dipilih. Plugin ini membandingkan file `revisions/N.xml` dan `N-1.xml` untuk mencatat persis subjek apa yang ditambahkan (`+`) atau dihapus (`-`) oleh masing-masing editor, bahkan bila 1 koleksi disentuh beberapa editor berbeda.
2. **Penilaian Kinerja Editor yang Adil & Terukur:** Memisahkan jumlah **koleksi unik yang di-subject-kan** dari **frekuensi edit subjek**, serta menampilkan jumlah **persetujuan ke repository (*approve*)**, **pengembalian revisi (*return*)**, dan **perbaikan metadata lain**.
3. **Filter Lengkap & Pencarian Subjek:** Filter berdasarkan **rentang tanggal/tahun** (*Bulan Ini*, *90 Hari*, *Tahun Ini*, *Semua Tahun*, atau tanggal khusus), **peran (`Editor`/`Admin`)**, **nama editor**, **fakultas/unit**, dan **kata kunci subjek**.
4. **Kontrol Akses Berbasis Peran & Cepat:** **Admin** melihat kinerja seluruh editor; **Editor** hanya melihat kinerjanya sendiri secara default. Menggunakan tabel ringkasan MySQL terindeks sehingga dasbor terbuka instan tanpa membebani tabel `history` utama.
5. **Siap Laporan Pimpinan & Akreditasi:** Tersedia **3 jenis ekspor CSV Excel** (Rekap Editor, Pemetaan Subjek × Editor, dan Log Rincian Item) dalam antarmuka **2 bahasa (English & Bahasa Indonesia)**.

Dikembangkan oleh **Aris Kurniawan** — UPT Perpustakaan Universitas Jenderal Soedirman (UNSOED), Indonesia.

---

## Français

**Teliksandi Editor Analytics** est un plugin EPM bilingue (EN/ID) pour **EPrints 3.3.x** qui analyse l'historique et les instantanés XML de révision (`revisions/N.xml` vs `N-1.xml`) afin de cartographier avec précision les sujets attribués par chaque éditeur, les validations, les retours et les indicateurs de performance éditoriale, avec filtres par date/faculté et export CSV Excel.

Développé par **Aris Kurniawan** — UPT Perpustakaan Universitas Jenderal Soedirman (UNSOED), Indonésie.
