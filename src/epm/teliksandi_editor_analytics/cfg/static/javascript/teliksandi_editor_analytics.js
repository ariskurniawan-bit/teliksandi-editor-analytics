/* ==========================================================================
   Teliksandi Editor Analytics Dashboard (v1.0.0)
   Zero-CDN Interactive Editor & Subject Mapping Analytics
   ========================================================================== */
(function () {
  "use strict";

  var root = document.getElementById("ts-ea-root");
  if (!root) return;

  var API_URL = root.getAttribute("data-api") || "/cgi/teliksandi_editor_analytics_data";
  var ROLE = root.getAttribute("data-role") || "editor";
  var CAN_VIEW_ALL = root.getAttribute("data-can-view-all") === "1";
  var VIEWER_UID = root.getAttribute("data-uid") || "";
  var REL_PATH = (root.getAttribute("data-relpath") || "").replace(/\/+$/, "");
  var EP_LANG = (root.getAttribute("data-eprints-lang") || "en").toLowerCase();

  var LANG_KEY = "ts_ea_ui_lang";
  var uiLang = "id";
  try {
    var saved = window.localStorage && window.localStorage.getItem(LANG_KEY);
    if (saved === "en" || saved === "id") uiLang = saved;
    else uiLang = EP_LANG.indexOf("id") === 0 ? "id" : "en";
  } catch (e) {
    uiLang = EP_LANG.indexOf("id") === 0 ? "id" : "en";
  }

  var DICT = {
    en: {
      title: "Teliksandi Editor Analytics",
      subtitle_all: "Editor subject assignment mapping (Revision XML Diff), approvals & review performance",
      subtitle_self: "Your personal subject assignment mapping, approvals & review activity",
      sync_new: "Sync New History",
      sync_rebuild: "Full Rebuild (XML Diff)",
      syncing: "Syncing...",
      sync_done: "Sync completed: {processed} new events ({diffs} XML diffs). Total indexed: {total}.",
      sync_err: "Sync failed: {err}",
      last_sync: "Last sync: {at} ({total} events indexed)",
      preset_all: "All Years",
      preset_year: "This Year",
      preset_quarter: "Last 90 Days",
      preset_month: "This Month",
      lbl_from: "From Date",
      lbl_to: "To Date",
      lbl_role: "Staff Role",
      lbl_editor: "Editor / Admin",
      lbl_div: "Division / Faculty",
      lbl_ctype: "Subject Change",
      lbl_subq: "Search Subject",
      ph_subq: "Code or subject name...",
      opt_all: "All",
      opt_editor: "Editor",
      opt_admin: "Admin",
      opt_added_fb: "Added (+) & Fallback",
      opt_added: "Added (+) Only (Strict Diff)",
      opt_removed: "Removed (-) Only",
      opt_all_changes: "All Changes",
      btn_apply: "Apply Filter",
      btn_reset: "Reset",
      kpi_items: "Items Subjected (Unique)",
      kpi_items_sub: "{n} subject edit events",
      kpi_assigns: "Subjects Assigned",
      kpi_assigns_sub: "{n} distinct subjects",
      kpi_approves: "Approved to Repository",
      kpi_approves_sub: "Across {n} active staff",
      kpi_returns: "Returned for Revision",
      kpi_returns_sub: "{n} other metadata edits",
      chart_title: "Monthly Editorial Activity (Last 24 Active Months)",
      leg_sub: "Items Subjected",
      leg_app: "Approved",
      leg_ret: "Returned",
      tab_editors: "Editor Summary",
      tab_subjects: "Subject × Editor Mapping",
      tab_items: "Item Drill-Down Log",
      exp_editors: "CSV: Editors",
      exp_subjects: "CSV: Subjects",
      exp_items: "CSV: Item Log",
      col_editor: "Editor",
      col_username: "Username",
      col_role: "Role",
      col_uniq_items: "Items Subjected",
      col_sub_edits: "Edit Events",
      col_assigns: "Total Subjects",
      col_uniq_subs: "Unique Subjects",
      col_approves: "Approved",
      col_returns: "Returned",
      col_meta: "Meta Edits",
      col_last: "Last Active",
      col_sub_id: "Subject ID",
      col_sub_name: "Subject Name",
      col_change: "Change",
      col_action: "Inspect",
      col_date: "Date",
      col_item: "Repository Item",
      col_rev: "Rev",
      col_act_type: "Event",
      col_diff_src: "Source",
      col_subjects: "Subjects Touched",
      act_filter: "Event Filter:",
      act_subject_edit: "Subject Edits",
      act_approve: "Approved to Archive",
      act_return: "Returned to Work Area",
      act_meta_edit: "Metadata Edits",
      act_all: "All Events",
      drill_btn: "View Items",
      no_data: "No matching records for the current filter.",
      loading: "Loading analytics data...",
      pager_info: "Showing {from}–{to} of {total} events",
      prev: "Prev",
      next: "Next",
      chg_added: "Added",
      chg_removed: "Removed",
      chg_final_fallback: "Final Fallback",
    },
    id: {
      title: "Teliksandi Editor Analytics",
      subtitle_all: "Pemetaan subjek per editor (berbasis Diff XML Revisi), persetujuan & kinerja review",
      subtitle_self: "Ringkasan pemetaan subjek, persetujuan & aktivitas review pribadi Anda",
      sync_new: "Sinkronkan Data Baru",
      sync_rebuild: "Rebuild Penuh (XML Diff)",
      syncing: "Menyinkronkan...",
      sync_done: "Sinkronisasi selesai: {processed} aktivitas baru ({diffs} diff XML). Total terindeks: {total}.",
      sync_err: "Sinkronisasi gagal: {err}",
      last_sync: "Sinkron terakhir: {at} ({total} aktivitas terindeks)",
      preset_all: "Semua Tahun",
      preset_year: "Tahun Ini",
      preset_quarter: "90 Hari Terakhir",
      preset_month: "Bulan Ini",
      lbl_from: "Dari Tanggal",
      lbl_to: "Sampai Tanggal",
      lbl_role: "Peran Staf",
      lbl_editor: "Editor / Admin",
      lbl_div: "Fakultas / Unit",
      lbl_ctype: "Perubahan Subjek",
      lbl_subq: "Cari Subjek",
      ph_subq: "Kode atau nama subjek...",
      opt_all: "Semua",
      opt_editor: "Editor",
      opt_admin: "Admin",
      opt_added_fb: "Ditambahkan (+) & Fallback",
      opt_added: "Hanya Ditambahkan (+)",
      opt_removed: "Hanya Dihapus (-)",
      opt_all_changes: "Semua Perubahan",
      btn_apply: "Terapkan Filter",
      btn_reset: "Reset",
      kpi_items: "Koleksi Di-subject-kan (Unik)",
      kpi_items_sub: "{n} kali aksi edit subjek",
      kpi_assigns: "Total Subjek Ditetapkan",
      kpi_assigns_sub: "{n} subjek berbeda",
      kpi_approves: "Disetujui ke Repository",
      kpi_approves_sub: "Oleh {n} staf aktif",
      kpi_returns: "Dikembalikan ke Penulis",
      kpi_returns_sub: "{n} edit metadata lain",
      chart_title: "Tren Aktivitas Bulanan (24 Bulan Aktif Terakhir)",
      leg_sub: "Koleksi Di-subject-kan",
      leg_app: "Disetujui",
      leg_ret: "Dikembalikan",
      tab_editors: "Rekap Kinerja Editor",
      tab_subjects: "Pemetaan Subjek × Editor",
      tab_items: "Log Rincian Item",
      exp_editors: "CSV: Rekap Editor",
      exp_subjects: "CSV: Subjek × Editor",
      exp_items: "CSV: Log Item",
      col_editor: "Editor",
      col_username: "Username",
      col_role: "Peran",
      col_uniq_items: "Koleksi Di-subject-kan",
      col_sub_edits: "Frekuensi Edit",
      col_assigns: "Total Subjek",
      col_uniq_subs: "Subjek Unik",
      col_approves: "Disetujui",
      col_returns: "Dikembalikan",
      col_meta: "Edit Lain",
      col_last: "Aktif Terakhir",
      col_sub_id: "Kode Subjek",
      col_sub_name: "Nama Subjek",
      col_change: "Status",
      col_action: "Rincian",
      col_date: "Tanggal",
      col_item: "Koleksi Repository",
      col_rev: "Rev",
      col_act_type: "Aksi",
      col_diff_src: "Sumber",
      col_subjects: "Subjek yang Dipilih",
      act_filter: "Filter Aktivitas:",
      act_subject_edit: "Edit Subjek",
      act_approve: "Disetujui ke Archive",
      act_return: "Dikembalikan",
      act_meta_edit: "Edit Metadata Lain",
      act_all: "Semua Aktivitas",
      drill_btn: "Lihat Item",
      no_data: "Tidak ada data yang cocok dengan filter saat ini.",
      loading: "Memuat data analitik...",
      pager_info: "Menampilkan {from}–{to} dari {total} aktivitas",
      prev: "Sebelumnya",
      next: "Berikutnya",
      chg_added: "Ditambahkan",
      chg_removed: "Dihapus",
      chg_final_fallback: "Fallback",
    }
  };

  function tr(key, vars) {
    var d = DICT[uiLang] || DICT.en;
    var s = d[key] || DICT.en[key] || key;
    if (vars) {
      Object.keys(vars).forEach(function (k) {
        s = s.replace("{" + k + "}", String(vars[k]));
      });
    }
    return s;
  }

  function escHtml(v) {
    return String(v === null || v === undefined ? "" : v)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;")
      .replace(/'/g, "&#39;");
  }

  var state = {
    tab: "editors",
    preset: "all",
    dateFrom: "",
    dateTo: "",
    role: "",
    userid: CAN_VIEW_ALL ? "" : VIEWER_UID,
    division: "all",
    changeType: "added_or_fallback",
    subjectQ: "",
    actionType: "subject_edit",
    page: 1,
    data: null,
    notice: "",
    loading: false
  };

  function buildQuery(extra) {
    var p = new URLSearchParams();
    if (state.userid) p.set("userid", state.userid);
    if (state.role) p.set("role", state.role);
    if (state.dateFrom) p.set("date_from", state.dateFrom);
    if (state.dateTo) p.set("date_to", state.dateTo);
    if (state.division && state.division !== "all") p.set("division", state.division);
    if (state.changeType) p.set("change_type", state.changeType);
    if (state.subjectQ) p.set("subject_q", state.subjectQ);
    if (state.actionType) p.set("action_type", state.actionType);
    p.set("page", String(state.page));
    if (extra) {
      Object.keys(extra).forEach(function (k) {
        p.set(k, String(extra[k]));
      });
    }
    return p.toString();
  }

  function fetchDashboard() {
    state.loading = true;
    renderShell();
    var url = API_URL + "?" + buildQuery({ mode: "dashboard" });
    fetch(url, { credentials: "same-origin" })
      .then(function (r) {
        if (!r.ok) throw new Error("HTTP " + r.status);
        return r.json();
      })
      .then(function (json) {
        state.data = json;
        state.loading = false;
        renderShell();
      })
      .catch(function (err) {
        state.loading = false;
        state.notice = "Error loading data: " + err.message;
        renderShell();
      });
  }

  function runSync(rebuild) {
    if (ROLE !== "admin") return;
    state.notice = tr("syncing");
    renderShell();
    var form = new URLSearchParams();
    form.set("mode", "sync");
    if (rebuild) form.set("rebuild", "1");

    fetch(API_URL, {
      method: "POST",
      credentials: "same-origin",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: form.toString()
    })
      .then(function (r) {
        if (!r.ok) throw new Error("HTTP " + r.status);
        return r.json();
      })
      .then(function (res) {
        state.notice = tr("sync_done", {
          processed: (res.processed || 0).toLocaleString(),
          diffs: (res.xml_diff_hits || 0).toLocaleString(),
          total: (res.total_events || 0).toLocaleString()
        });
        state.page = 1;
        fetchDashboard();
      })
      .catch(function (err) {
        state.notice = tr("sync_err", { err: err.message });
        renderShell();
      });
  }

  function applyPreset(name) {
    state.preset = name;
    var now = new Date();
    function iso(d) {
      return d.toISOString().slice(0, 10);
    }
    if (name === "year") {
      state.dateFrom = now.getFullYear() + "-01-01";
      state.dateTo = iso(now);
    } else if (name === "month") {
      var m = String(now.getMonth() + 1).padStart(2, "0");
      state.dateFrom = now.getFullYear() + "-" + m + "-01";
      state.dateTo = iso(now);
    } else if (name === "quarter") {
      var q = new Date(now.getTime() - 90 * 86400000);
      state.dateFrom = iso(q);
      state.dateTo = iso(now);
    } else {
      state.dateFrom = "";
      state.dateTo = "";
    }
    state.page = 1;
    fetchDashboard();
  }

  function drawChart() {
    var canvas = document.getElementById("ts-ea-chart");
    if (!canvas || !state.data || !state.data.trend) return;
    var trend = state.data.trend;
    var rect = canvas.getBoundingClientRect();
    var w = Math.max(300, Math.floor(rect.width || 680));
    var h = 220;
    var dpr = Math.min(2, window.devicePixelRatio || 1);
    canvas.width = w * dpr;
    canvas.height = h * dpr;
    var ctx = canvas.getContext("2d");
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, w, h);

    if (!trend.length) {
      ctx.fillStyle = "#64748b";
      ctx.font = "13px sans-serif";
      ctx.textAlign = "center";
      ctx.fillText(tr("no_data"), w / 2, h / 2);
      return;
    }

    var padL = 44, padR = 14, padT = 18, padB = 34;
    var cw = w - padL - padR;
    var ch = h - padT - padB;
    var maxVal = 1;
    trend.forEach(function (pt) {
      maxVal = Math.max(maxVal, pt.items_subjected, pt.approves, pt.returns);
    });

    ctx.strokeStyle = "#e2e8f0";
    ctx.lineWidth = 1;
    ctx.fillStyle = "#64748b";
    ctx.font = "11px sans-serif";
    ctx.textAlign = "right";
    for (var g = 0; g <= 4; g++) {
      var gy = padT + (ch * g) / 4;
      var gv = Math.round(maxVal * (1 - g / 4));
      ctx.beginPath();
      ctx.moveTo(padL, gy);
      ctx.lineTo(w - padR, gy);
      ctx.stroke();
      ctx.fillText(gv.toLocaleString(), padL - 6, gy + 4);
    }

    var step = cw / trend.length;
    var bw = Math.max(3, Math.min(18, step * 0.34));
    trend.forEach(function (pt, idx) {
      var cx = padL + idx * step + step * 0.5;
      var hSub = (pt.items_subjected / maxVal) * ch;
      var hApp = (pt.approves / maxVal) * ch;
      ctx.fillStyle = "#071e3d";
      ctx.fillRect(cx - bw - 1, padT + ch - hSub, bw, hSub);
      ctx.fillStyle = "#16a34a";
      ctx.fillRect(cx + 1, padT + ch - hApp, bw, hApp);

      if (trend.length <= 12 || idx % Math.ceil(trend.length / 8) === 0 || idx === trend.length - 1) {
        ctx.fillStyle = "#475569";
        ctx.textAlign = "center";
        ctx.fillText(pt.month, cx, h - 10);
      }
    });

    ctx.strokeStyle = "#d97706";
    ctx.lineWidth = 2;
    ctx.beginPath();
    trend.forEach(function (pt, idx) {
      var cx = padL + idx * step + step * 0.5;
      var cy = padT + ch - (pt.returns / maxVal) * ch;
      if (idx === 0) ctx.moveTo(cx, cy);
      else ctx.lineTo(cx, cy);
    });
    ctx.stroke();
  }

  function renderShell() {
    var d = state.data;
    var meta = (d && d.meta) || {};
    var sum = (d && d.summary) || {};
    var opts = (d && d.filter_options) || { staff: [], divisions: [] };

    var html = [];
    html.push('<div class="ts-ea-header">');
    html.push('<div class="ts-ea-title-wrap">');
    html.push('<h2>' + escHtml(tr("title")) + '</h2>');
    html.push('<p class="ts-ea-sub">' + escHtml(CAN_VIEW_ALL ? tr("subtitle_all") : tr("subtitle_self")) + '</p>');
    if (meta.last_sync_at) {
      html.push('<p class="ts-ea-sub">' + escHtml(tr("last_sync", { at: meta.last_sync_at, total: (meta.total_events || 0).toLocaleString() })) + '</p>');
    }
    html.push('</div>');

    html.push('<div class="ts-ea-head-actions">');
    html.push('<div class="ts-ea-lang-pill">');
    html.push('<button type="button" class="ts-ea-lang-btn' + (uiLang === "en" ? " is-active" : "") + '" data-lang="en">English</button>');
    html.push('<button type="button" class="ts-ea-lang-btn' + (uiLang === "id" ? " is-active" : "") + '" data-lang="id">Bahasa Indonesia</button>');
    html.push('</div>');
    if (ROLE === "admin") {
      html.push('<button type="button" id="ts-ea-sync-btn" class="ts-ea-btn ts-ea-btn-primary">' + escHtml(tr("sync_new")) + '</button>');
      html.push('<button type="button" id="ts-ea-rebuild-btn" class="ts-ea-btn ts-ea-btn-gold">' + escHtml(tr("sync_rebuild")) + '</button>');
    }
    html.push('</div></div>');

    if (state.notice) {
      html.push('<div class="ts-ea-notice">' + escHtml(state.notice) + '</div>');
    }

    // Filters Card
    html.push('<div class="ts-ea-card">');
    html.push('<div class="ts-ea-presets">');
    [
      ["all", tr("preset_all")],
      ["year", tr("preset_year")],
      ["quarter", tr("preset_quarter")],
      ["month", tr("preset_month")]
    ].forEach(function (pr) {
      html.push('<button type="button" class="ts-ea-preset-btn' + (state.preset === pr[0] ? " is-active" : "") + '" data-preset="' + pr[0] + '">' + escHtml(pr[1]) + '</button>');
    });
    html.push('</div>');

    html.push('<form id="ts-ea-filter-form" class="ts-ea-filters">');
    html.push('<div class="ts-ea-field"><label>' + escHtml(tr("lbl_from")) + '</label><input type="date" id="ts-ea-from" value="' + escHtml(state.dateFrom) + '"/></div>');
    html.push('<div class="ts-ea-field"><label>' + escHtml(tr("lbl_to")) + '</label><input type="date" id="ts-ea-to" value="' + escHtml(state.dateTo) + '"/></div>');

    if (CAN_VIEW_ALL) {
      html.push('<div class="ts-ea-field"><label>' + escHtml(tr("lbl_role")) + '</label><select id="ts-ea-role">');
      html.push('<option value="">' + escHtml(tr("opt_all")) + '</option>');
      html.push('<option value="editor"' + (state.role === "editor" ? " selected" : "") + '>' + escHtml(tr("opt_editor")) + '</option>');
      html.push('<option value="admin"' + (state.role === "admin" ? " selected" : "") + '>' + escHtml(tr("opt_admin")) + '</option>');
      html.push('</select></div>');

      html.push('<div class="ts-ea-field"><label>' + escHtml(tr("lbl_editor")) + '</label><select id="ts-ea-user">');
      html.push('<option value="">' + escHtml(tr("opt_all")) + '</option>');
      (opts.staff || []).forEach(function (st) {
        var sel = String(st.userid) === String(state.userid) ? " selected" : "";
        html.push('<option value="' + escHtml(st.userid) + '"' + sel + '>' + escHtml(st.name + " (" + st.username + ")") + '</option>');
      });
      html.push('</select></div>');
    }

    if ((opts.divisions || []).length) {
      html.push('<div class="ts-ea-field"><label>' + escHtml(tr("lbl_div")) + '</label><select id="ts-ea-div">');
      html.push('<option value="all">' + escHtml(tr("opt_all")) + '</option>');
      opts.divisions.forEach(function (dv) {
        var sel = dv.id === state.division ? " selected" : "";
        html.push('<option value="' + escHtml(dv.id) + '"' + sel + '>' + escHtml(dv.name) + '</option>');
      });
      html.push('</select></div>');
    }

    html.push('<div class="ts-ea-field"><label>' + escHtml(tr("lbl_ctype")) + '</label><select id="ts-ea-ctype">');
    [
      ["added_or_fallback", tr("opt_added_fb")],
      ["added", tr("opt_added")],
      ["removed", tr("opt_removed")],
      ["all", tr("opt_all_changes")]
    ].forEach(function (ct) {
      html.push('<option value="' + ct[0] + '"' + (state.changeType === ct[0] ? " selected" : "") + '>' + escHtml(ct[1]) + '</option>');
    });
    html.push('</select></div>');

    html.push('<div class="ts-ea-field"><label>' + escHtml(tr("lbl_subq")) + '</label><input type="search" id="ts-ea-subq" value="' + escHtml(state.subjectQ) + '" placeholder="' + escHtml(tr("ph_subq")) + '"/></div>');

    html.push('<div class="ts-ea-field" style="flex-direction:row;gap:0.4rem;">');
    html.push('<button type="submit" class="ts-ea-btn ts-ea-btn-primary">' + escHtml(tr("btn_apply")) + '</button>');
    html.push('<button type="button" id="ts-ea-reset" class="ts-ea-btn">' + escHtml(tr("btn_reset")) + '</button>');
    html.push('</div>');
    html.push('</form></div>');

    if (state.loading && !d) {
      html.push('<div class="ts-ea-card ts-ea-empty">' + escHtml(tr("loading")) + '</div>');
      root.innerHTML = html.join("");
      bindEvents();
      return;
    }

    // KPI Cards
    html.push('<div class="ts-ea-kpis">');
    html.push('<div class="ts-ea-kpi"><div class="ts-ea-kpi-label">' + escHtml(tr("kpi_items")) + '</div><div class="ts-ea-kpi-val">' + (sum.unique_items_subjected || 0).toLocaleString() + '</div><div class="ts-ea-kpi-sub">' + escHtml(tr("kpi_items_sub", { n: (sum.subject_edits || 0).toLocaleString() })) + '</div></div>');
    html.push('<div class="ts-ea-kpi ts-ea-kpi-gold"><div class="ts-ea-kpi-label">' + escHtml(tr("kpi_assigns")) + '</div><div class="ts-ea-kpi-val">' + (sum.subject_assignments || 0).toLocaleString() + '</div><div class="ts-ea-kpi-sub">' + escHtml(tr("kpi_assigns_sub", { n: (sum.unique_subjects || 0).toLocaleString() })) + '</div></div>');
    html.push('<div class="ts-ea-kpi ts-ea-kpi-green"><div class="ts-ea-kpi-label">' + escHtml(tr("kpi_approves")) + '</div><div class="ts-ea-kpi-val">' + (sum.approves || 0).toLocaleString() + '</div><div class="ts-ea-kpi-sub">' + escHtml(tr("kpi_approves_sub", { n: (sum.active_editors || 0).toLocaleString() })) + '</div></div>');
    html.push('<div class="ts-ea-kpi ts-ea-kpi-amber"><div class="ts-ea-kpi-label">' + escHtml(tr("kpi_returns")) + '</div><div class="ts-ea-kpi-val">' + (sum.returns || 0).toLocaleString() + '</div><div class="ts-ea-kpi-sub">' + escHtml(tr("kpi_returns_sub", { n: (sum.meta_edits || 0).toLocaleString() })) + '</div></div>');
    html.push('</div>');

    // Trend Chart
    html.push('<div class="ts-ea-card"><div class="ts-ea-chart-head"><h3>' + escHtml(tr("chart_title")) + '</h3>');
    html.push('<div class="ts-ea-legend"><span><i style="background:#071e3d"></i>' + escHtml(tr("leg_sub")) + '</span><span><i style="background:#16a34a"></i>' + escHtml(tr("leg_app")) + '</span><span><i style="background:#d97706"></i>' + escHtml(tr("leg_ret")) + '</span></div>');
    html.push('</div><canvas id="ts-ea-chart"></canvas></div>');

    // Data Tabs Card
    html.push('<div class="ts-ea-card">');
    html.push('<div class="ts-ea-tabs-bar"><div class="ts-ea-tabs">');
    [
      ["editors", tr("tab_editors")],
      ["subjects", tr("tab_subjects")],
      ["items", tr("tab_items")]
    ].forEach(function (tb) {
      html.push('<button type="button" class="ts-ea-tab-btn' + (state.tab === tb[0] ? " is-active" : "") + '" data-tab="' + tb[0] + '">' + escHtml(tb[1]) + '</button>');
    });
    html.push('</div><div class="ts-ea-export-row">');
    html.push('<a class="ts-ea-btn ts-ea-btn-sm" href="' + escHtml(API_URL + "?" + buildQuery({ mode: "export", report: "editors" })) + '">' + escHtml(tr("exp_editors")) + '</a>');
    html.push('<a class="ts-ea-btn ts-ea-btn-sm" href="' + escHtml(API_URL + "?" + buildQuery({ mode: "export", report: "subjects" })) + '">' + escHtml(tr("exp_subjects")) + '</a>');
    html.push('<a class="ts-ea-btn ts-ea-btn-sm" href="' + escHtml(API_URL + "?" + buildQuery({ mode: "export", report: "items" })) + '">' + escHtml(tr("exp_items")) + '</a>');
    html.push('</div></div>');

    if (state.tab === "editors") {
      var eds = (d && d.editors) || [];
      html.push('<div class="ts-ea-table-wrap"><table class="ts-ea-table"><thead><tr>');
      ["col_editor", "col_username", "col_role", "col_uniq_items", "col_sub_edits", "col_assigns", "col_uniq_subs", "col_approves", "col_returns", "col_meta", "col_last"].forEach(function (c) {
        html.push('<th>' + escHtml(tr(c)) + '</th>');
      });
      html.push('</tr></thead><tbody>');
      if (!eds.length) {
        html.push('<tr><td colspan="11" class="ts-ea-empty">' + escHtml(tr("no_data")) + '</td></tr>');
      } else {
        eds.forEach(function (ed) {
          var rcls = ed.usertype === "admin" ? "ts-ea-pill-admin" : "ts-ea-pill-editor";
          html.push('<tr>');
          html.push('<td><button type="button" class="ts-ea-link-btn" data-pick-uid="' + escHtml(ed.userid) + '">' + escHtml(ed.name) + '</button></td>');
          html.push('<td>' + escHtml(ed.username) + '</td>');
          html.push('<td><span class="ts-ea-pill ' + rcls + '">' + escHtml(ed.usertype) + '</span></td>');
          html.push('<td class="ts-ea-num"><strong>' + ed.unique_items_subjected.toLocaleString() + '</strong></td>');
          html.push('<td class="ts-ea-num">' + ed.subject_edits.toLocaleString() + '</td>');
          html.push('<td class="ts-ea-num">' + ed.subject_assignments.toLocaleString() + '</td>');
          html.push('<td class="ts-ea-num">' + ed.unique_subjects.toLocaleString() + '</td>');
          html.push('<td class="ts-ea-num">' + ed.approves.toLocaleString() + '</td>');
          html.push('<td class="ts-ea-num">' + ed.returns.toLocaleString() + '</td>');
          html.push('<td class="ts-ea-num">' + ed.meta_edits.toLocaleString() + '</td>');
          html.push('<td>' + escHtml(ed.last_active) + '</td>');
          html.push('</tr>');
        });
      }
      html.push('</tbody></table></div>');
    } else if (state.tab === "subjects") {
      var smap = (d && d.subject_map) || [];
      html.push('<div class="ts-ea-table-wrap"><table class="ts-ea-table"><thead><tr>');
      ["col_editor", "col_sub_id", "col_sub_name", "col_change", "col_uniq_items", "col_sub_edits", "col_last", "col_action"].forEach(function (c) {
        html.push('<th>' + escHtml(tr(c)) + '</th>');
      });
      html.push('</tr></thead><tbody>');
      if (!smap.length) {
        html.push('<tr><td colspan="8" class="ts-ea-empty">' + escHtml(tr("no_data")) + '</td></tr>');
      } else {
        smap.forEach(function (row) {
          var ccls = row.change_type === "added" ? "ts-ea-pill-added" : (row.change_type === "removed" ? "ts-ea-pill-removed" : "ts-ea-pill-fallback");
          html.push('<tr>');
          html.push('<td><strong>' + escHtml(row.editor_name) + '</strong> <small>(' + escHtml(row.username) + ')</small></td>');
          html.push('<td><code>' + escHtml(row.subjectid) + '</code></td>');
          html.push('<td>' + escHtml(row.subject_name) + '</td>');
          html.push('<td><span class="ts-ea-pill ' + ccls + '">' + escHtml(tr("chg_" + row.change_type)) + '</span></td>');
          html.push('<td class="ts-ea-num"><strong>' + row.unique_items.toLocaleString() + '</strong></td>');
          html.push('<td class="ts-ea-num">' + row.action_count.toLocaleString() + '</td>');
          html.push('<td>' + escHtml(row.last_date) + '</td>');
          html.push('<td><button type="button" class="ts-ea-btn ts-ea-btn-sm" data-drill-uid="' + escHtml(row.userid) + '" data-drill-sub="' + escHtml(row.subjectid) + '">' + escHtml(tr("drill_btn")) + '</button></td>');
          html.push('</tr>');
        });
      }
      html.push('</tbody></table></div>');
    } else {
      var logs = (d && d.items_log) || [];
      html.push('<div style="display:flex;align-items:center;gap:0.5rem;margin-bottom:0.7rem;flex-wrap:wrap;">');
      html.push('<span style="font-size:0.8rem;font-weight:700;color:#475569;">' + escHtml(tr("act_filter")) + '</span>');
      html.push('<select id="ts-ea-act-filter" style="padding:0.32rem 0.6rem;border-radius:8px;border:1px solid #cbd5e1;background:#f8fafc;font-size:0.82rem;">');
      [
        ["subject_edit", tr("act_subject_edit")],
        ["approve", tr("act_approve")],
        ["return", tr("act_return")],
        ["meta_edit", tr("act_meta_edit")],
        ["all", tr("act_all")]
      ].forEach(function (af) {
        html.push('<option value="' + af[0] + '"' + (state.actionType === af[0] ? " selected" : "") + '>' + escHtml(af[1]) + '</option>');
      });
      html.push('</select></div>');

      html.push('<div class="ts-ea-table-wrap"><table class="ts-ea-table"><thead><tr>');
      ["col_date", "col_editor", "col_item", "col_rev", "col_act_type", "col_diff_src", "col_subjects"].forEach(function (c) {
        html.push('<th>' + escHtml(tr(c)) + '</th>');
      });
      html.push('</tr></thead><tbody>');
      if (!logs.length) {
        html.push('<tr><td colspan="7" class="ts-ea-empty">' + escHtml(tr("no_data")) + '</td></tr>');
      } else {
        logs.forEach(function (lg) {
          var itemUrl = REL_PATH + "/" + lg.eprintid + "/";
          var subsHtml = (lg.subjects || []).map(function (s) {
            var sc = s.change_type === "added" ? " is-added" : (s.change_type === "removed" ? " is-removed" : "");
            var prefix = s.change_type === "added" ? "+ " : (s.change_type === "removed" ? "- " : "");
            return '<span class="ts-ea-sub-chip' + sc + '">' + escHtml(prefix + s.subjectid + " · " + s.name) + '</span>';
          }).join("");
          html.push('<tr>');
          html.push('<td style="white-space:nowrap">' + escHtml(lg.event_date) + '</td>');
          html.push('<td><strong>' + escHtml(lg.editor_name) + '</strong></td>');
          html.push('<td><a href="' + escHtml(itemUrl) + '" target="_blank" rel="noopener">#' + escHtml(lg.eprintid) + '</a> · ' + escHtml(lg.title) + '</td>');
          html.push('<td class="ts-ea-num">r' + escHtml(lg.revision) + '</td>');
          html.push('<td><span class="ts-ea-pill">' + escHtml(lg.action_type) + '</span></td>');
          html.push('<td>' + escHtml(lg.diff_source || "—") + '</td>');
          html.push('<td>' + (subsHtml || "—") + '</td>');
          html.push('</tr>');
        });
      }
      html.push('</tbody></table></div>');

      var totLog = meta.log_total || 0;
      var perP = meta.per_page || 30;
      var fromN = totLog ? ((meta.page - 1) * perP + 1) : 0;
      var toN = Math.min(totLog, meta.page * perP);
      html.push('<div class="ts-ea-pager">');
      html.push('<span>' + escHtml(tr("pager_info", { from: fromN, to: toN, total: totLog.toLocaleString() })) + '</span>');
      html.push('<div style="display:flex;gap:0.4rem;">');
      html.push('<button type="button" id="ts-ea-prev" class="ts-ea-btn ts-ea-btn-sm"' + (meta.page <= 1 ? " disabled" : "") + '>' + escHtml(tr("prev")) + '</button>');
      html.push('<button type="button" id="ts-ea-next" class="ts-ea-btn ts-ea-btn-sm"' + (toN >= totLog ? " disabled" : "") + '>' + escHtml(tr("next")) + '</button>');
      html.push('</div></div>');
    }

    html.push('</div>');
    root.innerHTML = html.join("");
    bindEvents();
    drawChart();
  }

  function bindEvents() {
    var langBtns = root.querySelectorAll(".ts-ea-lang-btn");
    for (var i = 0; i < langBtns.length; i++) {
      langBtns[i].addEventListener("click", function () {
        uiLang = this.getAttribute("data-lang") === "id" ? "id" : "en";
        try { if (window.localStorage) window.localStorage.setItem(LANG_KEY, uiLang); } catch (e) {}
        renderShell();
      });
    }

    var syncBtn = document.getElementById("ts-ea-sync-btn");
    if (syncBtn) syncBtn.addEventListener("click", function () { runSync(false); });
    var rebBtn = document.getElementById("ts-ea-rebuild-btn");
    if (rebBtn) rebBtn.addEventListener("click", function () { runSync(true); });

    var preBtns = root.querySelectorAll(".ts-ea-preset-btn");
    for (var p = 0; p < preBtns.length; p++) {
      preBtns[p].addEventListener("click", function () {
        applyPreset(this.getAttribute("data-preset"));
      });
    }

    var fForm = document.getElementById("ts-ea-filter-form");
    if (fForm) {
      fForm.addEventListener("submit", function (ev) {
        ev.preventDefault();
        state.dateFrom = (document.getElementById("ts-ea-from") || {}).value || "";
        state.dateTo = (document.getElementById("ts-ea-to") || {}).value || "";
        state.preset = "custom";
        var rEl = document.getElementById("ts-ea-role");
        if (rEl) state.role = rEl.value;
        var uEl = document.getElementById("ts-ea-user");
        if (uEl) state.userid = uEl.value;
        var dEl = document.getElementById("ts-ea-div");
        if (dEl) state.division = dEl.value;
        var cEl = document.getElementById("ts-ea-ctype");
        if (cEl) state.changeType = cEl.value;
        var qEl = document.getElementById("ts-ea-subq");
        if (qEl) state.subjectQ = qEl.value.trim();
        state.page = 1;
        fetchDashboard();
      });
    }

    var rst = document.getElementById("ts-ea-reset");
    if (rst) {
      rst.addEventListener("click", function () {
        state.preset = "all";
        state.dateFrom = "";
        state.dateTo = "";
        state.role = "";
        state.userid = CAN_VIEW_ALL ? "" : VIEWER_UID;
        state.division = "all";
        state.changeType = "added_or_fallback";
        state.subjectQ = "";
        state.actionType = "subject_edit";
        state.page = 1;
        fetchDashboard();
      });
    }

    var tabBtns = root.querySelectorAll(".ts-ea-tab-btn");
    for (var t = 0; t < tabBtns.length; t++) {
      tabBtns[t].addEventListener("click", function () {
        state.tab = this.getAttribute("data-tab");
        renderShell();
      });
    }

    var pickBtns = root.querySelectorAll("[data-pick-uid]");
    for (var k = 0; k < pickBtns.length; k++) {
      pickBtns[k].addEventListener("click", function () {
        if (CAN_VIEW_ALL) state.userid = this.getAttribute("data-pick-uid");
        state.tab = "subjects";
        state.page = 1;
        fetchDashboard();
      });
    }

    var drillBtns = root.querySelectorAll("[data-drill-sub]");
    for (var d = 0; d < drillBtns.length; d++) {
      drillBtns[d].addEventListener("click", function () {
        if (CAN_VIEW_ALL) state.userid = this.getAttribute("data-drill-uid") || "";
        state.subjectQ = this.getAttribute("data-drill-sub") || "";
        state.actionType = "subject_edit";
        state.tab = "items";
        state.page = 1;
        fetchDashboard();
      });
    }

    var actSel = document.getElementById("ts-ea-act-filter");
    if (actSel) {
      actSel.addEventListener("change", function () {
        state.actionType = this.value;
        state.page = 1;
        fetchDashboard();
      });
    }

    var prevBtn = document.getElementById("ts-ea-prev");
    if (prevBtn) prevBtn.addEventListener("click", function () {
      if (state.page > 1) { state.page--; fetchDashboard(); }
    });
    var nextBtn = document.getElementById("ts-ea-next");
    if (nextBtn) nextBtn.addEventListener("click", function () {
      state.page++; fetchDashboard();
    });
  }

  window.addEventListener("resize", drawChart);
  fetchDashboard();
})();
