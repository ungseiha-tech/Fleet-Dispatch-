/* =====================================================================
   HPM CleanOps — live mode
   Runs only when config.js has the Supabase URL + key (window.LIVE).
     • Cleaner phone (default address):  activation by QR, offline outbox,
       sync every minute / when signal returns, real camera QR scanning.
     • Control Room (address ending #admin): email login, live data,
       realtime updates, phone activation codes, saves supervisor actions.
   Also registers the service worker so the app opens with no internet.
   ===================================================================== */

/* ---------- install as an app (both modes) ---------- */
let deferredInstall = null;
addEventListener('beforeinstallprompt', e => { e.preventDefault(); deferredInstall = e; });
if ('serviceWorker' in navigator && (location.protocol === 'https:' || /^(localhost|127\.0\.0\.1)$/.test(location.hostname))) {
  navigator.serviceWorker.register('sw.js').catch(() => {});
}
const isStandalone = () => matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;

/* ---------- shared helpers ---------- */
const CFG = window.CLEANOPS_CONFIG || {};
const db = window.LIVE && window.supabase ? window.supabase.createClient(CFG.SUPABASE_URL, CFG.SUPABASE_ANON_KEY) : null;
const LS = {
  get(k, d) { try { const v = JSON.parse(localStorage.getItem(k)); return v ?? d; } catch (e) { return d; } },
  set(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); return true; } catch (e) { return false; } },
  del(k) { try { localStorage.removeItem(k); } catch (e) {} },
};
const K = { token: 'cleanops-token', outbox: 'cleanops-outbox', state: 'cleanops-state' };
function uid() {
  if (crypto.randomUUID) return crypto.randomUUID();
  const b = crypto.getRandomValues(new Uint8Array(16)); b[6] = b[6] & 15 | 64; b[8] = b[8] & 63 | 128;
  const h = [...b].map(x => x.toString(16).padStart(2, '0')).join('');
  return `${h.slice(0, 8)}-${h.slice(8, 12)}-${h.slice(12, 16)}-${h.slice(16, 20)}-${h.slice(20)}`;
}
const localDay = () => { const d = new Date(); return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`; };
const photoPath = () => `${localDay()}/${uid()}.jpg`;
const esc = v => String(v ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const ms = v => v ? Date.parse(v) : null;

function setSites(list) { // list: [{id,name,icon,zones:[{id,name}]}]
  SITES.length = 0;
  list.forEach(s => SITES.push({ id: s.id, name: s.name, icon: s.icon, zones: s.zones.map(z => z.name), zoneIds: s.zones.map(z => z.id) }));
}
function zoneIdOf(siteId, zoneName) { const s = site(siteId); return s && s.zoneIds ? s.zoneIds[s.zones.indexOf(zoneName)] : null; }

/* ---------- QR camera (both modes) ---------- */
function parseCode(text) {
  const t = String(text).trim();
  try { const u = new URL(t); return { activation: u.searchParams.get('a'), zone: null }; } catch (e) {}
  return { activation: null, zone: t.replace(/^HPM:/i, '').toUpperCase() };
}
function startScanner(onText, onFail, hint) {
  const ov = document.createElement('div');
  ov.className = 'scanov';
  ov.innerHTML = `<video playsinline muted></video><div class="scanbox"></div><div class="scanhint">${hint || '📷'}</div>
    <div class="scanbar"><button class="kbtn ghost" data-x="cancel">⬅</button>${onFail ? '<button class="kbtn gold" data-x="manual">✋</button>' : ''}</div>`;
  document.body.appendChild(ov);
  let stream = null, stopped = false;
  const end = () => { stopped = true; if (stream) stream.getTracks().forEach(t => t.stop()); ov.remove(); };
  ov.querySelector('[data-x=cancel]').onclick = end;
  const m = ov.querySelector('[data-x=manual]'); if (m) m.onclick = () => { end(); onFail(); };
  if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) { end(); if (onFail) onFail(); return; }
  navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' }, audio: false }).then(s => {
    if (stopped) { s.getTracks().forEach(t => t.stop()); return; }
    stream = s;
    const v = ov.querySelector('video'); v.srcObject = s; v.play().catch(() => {});
    const c = document.createElement('canvas'), g = c.getContext('2d', { willReadFrequently: true });
    const loop = () => {
      if (stopped) return;
      if (v.readyState >= 2 && v.videoWidth) {
        const k = Math.min(1, 640 / Math.max(v.videoWidth, v.videoHeight));
        c.width = v.videoWidth * k; c.height = v.videoHeight * k;
        g.drawImage(v, 0, 0, c.width, c.height);
        const r = jsQR(g.getImageData(0, 0, c.width, c.height).data, c.width, c.height, { inversionAttempts: 'attemptBoth' });
        if (r && r.data) { end(); onText(r.data); return; }
      }
      setTimeout(loop, 120);
    };
    loop();
  }).catch(() => { end(); if (onFail) onFail(); });
}

/* =====================================================================
   CLEANER PHONE
   ===================================================================== */
let token = null, outbox = [], syncing = false, syncErr = '', lastOk = 0;

function queue(kind, p, task_id) {
  outbox.push({ id: uid(), kind, ts: new Date().toISOString(), task_id: task_id || null, p: p || {} });
  if (!LS.set(K.outbox, outbox)) { // phone storage full: keep the event, drop the oldest unsent photo copy
    const e = outbox.find(x => x.p && x.p.data); if (e) { delete e.p.data; e.p.lost = true; LS.set(K.outbox, outbox); }
  }
  setTimeout(sync, 300);
}

function mapMyTask(t, meId) {
  return { id: t.id, site: t.site, zone: t.zone, qr: t.zone_id, type: t.type, pri: t.pri, assignee: meId,
    due: ms(t.due), dur: (t.dur_min || 30) * 60e3, status: t.status, checklist: t.checklist || [],
    start: ms(t.started_at), end: ms(t.ended_at), photos: Array.from({ length: t.photos || 0 }, (_, i) => i ? 'after' : 'before'),
    rating: t.rating, log: [], note: t.note || '' };
}
function applyPull(d) {
  setSites(d.sites || []);
  const me = d.me;
  S = { staff: [{ id: me.id, name: me.name, role: me.role, team: me.team, site: me.site, clockIn: ms(me.clock_in), status: me.status, lastSeen: null }],
        teams: [], tasks: (d.tasks || []).map(t => mapMyTask(t, me.id)), issues: [], feed: [], tid: 0 };
  mob.staff = me.id;
  if (mob.open && !S.tasks.some(t => t.id === mob.open)) mob.open = null;
}
async function pull() {
  const { data, error } = await db.rpc('cleaner_pull', { p_token: token });
  if (error) throw error;
  applyPull(data); saveCleaner();
}
async function sync() {
  if (!token || syncing) return;
  if (!navigator.onLine) { badge(); return; }
  syncing = true; badge();
  try {
    for (const e of outbox) {               // 1. photos first
      if (e.p && e.p.data) {
        const blob = await (await fetch(e.p.data)).blob();
        const { error } = await db.storage.from('photos').upload(e.p.path || e.p.photo, blob, { contentType: 'image/jpeg' });
        if (error && !/exists|duplicate/i.test(error.message)) throw error;
        delete e.p.data; LS.set(K.outbox, outbox);
      }
    }
    while (outbox.length) {                 // 2. then the events, oldest first
      const batch = outbox.slice(0, 100);
      const { error } = await db.rpc('cleaner_push', { p_token: token, p_events: batch.map(({ id, kind, ts, task_id, p }) => ({ id, kind, ts, task_id, p })) });
      if (error) throw error;
      const sent = new Set(batch.map(e => e.id));
      outbox = outbox.filter(e => !sent.has(e.id)); LS.set(K.outbox, outbox);
    }
    await pull();                           // 3. fresh jobs from the office
    syncErr = ''; lastOk = Date.now();
    render();
  } catch (err) {
    syncErr = String((err && err.message) || err);
    if (/device not active/i.test(syncErr)) { forgetDevice(); }
  }
  syncing = false; badge();
}
function saveCleaner() { LS.set(K.state, { S, sites: SITES.map(s => ({ id: s.id, name: s.name, icon: s.icon, zones: s.zones.map((n, i) => ({ id: s.zoneIds[i], name: n })) })) }); }
function forgetDevice() { token = null; LS.del(K.token); LS.del(K.state); outbox = []; LS.del(K.outbox); renderActivation('❌ 📵'); }

function badge() {
  const h = document.querySelector('#screen .khead'); if (!h || !token) return;
  let b = h.querySelector('.ksync');
  if (!b) { b = document.createElement('button'); b.className = 'kmini ksync'; b.onclick = () => { tone('ok'); sync(); }; h.insertBefore(b, h.querySelector('.sp')); }
  const n = outbox.length;
  b.textContent = !navigator.onLine ? `📵${n ? ' ' + n : ''}` : syncing ? '☁️…' : n ? `☁️⏳${n}` : syncErr ? '☁️⚠️' : '☁️✅';
  b.title = !navigator.onLine ? 'No internet — saved on the phone, will send later' : n ? n + ' waiting to send' : syncErr ? 'Problem: ' + syncErr : 'All sent';
  b.style.background = !navigator.onLine || n ? 'rgba(194,124,14,.85)' : syncErr ? 'rgba(163,54,54,.85)' : 'rgba(47,111,78,.85)';
}
function installBanner() {
  if (isStandalone() || LS.get('cleanops-noinstall', false)) return '';
  const ios = /iphone|ipad|ipod/i.test(navigator.userAgent);
  if (!deferredInstall && !ios) return '';
  return `<div class="kinstall"><span>📲</span><div>${ios ? '⬆️ → ➕ <small>Share → Add to Home Screen</small>' : '<small>Add to home screen</small>'}</div>
    ${ios ? '' : '<button class="kbtn gold" onclick="doInstall()">⬇️</button>'}<button class="kbtn ghost" onclick="LS.set(\'cleanops-noinstall\',true);render()">✕</button></div>`;
}
async function doInstall() { if (!deferredInstall) return; deferredInstall.prompt(); try { await deferredInstall.userChoice; } catch (e) {} deferredInstall = null; render(); }

function renderActivation(msg) {
  const sc = $('screen'); if (!sc) return;
  sc.innerHTML = `<div class="khead"><span class="klogo">HPM</span><span class="sp"></span>
      <button class="kmini" onclick="lang=lang==='km'?'en':'km';renderActivation()">${lang === 'km' ? 'ខ្មែរ' : 'EN'}</button></div>
    <div class="kbody">
      <div class="kq">📱🔑<small>${lang === 'km' ? 'សុំកូដពីប្រធានក្រុម' : 'Ask your team leader for the code'}</small></div>
      ${msg ? `<div class="kbig-msg shake" style="background:#FBEDEA;padding:12px"><b style="color:var(--rust)">${msg}</b></div>` : ''}
      <button class="kgiant blue" onclick="scanActivation()">📷<small>${lang === 'km' ? 'ស្កេនកូដ' : 'Scan code'}</small></button>
      <details class="kmanual"><summary>⌨️ code</summary>
        <input id="actCode" maxlength="8" autocomplete="off" autocapitalize="characters" placeholder="ABCD2345" style="font-size:24px;text-align:center;letter-spacing:4px;margin:8px 0">
        <button class="kbtn" style="width:100%" onclick="activate($('actCode').value)">✅</button></details>
    </div>`;
}
function scanActivation() {
  startScanner(text => { const c = parseCode(text); activate(c.activation || c.zone); }, null, '📱🔑');
}
async function activate(code) {
  code = String(code || '').trim().toUpperCase();
  if (!code) return;
  if (!navigator.onLine) { tone('bad'); renderActivation('📵'); return; }
  const { data, error } = await db.rpc('activate_device', { p_code: code, p_label: navigator.userAgent.slice(0, 110) });
  if (error) { tone('bad'); renderActivation(lang === 'km' ? 'កូដមិនត្រឹមត្រូវ' : 'Code not valid'); return; }
  token = data.token; LS.set(K.token, token);
  history.replaceState(null, '', location.pathname);
  tone('win');
  try { await pull(); } catch (e) {}
  startCleanerLoops(); render(); say('start');
}

function manualZonePick(taskId) { // used only if the camera cannot be used; the job is marked "manual" for supervisors
  const t = S.tasks.find(x => x.id === taskId), s = site(t.site);
  const ov = document.createElement('div'); ov.className = 'scanov light';
  ov.innerHTML = `<div class="kq" style="margin-top:20px">✋ 📍</div><div class="kgrid" style="padding:12px;overflow:auto">${s.zones.map((z, i) =>
    `<button class="ktile" data-z="${esc(s.zoneIds[i])}"><span>${zi(z)}</span><small>${esc(z)}</small></button>`).join('')}</div>
    <div class="scanbar"><button class="kbtn ghost" data-x="cancel">⬅</button></div>`;
  document.body.appendChild(ov);
  ov.querySelector('[data-x=cancel]').onclick = () => ov.remove();
  ov.querySelectorAll('[data-z]').forEach(b => b.onclick = () => { ov.remove(); mob.scanMethod = 'manual'; scan(taskId, b.dataset.z); mob.scanMethod = 'qr'; });
}

let cleanerLoops = false;
function startCleanerLoops() {
  if (cleanerLoops) return; cleanerLoops = true;
  sync();
  setInterval(sync, 60e3);
  setInterval(() => { if (!mob.modal) render(); }, 30e3);
  addEventListener('online', () => { badge(); sync(); });
  addEventListener('offline', badge);
  document.addEventListener('visibilitychange', () => { if (!document.hidden) sync(); });
}

function hookCleaner() {
  save = saveCleaner;
  reportIssue = function (o) { S.issues.push({ id: Date.now(), t: now(), site: o.site, zone: o.zone || '', kind: o.kind, msg: o.msg, by: o.by, open: true }); };
  const _scan = scan;
  scan = function (id, code) {
    const t = S.tasks.find(x => x.id === id), ok = code === t.qr;
    _scan(id, code);
    queue(ok ? 'start' : 'wrong_qr', { qr: code, method: mob.scanMethod || 'qr' }, id);
  };
  const _ck = ckT; ckT = function (id, i, v) { _ck(id, i, v); queue('check', { i, ok: v }, id); };
  const _add = addPhoto;
  addPhoto = function (t, d) {
    queue('photo', { kind: t.photos.length ? 'after' : 'before', path: photoPath(), data: d }, t.id);
    _add(t, d);
    if (t.status === 'done') queue('finish', {}, t.id);
  };
  const _clock = clock; clock = function (on) { _clock(on); queue(on ? 'clock_in' : 'clock_out'); };
  const _tb = toggleBreak; toggleBreak = function () { _tb(); queue(st(mob.staff).status === 'break' ? 'break_start' : 'break_end'); };
  const _send = sendIssue;
  sendIssue = function () {
    const p = PROB.find(x => x[0] === mob.prob), photo = mob.issuePhoto, path = photo ? photoPath() : null;
    const cur = S.tasks.find(t => t.status === 'progress');
    _send();
    queue('issue', { kind: p[2], msg: p[2], zone_id: cur ? cur.qr : null, photo: path, data: photo || undefined });
  };
  const _kgo = kgo;
  kgo = function (o) {
    if (o && o.modal === 'scan') {
      const id = mob.open; _kgo({ modal: null }); say('scan');
      startScanner(text => { const c = parseCode(text); scan(id, c.zone || ''); }, () => manualZonePick(id), '📷 QR');
      return;
    }
    _kgo(o);
  };
  const _rp = renderPhone;
  renderPhone = function () {
    if (!token) return renderActivation();
    if (!S || !S.staff || !S.staff.length) {
      $('screen').innerHTML = `<div class="khead"><span class="klogo">HPM</span><span class="sp"></span></div><div class="kbody"><div class="kbig-msg"><span>📶⏳</span></div></div>`;
      return;
    }
    _rp();
    const b = document.querySelector('#screen .kbody');
    const ib = installBanner(); if (b && ib && !mob.open && !mob.modal) b.insertAdjacentHTML('afterbegin', ib);
    badge();
  };
}

function bootCleaner() {
  document.body.classList.add('kiosk');
  hookCleaner();
  token = LS.get(K.token, null);
  outbox = LS.get(K.outbox, []);
  const saved = LS.get(K.state, null);
  if (saved && saved.S) { S = saved.S; setSites(saved.sites || []); mob.staff = S.staff[0] && S.staff[0].id; }
  else S = { staff: [], teams: [], tasks: [], issues: [], feed: [], tid: 0 };
  go('mobile');
  const a = new URLSearchParams(location.search).get('a');
  if (!token && a) { activate(a); return; }
  if (token) startCleanerLoops();
}

/* =====================================================================
   CONTROL ROOM (supervisors)
   ===================================================================== */
let meAdmin = null, today = localDay(), photoIdx = {}, reloadTimer = null;

async function fetchAll(make) { // PostgREST returns max 1000 rows per call
  let out = [], from = 0;
  for (;;) {
    const { data, error } = await make().range(from, from + 999);
    if (error) throw error;
    out = out.concat(data); if (data.length < 1000) return out; from += 1000;
  }
}
async function loadAll() {
  try {
    const td = await db.rpc('app_today'); if (!td.error && td.data) today = td.data;
    const yd = new Date(Date.parse(today) - 864e5).toISOString().slice(0, 10);
    const [sites, zones, teams, staff, tasks, photos, issues, events] = await Promise.all([
      fetchAll(() => db.from('sites').select('*').order('id')),
      fetchAll(() => db.from('zones').select('*').eq('active', true).order('id')),
      fetchAll(() => db.from('teams').select('*').order('id')),
      fetchAll(() => db.from('staff').select('*').eq('active', true).order('id')),
      fetchAll(() => db.from('tasks').select('*').or(`work_date.eq.${today},and(work_date.gte.${yd},status.in.(pending,progress,rework))`).order('due')),
      fetchAll(() => db.from('task_photos').select('task_id,kind,path').gte('taken_at', yd)),
      fetchAll(() => db.from('issues').select('*').or(`open.eq.true,created_at.gte.${today}`).order('created_at')),
      db.from('events').select('*').order('client_ts', { ascending: false }).limit(60).then(r => { if (r.error) throw r.error; return r.data; }),
    ]);
    setSites(sites.map(s => ({ ...s, zones: zones.filter(z => z.site_id === s.id) })));
    const zmap = Object.fromEntries(zones.map(z => [z.id, z]));
    photoIdx = {}; photos.forEach(p => (photoIdx[p.task_id] = photoIdx[p.task_id] || []).push(p));
    const prevOpen = drawerTask;
    S = {
      staff: staff.map(s => ({ id: s.id, name: s.name, role: s.role, team: s.team_id, site: s.site_id, clockIn: ms(s.clock_in), status: s.status, lastSeen: ms(s.last_seen) })),
      teams: teams.map(t => ({ id: t.id, name: t.name, site: t.site_id })),
      tasks: tasks.filter(t => zmap[t.zone_id]).map(t => ({
        id: t.id, site: zmap[t.zone_id].site_id, zone: zmap[t.zone_id].name, qr: t.zone_id, type: t.type, pri: t.pri,
        assignee: t.assignee || '', due: ms(t.due), dur: t.dur_min * 60e3, status: t.status, checklist: t.checklist || [],
        start: ms(t.started_at), end: ms(t.ended_at), photos: (photoIdx[t.id] || []).sort((a, b) => a.kind < b.kind ? 1 : -1).map(p => p.kind),
        rating: t.rating, note: (t.start_method === 'manual' ? '✋ Started without QR scan (camera not available). ' : '') + (t.note || ''),
        log: [{ t: ms(t.created_at), m: 'Created' }].concat(t.started_at ? [{ t: ms(t.started_at), m: (t.start_method === 'manual' ? 'Started (manual zone pick)' : 'QR scanned · started') }] : [],
          t.ended_at ? [{ t: ms(t.ended_at), m: 'Completed with photo proof' }] : [], t.rating ? [{ t: ms(t.ended_at), m: 'Rated ' + t.rating + '★' }] : []),
      })),
      issues: issues.map(i => ({ id: i.id, t: ms(i.created_at), site: i.site_id, zone: (zmap[i.zone_id] || {}).name || '—', kind: i.kind, msg: i.msg, by: i.by_staff, open: i.open, photoPath: i.photo_path })),
      feed: [], tid: 0,
    };
    const name = id => (S.staff.find(s => s.id === id) || { name: id || '?' }).name;
    const tz = id => { const t = S.tasks.find(x => x.id === id); return t ? `${t.zone} (${site(t.site).name})` : (id || ''); };
    const TXT = { clock_in: () => 'clocked in', clock_out: () => 'clocked out', break_start: () => 'started break', break_end: () => 'ended break',
      start: e => 'started ' + tz(e.task_id) + (e.payload.method === 'manual' ? ' ✋ without QR' : ''), finish: e => 'completed ' + tz(e.task_id),
      wrong_qr: e => '⚠ scanned the WRONG QR for ' + tz(e.task_id), issue: e => '🆘 reported ' + (e.payload.kind || 'a problem') };
    S.feed = events.filter(e => TXT[e.kind]).map(e => ({ t: ms(e.client_ts), who: name(e.staff_id), m: TXT[e.kind](e) }));
    const sn = document.querySelector('.nav[data-v=staff]'); if (sn) sn.lastChild.textContent = `Staff (${S.staff.length})`;
    fillSelects();
    render();
    if (prevOpen && S.tasks.some(t => t.id === prevOpen)) openTask(prevOpen, true);
  } catch (err) { toast('⚠ Could not load: ' + (err.message || err)); }
}
const reloadSoon = () => { clearTimeout(reloadTimer); reloadTimer = setTimeout(loadAll, 1200); };
const persist = (q, msg) => q.then(({ error }) => { if (error) toast('⚠ Not saved: ' + error.message); else if (msg) toast(msg); });

async function activatePhone(staffId) {
  const s = st(staffId);
  const { data: code, error } = await db.rpc('create_activation', { p_staff: staffId });
  if (error) { toast('⚠ ' + error.message); return; }
  const url = location.origin + location.pathname + '?a=' + code;
  const qr = qrcode(0, 'M'); qr.addData(url); qr.make();
  drawerTask = null;
  $('drawer').innerHTML = `<header><div class="row" style="justify-content:space-between"><h2>Activate phone</h2><button class="btn sm gold" onclick="closeDrawer()">✕</button></div></header>
    <div class="body"><div class="card" style="text-align:center">
      <div class="row" style="justify-content:center;margin-bottom:8px"><span class="av">${esc(ini(s.name))}</span><b>${esc(s.name)}</b><span class="muted">${esc(s.id)}</span></div>
      <div style="max-width:300px;margin:auto">${qr.createSvgTag({ cellSize: 6, margin: 2, scalable: true })}</div>
      <div class="osw" style="font-size:34px;letter-spacing:6px;color:var(--navy);margin-top:8px">${esc(code)}</div>
      <div class="note" style="text-align:left;margin-top:10px">
        1. The cleaner opens their phone camera and points it at this code.<br>
        2. They tap the link that appears. The app opens and links to them, no password.<br>
        3. Help them add it to the home screen (Android: tap ⬇️ in the app; iPhone: Share → Add to Home Screen, then scan this code once more inside the app).<br>
        The code works for 48 hours. To block a lost phone, use 📵 on the Staff page.</div>
      <button class="btn ghost" style="margin-top:10px" onclick="navigator.clipboard&&navigator.clipboard.writeText('${url}').then(()=>toast('Link copied'))">Copy link</button>
    </div></div>`;
  $('drawer').classList.add('on'); $('scrim').classList.add('on');
}
async function revokePhones(staffId) {
  const b = event && event.target;
  if (b && !b.dataset.armed) { b.dataset.armed = 1; b.textContent = 'Sure? 📵'; setTimeout(() => { if (b.isConnected) { delete b.dataset.armed; b.textContent = '📵'; } }, 4000); return; }
  persist(db.from('devices').update({ revoked: true }).eq('staff_id', staffId).eq('revoked', false), 'Phones blocked for ' + st(staffId).name);
}

function hookAdmin() {
  const _v = verify;
  verify = function (t, r, sim) { _v(t, r, sim); persist(db.from('tasks').update({ status: t.status, rating: r }).eq('id', t.id)); };
  const saveTask = t => persist(db.from('tasks').update({ assignee: t.assignee, status: t.status, due: new Date(t.due).toISOString(), started_at: t.start ? new Date(t.start).toISOString() : null }).eq('id', t.id));
  const _dr = doReassign; doReassign = function (id) { _dr(id); saveTask(S.tasks.find(x => x.id === id)); };
  const _ra = reassign; reassign = function (id) { _ra(id); saveTask(S.tasks.find(x => x.id === id)); };
  const _ci = closeIssue;
  closeIssue = function (id) { _ci(id); persist(db.from('issues').update({ open: false, resolved_at: new Date().toISOString(), resolved_by: meAdmin.id }).eq('id', id)); };
  submitNew = async function () {
    const siteId = $('nSite').value, zone = $('nZone').value;
    const row = { zone_id: zoneIdOf(siteId, zone), type: $('nType').value, pri: $('nPri').value, work_date: today,
      due: new Date(now() + $('nDue').value * 60e3).toISOString(), note: $('nNote').value };
    const { data, error } = await db.from('tasks').insert(row).select('id,assignee').single();
    if (error) { toast('⚠ ' + error.message); return; }
    await loadAll(); openTask(data.id, true);
    toast(data.assignee ? 'Dispatched to ' + st(data.assignee).name : '⚠ No cleaner available at this site — assign one');
  };
  const _ot = openTask;
  openTask = function (id, refresh) {
    _ot(id, refresh);
    const t = S.tasks.find(x => x.id === id), ps = photoIdx[id];
    if (!refresh && t && ps && ps.length && !t.signed) {
      db.storage.from('photos').createSignedUrls(ps.map(p => p.path), 3600).then(({ data }) => {
        if (!data) return;
        t.photos = data.map(d => d.signedUrl).filter(Boolean); t.signed = true;
        if (drawerTask === id) _ot(id, true);
      });
    }
  };
  save = () => {};
}

function renderLogin(msg) {
  let ov = $('loginOv');
  if (!ov) { ov = document.createElement('div'); ov.id = 'loginOv'; ov.className = 'loginov'; document.body.appendChild(ov); }
  ov.innerHTML = `<form class="card" style="width:min(380px,92vw);display:flex;flex-direction:column;gap:10px">
    <div class="brand"><div class="mark">HPM</div><div><b style="color:var(--navy)">CleanOps</b><small style="color:var(--muted)">CONTROL ROOM</small></div></div>
    ${msg ? `<div class="alert"><div>${esc(msg)}</div></div>` : ''}
    <label>Email<input id="lgE" type="email" autocomplete="username" required></label>
    <label>Password<input id="lgP" type="password" autocomplete="current-password" required></label>
    <button class="btn gold big">Sign in</button></form>`;
  ov.querySelector('form').onsubmit = async e => {
    e.preventDefault();
    const { error } = await db.auth.signInWithPassword({ email: $('lgE').value.trim(), password: $('lgP').value });
    if (error) renderLogin(error.message); else { ov.remove(); bootAdmin(); }
  };
}
async function bootAdmin() {
  document.body.classList.add('live-admin');
  const { data: { session } } = await db.auth.getSession();
  if (!session) return renderLogin();
  const { data: me } = await db.from('staff').select('*').eq('auth_user', session.user.id).maybeSingle();
  if (!me || !['Team Leader', 'Supervisor', 'Manager'].includes(me.role)) {
    await db.auth.signOut();
    return renderLogin('This login is not linked to a supervisor in the staff list. Ask the system admin to put your login id in staff.auth_user.');
  }
  meAdmin = me;
  hookAdmin();
  $('liveFoot').innerHTML = `<div><span class="dot live"></span>Live · ${esc(me.name)}</div><div id="clock"></div>
    <div style="margin-top:8px"><a href="qr-sheet.html" style="color:var(--gold)">Print zone QR stickers</a></div>
    <div style="margin-top:4px"><a href="#" id="signOut" style="color:#B9C2D6">Sign out</a></div>`;
  $('signOut').onclick = async e => { e.preventDefault(); await db.auth.signOut(); location.reload(); };
  S = { staff: [], teams: [], tasks: [], issues: [], feed: [], tid: 0 };
  if (view === 'mobile') view = 'dash';
  go(view);
  await loadAll();
  db.channel('cleanops-live')
    .on('postgres_changes', { event: '*', schema: 'public', table: 'tasks' }, reloadSoon)
    .on('postgres_changes', { event: '*', schema: 'public', table: 'issues' }, reloadSoon)
    .on('postgres_changes', { event: '*', schema: 'public', table: 'staff' }, reloadSoon)
    .on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'events' }, reloadSoon)
    .subscribe();
  setInterval(loadAll, 120e3);
  setInterval(render, 30e3);
}

/* ---------- start ---------- */
if (window.LIVE) {
  if (!db) { document.body.insertAdjacentHTML('afterbegin', '<div class="alert" style="margin:10px">Could not load the database library.</div>'); }
  else if (location.hash === '#admin' || new URLSearchParams(location.search).has('admin')) bootAdmin();
  else bootCleaner();
}
