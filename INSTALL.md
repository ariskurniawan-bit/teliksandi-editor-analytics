# Installation Guide — Teliksandi Editor Analytics (`teliksandi_editor_analytics` v1.0.0)

**[English](#english) | [Bahasa Indonesia](#bahasa-indonesia)**

> Replace `<ARCHIVE_ID>` with your EPrints repository ID (e.g., `myrepo`, `repositoryupt`, `digilib`), and adjust `/usr/share/eprints3` if your EPrints installation uses a different base path.

---

## English

### 1. Requirements
- **EPrints 3.3.x** (tested on EPrints 3.3.16), Apache2 with `mod_perl2`, MySQL/MariaDB.
- Perl `JSON` module (`sudo apt-get install -y libjson-perl` on Ubuntu/Debian if not already installed).
- **Zero external JavaScript/CDN dependencies.**

### 2. Install via EPrints Bazaar
1. **From EPrints Bazaar (Online):**
   - Log in as **Admin** → go to **Admin → System Tools → EPrints Bazaar** → **Available** tab.
   - Search for **Teliksandi Editor Analytics** → click **Install** → click **Enable**.
2. **Or Manual Upload (`.epm` file from Releases / `dist/`):**
   - Download `teliksandi_editor_analytics-1.0.0.epm`.
   - Go to **Admin → System Tools → EPrints Bazaar**, upload the `.epm` file, click **Install**, then click **Enable**.

### 3. Run One-Time Historical Backfill (Creates Summary Tables & XML Diff)
Run the initial sync command **before** enabling the periodic cron job so tables (`teliksandi_ea_events`, `teliksandi_ea_subjects`, `teliksandi_ea_state`) are created and populated cleanly:
```bash
sudo chmod 755 /usr/share/eprints3/archives/<ARCHIVE_ID>/bin/sync_teliksandi_editor_analytics
sudo -u eprints /usr/bin/perl /usr/share/eprints3/archives/<ARCHIVE_ID>/bin/sync_teliksandi_editor_analytics <ARCHIVE_ID> --rebuild --verbose
```
*(In production testing on 272,539 staff events / 86,820 subject edits, full Revision XML Diff backfill completed in under 1 minute.)*

### 4. Schedule Incremental Sync (Cron)
Create `/etc/cron.d/eprints-teliksandi-editor-analytics` (protected by `flock` so concurrent runs never overlap):
```cron
# Incremental Teliksandi Editor Analytics sync (every 30 minutes)
SHELL=/bin/bash
PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin
*/30 * * * * eprints /usr/bin/perl /usr/share/eprints3/archives/<ARCHIVE_ID>/bin/sync_teliksandi_editor_analytics <ARCHIVE_ID> >/dev/null 2>&1
```

### 5. Refresh Static Assets & Restart Apache
```bash
sudo -u eprints /usr/share/eprints3/bin/generate_static <ARCHIVE_ID>
sudo -u eprints /usr/share/eprints3/bin/epadmin reload <ARCHIVE_ID>
sudo systemctl restart apache2
```

### 6. Role-Based Access & Configuration (Optional)
Edit `archives/<ARCHIVE_ID>/cfg/cfg.d/z_teliksandi_editor_analytics.pl`:
- `editor_can_view_all => 0` *(default)*: **Admins** see all editors/admins; **Editors** see only their own KPIs and subject mappings. Set to `1` if Editors may view all colleagues' statistics too.
- `subject_field => "subjects"`, `division_field => "divisions"`: customize if your archive uses non-default field names.

After editing, run `epadmin reload <ARCHIVE_ID>` and `sudo systemctl restart apache2`.

### 7. Verify Installation
- Log in as **Admin** or **Editor** (hard-refresh or re-login so sidebar `key_tools` updates).
- Open **Editor Analytics** from the workspace sidebar or **Admin → System Tools → Editor Analytics**.
- Test the **English | Bahasa Indonesia** toggle, date presets/filters, **Editor Summary**, **Subject × Editor Mapping**, **Item Drill-Down Log**, and the 3 **CSV Export** buttons.
- Confirm public security: accessing `https://<your-domain>/cgi/teliksandi_editor_analytics_data` without logging in must return **`HTTP 403 Forbidden`**.

### 8. Uninstall
1. Go to **Admin → System Tools → EPrints Bazaar** → click **Disable** → click **Uninstall**.
2. Remove `/etc/cron.d/eprints-teliksandi-editor-analytics` and run `generate_static <ARCHIVE_ID>`, `epadmin reload <ARCHIVE_ID>`, and `sudo systemctl restart apache2`.
3. *(Optional)* Drop the 3 summary tables from your archive database (`DROP TABLE IF EXISTS teliksandi_ea_subjects, teliksandi_ea_events, teliksandi_ea_state;`). Core EPrints tables are untouched.

---

## Bahasa Indonesia

### 1. Prasyarat
- **EPrints 3.3.x** (teruji pada EPrints 3.3.16), Apache2 dengan `mod_perl2`, MySQL/MariaDB.
- Modul Perl `JSON` (`sudo apt-get install -y libjson-perl` di Ubuntu/Debian bila belum ada).
- **Tanpa ketergantungan JavaScript/CDN eksternal.**

### 2. Pemasangan lewat EPrints Bazaar
1. **Dari EPrints Bazaar Online:**
   - Login sebagai **Admin** → buka **Admin → System Tools → EPrints Bazaar** → tab **Available**.
   - Cari **Teliksandi Editor Analytics** → klik **Install** → lalu klik **Enable**.
2. **Atau Unggah File `.epm` Manual (dari GitHub Releases / folder `dist/`):**
   - Unduh `teliksandi_editor_analytics-1.0.0.epm`.
   - Buka **Admin → System Tools → EPrints Bazaar**, unggah file `.epm`, klik **Install**, lalu klik **Enable**.

### 3. Jalankan Backfill Data Historis Satu Kali
Jalankan perintah ini **sebelum** memasang cron berkala agar 3 tabel ringkasan (`teliksandi_ea_events`, `teliksandi_ea_subjects`, `teliksandi_ea_state`) dibuat otomatis dan seluruh riwayat subjek editor terindeks lewat Diff XML Revisi:
```bash
sudo chmod 755 /usr/share/eprints3/archives/<ARCHIVE_ID>/bin/sync_teliksandi_editor_analytics
sudo -u eprints /usr/bin/perl /usr/share/eprints3/archives/<ARCHIVE_ID>/bin/sync_teliksandi_editor_analytics <ARCHIVE_ID> --rebuild --verbose
```

### 4. Pasang Cron Sinkronisasi Inkremental (Tiap 30 Menit)
Buat file `/etc/cron.d/eprints-teliksandi-editor-analytics`:
```cron
# Sinkronisasi inkremental Teliksandi Editor Analytics (tiap 30 menit)
SHELL=/bin/bash
PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin
*/30 * * * * eprints /usr/bin/perl /usr/share/eprints3/archives/<ARCHIVE_ID>/bin/sync_teliksandi_editor_analytics <ARCHIVE_ID> >/dev/null 2>&1
```

### 5. Refresh Aset Statis & Restart Apache
```bash
sudo -u eprints /usr/share/eprints3/bin/generate_static <ARCHIVE_ID>
sudo -u eprints /usr/share/eprints3/bin/epadmin reload <ARCHIVE_ID>
sudo systemctl restart apache2
```

### 6. Pengaturan Hak Akses & Field (Opsional)
Sunting `archives/<ARCHIVE_ID>/cfg/cfg.d/z_teliksandi_editor_analytics.pl`:
- `editor_can_view_all => 0` *(default)*: **Admin** melihat semua editor, sedangkan **Editor** hanya melihat kinerjanya sendiri. Ubah ke `1` jika editor diperbolehkan melihat statistik semua editor.

### 7. Verifikasi
- Login sebagai **Admin** atau **Editor** (lakukan *hard refresh* `Ctrl + Shift + R` bila perlu), lalu buka menu **Editor Analytics** di sidebar workspace atau **Admin → System Tools → Editor Analytics**.
- Uji tombol bahasa **English | Bahasa Indonesia**, filter rentang tanggal/tahun, tab **Rekap Editor / Subjek × Editor / Log Item**, dan tombol **Export CSV**.

### 8. Cara Uninstall
1. Buka **Admin → System Tools → EPrints Bazaar** → klik **Disable** → klik **Uninstall**.
2. Hapus `/etc/cron.d/eprints-teliksandi-editor-analytics`, lalu jalankan `generate_static <ARCHIVE_ID>`, `epadmin reload <ARCHIVE_ID>`, dan `sudo systemctl restart apache2`.
3. *(Opsional)* Hapus tabel ringkasan (`DROP TABLE IF EXISTS teliksandi_ea_subjects, teliksandi_ea_events, teliksandi_ea_state;`). Tabel inti EPrints tidak pernah diubah.
