// 언제 와요? — 가족 보드
import {
  $, $$, esc, uid, familyCode, normalizeCode, dayKey, dayField, parseDay, addDays,
  fmtTime, fmtClock, fmtHM, hmToDate, fmtDate, fmtDuration, ago, josa, dday, WEEK, pad,
} from './util.js';
import { store, storage, DEL, isDemoCode } from './store.js';

// ───────────────────────── 기본 데이터 ─────────────────────────

const PRESETS = [
  { role: '엄마', emoji: '👩', kind: 'adult', color: '#ffd36e' },
  { role: '아빠', emoji: '👨', kind: 'adult', color: '#8fc1ff' },
  { role: '할머니', emoji: '👵', kind: 'adult', color: '#ffb3c7' },
  { role: '할아버지', emoji: '👴', kind: 'adult', color: '#b6e3a1' },
  { role: '삼촌', emoji: '🧔', kind: 'adult', color: '#c9b6ff' },
  { role: '이모', emoji: '👩‍🦰', kind: 'adult', color: '#ffc59e' },
  { role: '고모', emoji: '👱‍♀️', kind: 'adult', color: '#a7e6e0' },
  { role: '큰아이', emoji: '🧒', kind: 'kid', color: '#ffcf8a' },
  { role: '작은아이', emoji: '👧', kind: 'kid', color: '#ffb8d9' },
  { role: '막내', emoji: '👶', kind: 'kid', color: '#bfe8ff' },
];
const EMOJIS = ['👩', '👨', '👵', '👴', '🧔', '👩‍🦰', '👱‍♀️', '👱', '🧑', '🧒', '👦', '👧', '👶', '🐶', '🐱', '🐰', '🦊', '🐻', '🐼', '🦁'];
const COLORS = ['#ffd36e', '#8fc1ff', '#ffb3c7', '#b6e3a1', '#c9b6ff', '#ffc59e', '#a7e6e0', '#ffcf8a', '#ffb8d9', '#bfe8ff'];

const HOME = { key: 'home', icon: '🏠', text: '집에 있어요' };
const ADULT_STATUS = [
  HOME,
  { key: 'work', icon: '🏢', text: '회사에서 일하는 중' },
  { key: 'coming', icon: '🚗', text: '집에 가는 중' },
  { key: 'pickup', icon: '🚸', text: '데리러 가는 중' },
  { key: 'shop', icon: '🛒', text: '장 보는 중' },
  { key: 'exercise', icon: '🏃', text: '운동하는 중' },
  { key: 'hospital', icon: '🏥', text: '병원에 있어요' },
  { key: 'out', icon: '🚶', text: '외출 중' },
  { key: 'trip', icon: '✈️', text: '출장 중' },
];
const KID_STATUS = [
  HOME,
  { key: 'school', icon: '🏫', text: '학교에 있어요' },
  { key: 'kinder', icon: '🎒', text: '유치원에 있어요' },
  { key: 'academy', icon: '✏️', text: '학원에 있어요' },
  { key: 'play', icon: '🛝', text: '놀이터에 있어요' },
  { key: 'friend', icon: '🧸', text: '친구 집에 있어요' },
  { key: 'coming', icon: '🚶', text: '집에 가는 중' },
];
const KID_MSGS = [
  { icon: '🏠', text: '집에 왔어요' },
  { icon: '🍚', text: '배고파요' },
  { icon: '💕', text: '보고 싶어요' },
  { icon: '📞', text: '전화해 주세요' },
  { icon: '📚', text: '숙제 다 했어요' },
  { icon: '😴', text: '졸려요' },
];
const DEFAULT_ROUTINE = ['🪥 양치하기', '📚 숙제하기', '🎒 가방 챙기기', '📖 책 읽기'];
const ETA_CHIPS = [[10, '10분'], [20, '20분'], [30, '30분'], [60, '1시간'], [90, '1시간 반'], [120, '2시간']];
const THEMES = [
  { key: 'sky', name: '하늘', sw: '#6aa8ff' },
  { key: 'mint', name: '민트', sw: '#3cc6a0' },
  { key: 'peach', name: '복숭아', sw: '#ff9a76' },
  { key: 'lavender', name: '라벤더', sw: '#9b8cff' },
  { key: 'lemon', name: '레몬', sw: '#f2c230' },
  { key: 'pink', name: '분홍', sw: '#ff7fb0' },
  { key: 'night', name: '밤하늘', sw: '#2b3550' },
];

const LS = { code: 'fb.code', me: 'fb.me', board: 'fb.boardMode' };

const S = {
  code: null,
  me: null,
  data: null,
  view: 'board',
  boardMode: false,
  meTarget: null,
  calMonth: null,
  calDay: dayKey(),
  openMember: null,
  modal: null,
  setup: null,
  seenMsgs: null,
  lastStatus: {},
  unsub: null,
  wakeLock: null,
  lastMinute: -1,
};

// ───────────────────────── 시작 ─────────────────────────

boot();

async function boot() {
  applyTheme('sky');
  bindEvents();
  registerSW();
  await store.init();
  if (store.initError) {
    const c = store.initError.code || '';
    toast(c.includes('admin-restricted') || c.includes('operation-not-allowed')
      ? '⚠️ Firebase 익명 로그인이 꺼져 있어 이 기기에만 저장돼요'
      : '⚠️ 가족 동기화에 연결하지 못해 이 기기에만 저장돼요', 8000);
  }

  const params = new URLSearchParams(location.search);
  if (params.has('family') || params.has('demo')) history.replaceState(null, '', location.pathname + location.hash);

  if (params.has('demo')) {
    await startDemo();
  } else if (params.get('family')) {
    const code = normalizeCode(params.get('family'));
    if (code !== storage.get(LS.code)) {
      if (await safeExists(code)) {
        storage.set(LS.code, code);
        storage.remove(LS.me);
      } else {
        toast('가족 보드를 찾지 못했어요. 코드를 확인해 주세요.');
      }
    }
  }

  S.code = storage.get(LS.code);
  S.me = storage.get(LS.me);
  S.boardMode = storage.get(LS.board) === '1';
  S.view = (location.hash || '#board').slice(1) || 'board';

  if (!S.code) renderWelcome();
  else connect(S.code);

  setInterval(tick, 1000);
}

async function safeExists(code) {
  try { return await store.exists(code); } catch (e) { console.error(e); return false; }
}

function connect(code) {
  S.unsub?.();
  S.data = null;
  S.seenMsgs = null;
  S.lastStatus = {};
  $('#view').innerHTML = `<div class="loading">가족 보드를 불러오는 중…</div>`;
  S.unsub = store.subscribe(code, (data, err) => {
    if (err) {
      const denied = err.code === 'permission-denied';
      $('#view').innerHTML = `<div class="loading">보드를 불러오지 못했어요.<br>
        <small>${denied ? 'Firestore 보안 규칙을 확인해 주세요 (family_board/firestore.rules).' : esc(err.message)}</small><br><br>
        <button class="btn ghost" data-act="leave">처음 화면으로</button></div>`;
      return;
    }
    if (data === null) {
      toast('가족 보드가 없어졌어요.');
      leaveFamily(true);
      return;
    }
    const first = !S.data;
    S.data = data;
    watchChanges(first);
    applyTheme(data.theme || 'sky');
    if (S.me && S.me !== 'board' && !data.members?.[S.me]) S.me = null;
    render();
  });
}

// ───────────────────────── 도우미 ─────────────────────────

const members = () => Object.values(S.data?.members || {}).sort((a, b) => (a.order ?? 0) - (b.order ?? 0));
const member = (id) => S.data?.members?.[id];
const kids = () => members().filter((m) => m.kind === 'kid');
const adults = () => members().filter((m) => m.kind !== 'kid');
const update = (patches) => store.update(S.code, patches).catch((e) => {
  console.error(e);
  toast('저장하지 못했어요. 인터넷 연결을 확인해 주세요.');
});

function newMember(preset, order) {
  const m = {
    id: uid(),
    name: preset.role,
    emoji: preset.emoji,
    kind: preset.kind,
    color: preset.color,
    order,
    status: { ...HOME, at: Date.now() },
    eta: null,
    weekly: null,
    routine: {},
    routineDone: {},
  };
  if (m.kind === 'kid') {
    DEFAULT_ROUTINE.forEach((text, i) => { m.routine[uid()] = { text, order: i }; });
  }
  return m;
}

function newFamily(name, presets) {
  const data = {
    name,
    theme: 'sky',
    nightDim: true,
    createdAt: Date.now(),
    members: {},
    events: {},
    pickup: {},
    messages: {},
  };
  presets.forEach((p, i) => {
    const m = newMember(p, i);
    data.members[m.id] = m;
  });
  return data;
}

function routineOf(m) {
  return Object.entries(m.routine || {})
    .map(([id, r]) => ({ id, ...r }))
    .sort((a, b) => (a.order ?? 0) - (b.order ?? 0));
}
function routineCount(m) {
  const items = routineOf(m);
  const done = m.routineDone?.[dayField()] || {};
  return { total: items.length, done: items.filter((r) => done[r.id]).length };
}

function eventsOn(key) {
  return Object.entries(S.data?.events || {})
    .map(([id, e]) => ({ id, ...e }))
    .filter((e) => e.date === key)
    .sort((a, b) => (a.time || '99').localeCompare(b.time || '99'));
}

function weeklyToday(m, d = new Date()) {
  const w = m.weekly;
  if (!w || !w.days?.includes(d.getDay())) return null;
  return w;
}

/** 한 사람의 오늘 일정: 평소 일정(출퇴근 등) + 달력 일정 */
function todayItems(m) {
  const now = new Date();
  const items = [];
  const w = weeklyToday(m);
  if (w?.out) items.push({ time: w.out, text: `${w.label || '나가요'}` });
  if (w?.back) items.push({ time: w.back, text: '집에 와요' });
  for (const e of eventsOn(dayKey())) {
    if (e.memberId === m.id) items.push({ time: e.time, end: e.end, text: e.title });
  }
  items.sort((a, b) => (a.time || '99').localeCompare(b.time || '99'));
  return items.map((it) => {
    const endHM = it.end || it.time;
    return { ...it, past: endHM ? hmToDate(endHM) < now : false };
  });
}

/** 언제 와요? 계산 */
function etaInfo(m, now = Date.now()) {
  if (m.status?.key === 'home') return { type: 'home' };
  if (m.eta?.at) {
    const remaining = m.eta.at - now;
    if (remaining > -3 * 3_600_000) return { type: 'eta', at: m.eta.at, setAt: m.eta.setAt || now, remaining };
  }
  const w = weeklyToday(m);
  if (w?.back) {
    const at = hmToDate(w.back).getTime();
    if (at > now) return { type: 'usual', at };
  }
  return { type: 'unknown' };
}

function parentsLabel() {
  const names = adults().map((m) => m.name);
  if (names.includes('엄마') && names.includes('아빠')) return '엄마아빠';
  return names.slice(0, 2).join('·') || '가족';
}

// ───────────────────────── 화면 그리기 ─────────────────────────

function isEditing(root) {
  const a = document.activeElement;
  return a && root?.contains(a) && /^(INPUT|TEXTAREA|SELECT)$/.test(a.tagName) && a.type !== 'checkbox';
}

function render(force = false) {
  if (!S.data) return;
  const view = $('#view');
  if (!force && isEditing(view)) {
    view.dataset.stale = '1';
  } else {
    view.dataset.stale = '';
    const v = S.me ? S.view : 'whoami';
    view.innerHTML = ({
      board: renderBoard,
      me: renderMe,
      calendar: renderCalendar,
      settings: renderSettings,
      whoami: renderWhoAmI,
    }[v] || renderBoard)();
    updateClock();
  }
  renderTabbar();
  renderModal();
  document.body.classList.toggle('kiosk', S.boardMode && S.view === 'board');
  updateNight();
}

function renderTabbar() {
  const bar = $('#tabbar');
  if (!S.data || !S.me || (S.boardMode && S.view === 'board')) {
    bar.innerHTML = '';
    bar.hidden = true;
    return;
  }
  bar.hidden = false;
  const tabs = [
    ['board', '🏡', '가족 보드'],
    ['me', '🙋', '상태 바꾸기'],
    ['calendar', '📅', '달력'],
    ['settings', '⚙️', '설정'],
  ];
  bar.innerHTML = tabs.map(([k, i, t]) => `
    <button class="tab ${S.view === k ? 'on' : ''}" data-act="go" data-view="${k}">
      <span class="tab-i">${i}</span><span>${t}</span>
    </button>`).join('');
}

// ── 가족 보드 ──

function renderBoard() {
  const d = S.data;
  const list = members();
  const now = Date.now();
  return `
  <div class="board">
    <header class="board-head">
      <div>
        <div class="fam-pill">${esc(d.name)} 가족 보드</div>
        <h1 class="board-title">언제 와요?</h1>
      </div>
      <div class="clock-wrap">
        ${clockSVG(list, now)}
        <div class="digital"><div class="dtime" id="dtime"></div><div class="ddate" id="ddate"></div></div>
      </div>
    </header>
    <section class="rows">
      ${list.map((m) => rowHTML(m, now)).join('') || `<div class="empty">설정에서 가족을 추가해 주세요.</div>`}
    </section>
    ${footerHTML()}
    ${S.boardMode ? `<button class="kiosk-exit" data-act="exit-board" title="거실 보드 끄기">✕</button>` : ''}
    ${isDemoCode(S.code) ? `<div class="demo-ribbon">예시 보드예요 · <button data-act="leave-demo">우리 가족 보드 만들기</button></div>` : ''}
  </div>`;
}

function rowHTML(m, now) {
  const st = m.status || HOME;
  const rc = m.kind === 'kid' ? routineCount(m) : null;
  const items = todayItems(m);
  return `
  <article class="row" style="--c:${esc(m.color)}">
    <button class="who" data-act="open-status" data-id="${m.id}" title="${esc(m.name)} 상태 바꾸기">
      <span class="avatar">${esc(m.emoji)}</span>
      <span class="who-name">${esc(m.name)}</span>
      ${rc && rc.total ? `<span class="who-sub">루틴 ${rc.done}/${rc.total}</span>` : ''}
    </button>
    <div class="cell now">
      <div class="cell-label">${esc(josa(m.name, '은', '는'))} 지금 · ${ago(st.at)}</div>
      <div class="status"><span class="st-icon">${esc(st.icon || '📍')}</span><span class="st-text">${esc(st.text)}</span></div>
    </div>
    <div class="cell when">
      <div class="cell-label">언제 와요?</div>
      ${whenHTML(m, etaInfo(m, now), now)}
    </div>
    <div class="cell today">
      <div class="cell-label">오늘 일정</div>
      ${items.length ? `<ul class="today-list">${items.slice(0, 3).map((it) => `
        <li class="${it.past ? 'past' : ''}"><span class="dot"></span>
          <b>${fmtHM(it.time)}${it.end ? '~' + fmtHM(it.end).replace(/^오[전후] /, '') : ''}</b> ${esc(it.text)}</li>`).join('')}
        ${items.length > 3 ? `<li class="more">+${items.length - 3}개 더</li>` : ''}</ul>`
        : `<div class="muted">오늘은 일정이 없어요</div>`}
    </div>
  </article>`;
}

function whenHTML(m, e, now) {
  if (e.type === 'home') return `<span class="badge-home">🏠 집에 있어요</span>`;
  if (e.type === 'unknown') return `<div class="muted big-muted">아직 몰라요</div>`;
  if (e.type === 'usual') {
    return `<div class="eta-time soft">보통 ${fmtTime(e.at)}에 와요</div>
            <div class="eta-sub">평소 일정 · ${fmtDuration(e.at - now)} 남았어요</div>`;
  }
  if (e.remaining <= 0) {
    return `<div class="eta-time">${fmtTime(e.at)}에 온다고 했어요</div>
            <div class="eta-sub late">${fmtDuration(-e.remaining)} 지났어요 · 곧 올 거예요</div>`;
  }
  const span = Math.max(1, e.at - e.setAt);
  const pct = Math.min(100, Math.max(0, ((now - e.setAt) / span) * 100));
  return `<div class="eta-time">${fmtTime(e.at)}에 와요</div>
    <div class="track"><div class="track-fill" style="width:${pct}%"></div>
      <span class="track-me" style="left:${pct}%">${esc(m.emoji)}</span><span class="track-home">🏠</span></div>
    <div class="eta-sub">${fmtDuration(e.remaining)} 남았어요</div>`;
}

function footerHTML() {
  const today = dayKey();
  const pickId = S.data.pickup?.[today];
  const fam = eventsOn(today).filter((e) => !e.memberId);
  const ddays = Object.entries(S.data.events || {})
    .map(([id, e]) => ({ id, ...e }))
    .filter((e) => e.dday && e.date >= today)
    .sort((a, b) => a.date.localeCompare(b.date))
    .slice(0, 3);
  const kidList = kids();
  const rTotal = kidList.reduce((s, k) => s + routineCount(k).total, 0);
  const rDone = kidList.reduce((s, k) => s + routineCount(k).done, 0);
  const msgs = recentMessages(1);
  return `
  <footer class="board-foot">
    <div class="foot-col">
      <button class="tile tile-msg" data-act="open-msg">💌 ${esc(parentsLabel())}에게 말하기</button>
      ${kidList.length ? `<button class="tile tile-routine" data-act="open-routine">✅ 오늘 루틴 ${rDone}/${rTotal}</button>` : ''}
    </div>
    <div class="tile">
      <div class="tile-label">다가오는 날</div>
      ${ddays.length ? ddays.map((e) => `<div class="dd"><b>${dday(e.date)}</b> ${esc(e.title)}</div>`).join('')
        : `<div class="muted">달력에서 D-day를 넣어 보세요</div>`}
    </div>
    <div class="tile">
      <div class="tile-label">오늘 우리 가족</div>
      <div class="dd">🚸 픽업: <b>${pickId && member(pickId) ? esc(member(pickId).name) : '아직 안 정했어요'}</b></div>
      ${fam.slice(0, 2).map((e) => `<div class="dd">📌 ${e.time ? fmtHM(e.time) + ' ' : ''}${esc(e.title)}</div>`).join('')}
    </div>
    <div class="tile">
      <div class="tile-label">최근 메시지</div>
      ${msgs.length ? msgs.map(msgLine).join('') : `<div class="muted">아직 메시지가 없어요</div>`}
    </div>
  </footer>`;
}

function recentMessages(n) {
  return Object.entries(S.data.messages || {})
    .map(([id, m]) => ({ id, ...m }))
    .sort((a, b) => b.at - a.at)
    .slice(0, n);
}
function msgLine(msg) {
  const from = member(msg.from);
  return `<div class="msg-line"><span class="avatar xs" style="--c:${esc(from?.color || '#ddd')}">${esc(from?.emoji || '💬')}</span>
    <span><b>${esc(from?.name || '누군가')}</b> ${esc(msg.icon || '')} ${esc(msg.text)} <small class="muted">${ago(msg.at)}</small></span></div>`;
}

function clockSVG(list, now) {
  const ticks = Array.from({ length: 12 }, (_, i) => {
    const a = (i * 30 * Math.PI) / 180;
    const r1 = i % 3 === 0 ? 43 : 46;
    return `<line x1="${60 + r1 * Math.sin(a)}" y1="${60 - r1 * Math.cos(a)}" x2="${60 + 50 * Math.sin(a)}" y2="${60 - 50 * Math.cos(a)}" class="tick ${i % 3 === 0 ? 'major' : ''}"/>`;
  }).join('');
  // 12시간 안에 오는 가족을 시계 둘레에 표시
  const marks = list.map((m) => ({ m, e: etaInfo(m, now) }))
    .filter(({ e }) => (e.type === 'eta' || e.type === 'usual') && e.at - now < 12 * 3_600_000 && e.at - now > -3_600_000)
    .map(({ m, e }) => {
      const d = new Date(e.at);
      const deg = ((d.getHours() % 12) * 30 + d.getMinutes() * 0.5) * (Math.PI / 180);
      const x = 60 + 58 * Math.sin(deg);
      const y = 60 - 58 * Math.cos(deg);
      return `<g class="mark"><circle cx="${x}" cy="${y}" r="9" style="fill:${esc(m.color)}"/><text x="${x}" y="${y + 4}" text-anchor="middle">${esc(m.emoji)}</text></g>`;
    }).join('');
  return `<svg class="clock" viewBox="-10 -10 140 140" aria-hidden="true">
    <circle cx="60" cy="60" r="52" class="face"/>${ticks}
    <line id="hand-h" x1="60" y1="64" x2="60" y2="32" class="hand h"/>
    <line id="hand-m" x1="60" y1="66" x2="60" y2="18" class="hand m"/>
    <line id="hand-s" x1="60" y1="68" x2="60" y2="14" class="hand s"/>
    <circle cx="60" cy="60" r="3" class="pin"/>${marks}</svg>`;
}

function updateClock() {
  const d = new Date();
  const h = $('#hand-h');
  if (h) {
    h.setAttribute('transform', `rotate(${(d.getHours() % 12) * 30 + d.getMinutes() * 0.5} 60 60)`);
    $('#hand-m').setAttribute('transform', `rotate(${d.getMinutes() * 6 + d.getSeconds() * 0.1} 60 60)`);
    $('#hand-s').setAttribute('transform', `rotate(${d.getSeconds() * 6} 60 60)`);
  }
  const t = $('#dtime');
  if (t) {
    t.textContent = fmtClock(d);
    $('#ddate').textContent = fmtDate(d);
  }
}

// ── 이 기기는 누구? ──

function renderWhoAmI() {
  return `
  <div class="page narrow">
    <div class="hero-sm">${esc(S.data.name)} 가족 보드</div>
    <h2>이 기기는 누가 써요?</h2>
    <p class="muted">고르면 '상태 바꾸기'에서 바로 내 상태가 열려요. 나중에 설정에서 바꿀 수 있어요.</p>
    <div class="who-grid">
      ${members().map((m) => `
        <button class="who-card" data-act="pick-me" data-id="${m.id}" style="--c:${esc(m.color)}">
          <span class="avatar">${esc(m.emoji)}</span><b>${esc(m.name)}</b>
        </button>`).join('')}
      <button class="who-card board-card" data-act="pick-me" data-id="board">
        <span class="avatar">📺</span><b>거실 보드</b><small>태블릿·남는 폰</small>
      </button>
    </div>
  </div>`;
}

// ── 상태 바꾸기 ──

function statusEditorHTML(m) {
  const list = m.kind === 'kid' ? KID_STATUS : ADULT_STATUS;
  const st = m.status || HOME;
  const e = etaInfo(m);
  return `
  <div class="editor">
    <div class="ed-head">
      <span class="avatar sm" style="--c:${esc(m.color)}">${esc(m.emoji)}</span>
      <div><b>${esc(josa(m.name, '은', '는'))} 지금</b><div class="muted">${esc(st.icon)} ${esc(st.text)} · ${ago(st.at)}</div></div>
    </div>
    <div class="status-grid">
      ${list.map((s) => `<button class="st-btn ${st.key === s.key ? 'on' : ''}" data-act="set-status" data-id="${m.id}" data-key="${s.key}">
        <span class="st-btn-i">${s.icon}</span><span>${s.text}</span></button>`).join('')}
    </div>
    <div class="inline-form">
      <input class="inp" id="custom-${m.id}" maxlength="30" placeholder="직접 쓰기 (예: 할머니 댁에 있어요)">
      <button class="btn" data-act="custom-status" data-id="${m.id}">바꾸기</button>
    </div>
    <h4 class="ed-h">언제 와요?</h4>
    <div class="chips">
      ${ETA_CHIPS.map(([min, label]) => `<button class="chip" data-act="eta-add" data-id="${m.id}" data-min="${min}">${label} 뒤</button>`).join('')}
      <label class="chip chip-time">🕐 시간 고르기 <input type="time" data-change="eta-time" data-id="${m.id}"></label>
      <button class="chip ghost" data-act="eta-clear" data-id="${m.id}">모르겠어요</button>
    </div>
    <div class="eta-now">${e.type === 'eta' ? `👉 ${fmtTime(e.at)}에 온다고 보드에 보여요`
      : e.type === 'usual' ? `👉 평소 일정대로 ${fmtTime(e.at)}에 온다고 보여요`
      : e.type === 'home' ? '👉 집에 있다고 보여요' : '👉 아직 오는 시간을 몰라요'}</div>
  </div>`;
}

function renderMe() {
  const list = members();
  const targetId = member(S.meTarget) ? S.meTarget : (member(S.me) ? S.me : list[0]?.id);
  const m = member(targetId);
  const today = dayKey();
  const pick = S.data.pickup?.[today];
  const canNotify = 'Notification' in window && Notification.permission === 'default';
  return `
  <div class="page">
    <h2 class="page-title">상태 바꾸기</h2>
    <div class="member-tabs">
      ${list.map((x) => `<button class="mtab ${x.id === targetId ? 'on' : ''}" data-act="me-target" data-id="${x.id}" style="--c:${esc(x.color)}">
        <span class="avatar xs">${esc(x.emoji)}</span>${esc(x.name)}${x.id === S.me ? ' <small>(나)</small>' : ''}</button>`).join('')}
    </div>
    ${m ? `<section class="card">${statusEditorHTML(m)}</section>` : ''}
    <section class="card">
      <h3>🚸 오늘 픽업은 누가 가요?</h3>
      <div class="chips">
        ${adults().map((a) => `<button class="chip ${pick === a.id ? 'on' : ''}" data-act="set-pickup" data-date="${today}" data-id="${a.id}">${esc(a.emoji)} ${esc(a.name)}</button>`).join('')}
        <button class="chip ghost ${!pick ? 'on' : ''}" data-act="set-pickup" data-date="${today}" data-id="">안 정함</button>
      </div>
    </section>
    <section class="card">
      <div class="card-head"><h3>💬 가족 메시지</h3>
        ${canNotify ? `<button class="btn small" data-act="ask-notify">🔔 알림 켜기</button>` : ''}</div>
      ${recentMessages(15).map(msgLine).join('') || `<div class="muted">아이가 거실 보드에서 '${esc(parentsLabel())}에게 말하기'를 누르면 여기에 보여요.</div>`}
      <button class="btn ghost full" data-act="open-msg">✏️ 메시지 보내기</button>
    </section>
  </div>`;
}

// ── 달력 ──

function renderCalendar() {
  const base = S.calMonth ? parseDay(S.calMonth) : new Date();
  const y = base.getFullYear();
  const mo = base.getMonth();
  const first = new Date(y, mo, 1);
  const start = addDays(first, -first.getDay());
  const today = dayKey();
  const cells = [];
  for (let i = 0; i < 42; i++) {
    const d = addDays(start, i);
    if (i >= 35 && d.getMonth() !== mo) break;
    const key = dayKey(d);
    const evs = eventsOn(key);
    const pick = S.data.pickup?.[key];
    cells.push(`
      <button class="cal-cell ${d.getMonth() !== mo ? 'other' : ''} ${key === today ? 'today' : ''} ${key === S.calDay ? 'sel' : ''} wd${d.getDay()}"
        data-act="cal-day" data-date="${key}">
        <span class="cal-num">${d.getDate()}</span>
        ${evs.slice(0, 2).map((e) => `<span class="cal-ev ${e.dday ? 'dd' : ''}" style="--c:${esc(member(e.memberId)?.color || '#cfd8e8')}">${esc(e.title)}</span>`).join('')}
        ${evs.length > 2 ? `<span class="cal-more">+${evs.length - 2}</span>` : ''}
        ${pick && member(pick) ? `<span class="cal-pick" title="픽업">🚸${esc(member(pick).emoji)}</span>` : ''}
      </button>`);
  }
  const sel = parseDay(S.calDay);
  const selEvents = eventsOn(S.calDay);
  const selPick = S.data.pickup?.[S.calDay];
  const weeklyOnSel = members().map((m) => ({ m, w: weeklyToday(m, sel) })).filter((x) => x.w);
  return `
  <div class="page wide">
    <div class="cal-head">
      <button class="icon-btn" data-act="cal-move" data-delta="-1">‹</button>
      <h2>${y}년 ${mo + 1}월</h2>
      <button class="icon-btn" data-act="cal-move" data-delta="1">›</button>
      <button class="btn small ghost" data-act="cal-today">오늘</button>
    </div>
    <div class="cal-layout">
      <div class="cal">
        ${WEEK.map((w, i) => `<div class="cal-w wd${i}">${w}</div>`).join('')}
        ${cells.join('')}
      </div>
      <aside class="card day-panel">
        <h3>${fmtDate(sel)} ${S.calDay >= today ? `<small class="muted">${dday(S.calDay)}</small>` : ''}</h3>
        <div class="field-label">🚸 픽업</div>
        <div class="chips">
          ${adults().map((a) => `<button class="chip ${selPick === a.id ? 'on' : ''}" data-act="set-pickup" data-date="${S.calDay}" data-id="${a.id}">${esc(a.emoji)} ${esc(a.name)}</button>`).join('')}
          <button class="chip ghost ${!selPick ? 'on' : ''}" data-act="set-pickup" data-date="${S.calDay}" data-id="">안 정함</button>
        </div>
        ${weeklyOnSel.length ? `<div class="field-label">평소 일정</div>
          ${weeklyOnSel.map(({ m, w }) => `<div class="ev-line soft"><span class="avatar xs" style="--c:${esc(m.color)}">${esc(m.emoji)}</span>
            ${esc(m.name)} · ${esc(w.label || '외출')} ${w.out ? fmtHM(w.out) : ''}${w.back ? ' → ' + fmtHM(w.back) + ' 귀가' : ''}</div>`).join('')}` : ''}
        <div class="field-label">일정</div>
        ${selEvents.length ? selEvents.map((e) => {
          const who = member(e.memberId);
          return `<div class="ev-line"><span class="avatar xs" style="--c:${esc(who?.color || '#cfd8e8')}">${esc(who?.emoji || '👪')}</span>
            <span class="ev-text">${e.time ? `<b>${fmtHM(e.time)}${e.end ? '~' + fmtHM(e.end).replace(/^오[전후] /, '') : ''}</b> ` : ''}${esc(e.title)}
            ${e.dday ? '<span class="tag">D-day</span>' : ''}</span>
            <button class="icon-btn sm" data-act="del-event" data-eid="${e.id}" title="지우기">🗑</button></div>`;
        }).join('') : `<div class="muted">이 날은 일정이 없어요</div>`}
        <form class="ev-form" data-form="add-event">
          <input class="inp" name="title" maxlength="30" placeholder="일정 (예: 학예회, 피아노, 외할머니 생신)" required>
          <div class="form-row">
            <label>날짜 <input class="inp" type="date" name="date" value="${S.calDay}" required></label>
            <label>시작 <input class="inp" type="time" name="time"></label>
            <label>끝 <input class="inp" type="time" name="end"></label>
          </div>
          <div class="form-row">
            <label>누구 <select class="inp" name="memberId"><option value="">온 가족</option>
              ${members().map((m) => `<option value="${m.id}">${esc(m.emoji)} ${esc(m.name)}</option>`).join('')}</select></label>
            <label class="check"><input type="checkbox" name="dday"> D-day로 보여 주기</label>
          </div>
          <button class="btn full">＋ 일정 넣기</button>
        </form>
      </aside>
    </div>
  </div>`;
}

// ── 설정 ──

function renderSettings() {
  const d = S.data;
  const link = shareLink();
  const local = store.mode === 'local' || isDemoCode(S.code);
  return `
  <div class="page">
    <h2 class="page-title">설정</h2>

    <section class="card">
      <h3>🏡 우리 가족</h3>
      <label class="field">가족 이름 <input class="inp" data-change="fam-name" value="${esc(d.name)}" maxlength="12" placeholder="서찬이네"></label>
      <div class="field-label">화면 색</div>
      <div class="themes">${THEMES.map((t) => `<button class="theme-sw ${d.theme === t.key ? 'on' : ''}" data-act="set-theme" data-theme="${t.key}">
        <span style="background:${t.sw}"></span>${t.name}</button>`).join('')}</div>
      <label class="check"><input type="checkbox" data-change="night-dim" ${d.nightDim !== false ? 'checked' : ''}> 밤 9시 ~ 아침 7시에는 보드 화면을 어둡게</label>
    </section>

    <section class="card" id="share">
      <h3>🔗 가족에게 링크 보내기</h3>
      ${local ? `<div class="notice">지금은 <b>이 기기에만</b> 저장되고 있어요. 다른 기기와 함께 보려면 Firebase 연결이 필요해요 (family_board/README.md 참고).</div>` : ''}
      <div class="code-box"><span class="muted">가족 코드</span><b>${esc(S.code)}</b></div>
      <div class="chips">
        <button class="btn" data-act="share">📤 링크 보내기</button>
        <button class="btn ghost" data-act="copy-link">링크 복사</button>
      </div>
      <p class="muted small">받은 사람은 링크를 누르거나 '가족 코드로 들어가기'에 코드를 넣으면 같은 보드로 들어와요.
        코드를 아는 사람은 보드를 볼 수 있으니 가족끼리만 나눠 주세요.</p>
      <input class="inp" readonly value="${esc(link)}" data-act="select-all">
    </section>

    <section class="card">
      <h3>👨‍👩‍👧 가족 구성원</h3>
      <div class="mem-list">
        ${members().map((m) => memberEditHTML(m)).join('')}
      </div>
      <div class="field-label">가족 더하기</div>
      <div class="chips">${PRESETS.map((p, i) => `<button class="chip" data-act="add-member" data-i="${i}">${p.emoji} ${p.role}</button>`).join('')}</div>
    </section>

    <section class="card">
      <h3>📱 이 기기</h3>
      <div class="field-label">이 기기는 누가 써요?</div>
      <div class="chips">
        ${members().map((m) => `<button class="chip ${S.me === m.id ? 'on' : ''}" data-act="pick-me" data-id="${m.id}">${esc(m.emoji)} ${esc(m.name)}</button>`).join('')}
        <button class="chip ${S.me === 'board' ? 'on' : ''}" data-act="pick-me" data-id="board">📺 거실 보드</button>
      </div>
      <button class="btn full" data-act="enter-board">📺 거실 보드로 쓰기 (전체 화면 · 화면 켜 둠)</button>
      <p class="muted small">홈 화면에 추가해 두면 앱처럼 아이콘을 눌러 열 수 있어요.
        (아이폰·아이패드: 공유 버튼 → 홈 화면에 추가 / 갤럭시: 메뉴 ⋮ → 홈 화면에 추가)</p>
      <button class="btn ghost danger full" data-act="leave">이 기기에서 가족 보드 나가기</button>
    </section>
    <p class="muted small center">언제 와요? · ${local ? '이 기기에 저장 중' : '☁️ 가족과 실시간 동기화 중'}
      ${store.initError ? `<br>⚠️ Firebase에 연결하지 못했어요: ${esc(store.initError.code || store.initError.message)}` : ''}</p>
  </div>`;
}

function memberEditHTML(m) {
  const open = S.openMember === m.id;
  const w = m.weekly || {};
  const days = w.days || [];
  return `
  <div class="mem ${open ? 'open' : ''}">
    <button class="mem-head" data-act="toggle-member" data-id="${m.id}">
      <span class="avatar sm" style="--c:${esc(m.color)}">${esc(m.emoji)}</span>
      <b>${esc(m.name)}</b><span class="muted">${m.kind === 'kid' ? '아이' : '어른'}</span>
      <span class="chev">${open ? '▲' : '▼'}</span>
    </button>
    ${open ? `
    <div class="mem-body">
      <label class="field">이름 <input class="inp" data-change="m-name" data-id="${m.id}" value="${esc(m.name)}" maxlength="10"></label>
      <div class="field-label">얼굴</div>
      <div class="emoji-row">${EMOJIS.map((e) => `<button class="emoji ${m.emoji === e ? 'on' : ''}" data-act="m-emoji" data-id="${m.id}" data-e="${e}">${e}</button>`).join('')}</div>
      <div class="field-label">색</div>
      <div class="emoji-row">${COLORS.map((c) => `<button class="color-dot ${m.color === c ? 'on' : ''}" style="background:${c}" data-act="m-color" data-id="${m.id}" data-c="${c}"></button>`).join('')}</div>
      <div class="chips">
        <button class="chip ${m.kind !== 'kid' ? 'on' : ''}" data-act="m-kind" data-id="${m.id}" data-kind="adult">어른</button>
        <button class="chip ${m.kind === 'kid' ? 'on' : ''}" data-act="m-kind" data-id="${m.id}" data-kind="kid">아이</button>
      </div>

      <div class="field-label">평소 일정 (출퇴근·등하교)</div>
      <div class="chips">${[1, 2, 3, 4, 5, 6, 0].map((i) => `<button class="chip day ${days.includes(i) ? 'on' : ''}" data-act="m-day" data-id="${m.id}" data-day="${i}">${WEEK[i]}</button>`).join('')}</div>
      <div class="form-row">
        <label>어디 <input class="inp" data-change="m-w-label" data-id="${m.id}" value="${esc(w.label || '')}" placeholder="${m.kind === 'kid' ? '학교' : '회사'}" maxlength="10"></label>
        <label>나가는 시간 <input class="inp" type="time" data-change="m-w-out" data-id="${m.id}" value="${esc(w.out || '')}"></label>
        <label>오는 시간 <input class="inp" type="time" data-change="m-w-back" data-id="${m.id}" value="${esc(w.back || '')}"></label>
      </div>
      <p class="muted small">오는 시간을 넣어 두면, 따로 알려 주지 않아도 보드에 '보통 ○시에 와요'라고 떠요.</p>

      ${m.kind === 'kid' ? `
      <div class="field-label">오늘 루틴</div>
      ${routineOf(m).map((r) => `<div class="ev-line"><span class="ev-text">${esc(r.text)}</span>
        <button class="icon-btn sm" data-act="del-routine" data-id="${m.id}" data-rid="${r.id}">🗑</button></div>`).join('')}
      <form class="inline-form" data-form="add-routine" data-id="${m.id}">
        <input class="inp" name="text" maxlength="20" placeholder="예: 🧸 장난감 정리하기" required><button class="btn">더하기</button>
      </form>` : ''}

      <div class="chips mem-actions">
        <button class="chip" data-act="m-move" data-id="${m.id}" data-delta="-1">▲ 위로</button>
        <button class="chip" data-act="m-move" data-id="${m.id}" data-delta="1">▼ 아래로</button>
        <button class="chip danger" data-act="m-delete" data-id="${m.id}">빼기</button>
      </div>
    </div>` : ''}
  </div>`;
}

// ── 처음 화면 ──

function renderWelcome() {
  $('#tabbar').hidden = true;
  const st = S.setup;
  const view = $('#view');
  if (!st) {
    view.innerHTML = `
    <div class="welcome">
      <div class="welcome-card">
        <img src="icons/icon.svg" class="welcome-icon" alt="">
        <h1>언제 와요?</h1>
        <p>엄마 언제 와요? 아빠는 어디쯤이에요?<br>우리 가족이 지금 어디 있는지, 언제 오는지<br>거실 보드 하나로 한눈에 봐요.</p>
        <button class="btn big full" data-act="setup-start">🏡 우리 가족 보드 만들기</button>
        <button class="btn big ghost full" data-act="setup-join">🔑 가족 코드로 들어가기</button>
        <button class="link-btn" data-act="demo">예시 보드 먼저 구경하기</button>
        <p class="muted small">설치·가입 없이 무료 · 아이패드, 아이폰, 갤럭시 탭, 갤럭시 폰, PC 모두 돼요</p>
      </div>
    </div>`;
    return;
  }
  if (st.step === 'join') {
    view.innerHTML = `
    <div class="welcome"><div class="welcome-card">
      <h2>가족 코드로 들어가기</h2>
      <p class="muted">가족에게 받은 8자리 코드를 넣어 주세요.</p>
      <form data-form="join">
        <input class="inp code-inp" name="code" maxlength="12" placeholder="ABCD2345" autocomplete="off" autocapitalize="characters" required>
        <button class="btn big full">들어가기</button>
      </form>
      <button class="link-btn" data-act="setup-back">← 처음으로</button>
    </div></div>`;
    return;
  }
  // 만들기
  view.innerHTML = `
  <div class="welcome"><div class="welcome-card wide">
    <h2>우리 가족 보드 만들기</h2>
    <form data-form="create">
      <label class="field">가족 이름
        <div class="inline-form"><input class="inp" name="name" maxlength="10" placeholder="서찬" value="${esc(st.name || '')}" required><span class="suffix">이네 가족 보드</span></div>
      </label>
      <div class="field-label">우리 집 가족을 골라 주세요 (이름은 나중에 바꿀 수 있어요)</div>
      <div class="chips pick-chips">
        ${PRESETS.map((p, i) => `<button type="button" class="chip big ${st.picked.includes(i) ? 'on' : ''}" data-act="setup-toggle" data-i="${i}">${p.emoji} ${p.role}</button>`).join('')}
      </div>
      <div class="field-label">이 기기는 누가 써요?</div>
      <div class="chips">
        ${st.picked.map((i) => `<button type="button" class="chip ${st.me === i ? 'on' : ''}" data-act="setup-me" data-i="${i}">${PRESETS[i].emoji} ${PRESETS[i].role}</button>`).join('')}
        <button type="button" class="chip ${st.me === 'board' ? 'on' : ''}" data-act="setup-me" data-i="board">📺 거실 보드</button>
      </div>
      <button class="btn big full" ${st.picked.length ? '' : 'disabled'}>가족 보드 만들기</button>
    </form>
    <button class="link-btn" data-act="setup-back">← 처음으로</button>
  </div></div>`;
}

// ── 모달 ──

function openModal(type, opts = {}) {
  S.modal = { type, ...opts };
  renderModal(true);
}
function closeModal() {
  S.modal = null;
  $('#modal-root').innerHTML = '';
}

function renderModal(force = false) {
  const root = $('#modal-root');
  if (!S.modal || !S.data) { root.innerHTML = ''; return; }
  if (!force && isEditing(root)) return;
  let body = '';
  const { type } = S.modal;
  if (type === 'status') {
    const m = member(S.modal.id);
    if (!m) return closeModal();
    body = statusEditorHTML(m);
  } else if (type === 'msg') {
    const from = member(S.modal.from);
    if (!from) {
      const list = [...kids(), ...adults()];
      body = `<h3>누가 보내요?</h3><div class="who-grid">
        ${list.map((m) => `<button class="who-card" data-act="msg-from" data-id="${m.id}" style="--c:${esc(m.color)}">
          <span class="avatar">${esc(m.emoji)}</span><b>${esc(m.name)}</b></button>`).join('')}</div>`;
    } else {
      body = `<h3><span class="avatar xs" style="--c:${esc(from.color)}">${esc(from.emoji)}</span> ${esc(josa(from.name, '이', '가'))} 보내요</h3>
        <div class="msg-grid">${KID_MSGS.map((x, i) => `<button class="msg-btn" data-act="send-msg" data-i="${i}"><span>${x.icon}</span>${x.text}</button>`).join('')}</div>
        <form class="inline-form" data-form="send-custom"><input class="inp" name="text" maxlength="40" placeholder="직접 쓰기"><button class="btn">보내기</button></form>
        <button class="link-btn" data-act="msg-from" data-id="">← 다른 사람</button>`;
    }
  } else if (type === 'routine') {
    const list = kids();
    const k = member(S.modal.kid) || list[0];
    if (!k) return closeModal();
    const done = k.routineDone?.[dayField()] || {};
    const items = routineOf(k);
    body = `<div class="member-tabs">${list.map((x) => `<button class="mtab ${x.id === k.id ? 'on' : ''}" data-act="routine-kid" data-id="${x.id}" style="--c:${esc(x.color)}">
        <span class="avatar xs">${esc(x.emoji)}</span>${esc(x.name)}</button>`).join('')}</div>
      <h3>${esc(k.name)}의 오늘 루틴 <small class="muted">${items.filter((r) => done[r.id]).length}/${items.length}</small></h3>
      <div class="routine-list">${items.map((r) => `<button class="routine ${done[r.id] ? 'done' : ''}" data-act="toggle-routine" data-id="${k.id}" data-rid="${r.id}">
        <span class="check-box">${done[r.id] ? '✔' : ''}</span>${esc(r.text)}</button>`).join('') || '<div class="muted">설정에서 루틴을 넣어 주세요.</div>'}</div>`;
  } else if (type === 'shared') {
    body = `<h3>🎉 가족 보드를 만들었어요!</h3>
      <p>'가족에게 링크 보내기'를 눌러 남편이나 다른 가족에게 보내 주세요.<br>받은 사람은 링크를 누르거나 가족 코드를 넣으면 같은 보드로 들어와요.</p>
      <div class="code-box"><span class="muted">가족 코드</span><b>${esc(S.code)}</b></div>
      ${store.mode === 'local' ? `<div class="notice">지금은 이 기기에만 저장돼요. 여러 기기에서 함께 쓰려면 Firebase 설정이 필요해요.</div>` : ''}
      <button class="btn full" data-act="share">📤 가족에게 링크 보내기</button>`;
  }
  root.innerHTML = `<div class="modal-bg" data-act="close-modal"><div class="modal" data-stop>
    <button class="modal-x" data-act="close-modal">✕</button>${body}</div></div>`;
}

// ───────────────────────── 동작 ─────────────────────────

const actions = {
  go: (el) => { location.hash = el.dataset.view; },
  'close-modal': () => closeModal(),

  // 처음 화면
  'setup-start': () => { S.setup = { step: 'create', picked: [0, 1, 7], me: 0, name: '' }; renderWelcome(); },
  'setup-join': () => { S.setup = { step: 'join' }; renderWelcome(); },
  'setup-back': () => { S.setup = null; renderWelcome(); },
  'setup-toggle': (el) => {
    keepSetupName();
    const i = +el.dataset.i;
    const p = S.setup.picked;
    S.setup.picked = p.includes(i) ? p.filter((x) => x !== i) : [...p, i].sort((a, b) => a - b);
    if (!S.setup.picked.includes(S.setup.me)) S.setup.me = S.setup.picked[0] ?? 'board';
    renderWelcome();
  },
  'setup-me': (el) => {
    keepSetupName();
    S.setup.me = el.dataset.i === 'board' ? 'board' : +el.dataset.i;
    renderWelcome();
  },
  demo: () => startDemo(),
  'leave-demo': () => { leaveFamily(true); actions['setup-start'](); },

  // 기기 주인
  'pick-me': (el) => {
    const id = el.dataset.id;
    S.me = id;
    storage.set(LS.me, id);
    if (id === 'board') { enterBoard(); return; }
    S.meTarget = id;
    if (S.view === 'board' || S.view === 'whoami') location.hash = 'me';
    render(true);
  },

  // 상태
  'open-status': (el) => openModal('status', { id: el.dataset.id }),
  'me-target': (el) => { S.meTarget = el.dataset.id; render(true); },
  'set-status': (el) => {
    const m = member(el.dataset.id);
    const list = m.kind === 'kid' ? KID_STATUS : ADULT_STATUS;
    const s = list.find((x) => x.key === el.dataset.key);
    const p = { [`members.${m.id}.status`]: { ...s, at: Date.now() } };
    if (s.key === 'home') p[`members.${m.id}.eta`] = null;
    update(p);
    if ((s.key === 'coming' || s.key === 'pickup') && !(m.eta?.at > Date.now())) toast('언제 오는지도 눌러 주세요 👇');
  },
  'custom-status': (el) => {
    const id = el.dataset.id;
    const inp = $(`#custom-${id}`);
    const text = inp?.value.trim();
    if (!text) { inp?.focus(); return; }
    inp.value = '';
    inp.blur();
    update({ [`members.${id}.status`]: { key: 'custom', icon: '📍', text, at: Date.now() } });
  },
  'eta-add': (el) => {
    const now = Date.now();
    setEta(el.dataset.id, now + +el.dataset.min * 60_000);
  },
  'eta-clear': (el) => update({ [`members.${el.dataset.id}.eta`]: null }),

  'set-pickup': (el) => update({ [`pickup.${el.dataset.date}`]: el.dataset.id || DEL }),

  // 메시지
  'open-msg': () => {
    const kidMe = member(S.me)?.kind === 'kid' ? S.me : null;
    openModal('msg', { from: kidMe || (kids().length === 1 ? kids()[0].id : null) });
  },
  'msg-from': (el) => { S.modal.from = el.dataset.id || null; renderModal(true); },
  'send-msg': (el) => sendMessage(KID_MSGS[+el.dataset.i]),
  'ask-notify': async () => {
    await Notification.requestPermission();
    render(true);
  },

  // 루틴
  'open-routine': () => openModal('routine', { kid: member(S.me)?.kind === 'kid' ? S.me : kids()[0]?.id }),
  'routine-kid': (el) => { S.modal.kid = el.dataset.id; renderModal(true); },
  'toggle-routine': (el) => {
    const k = member(el.dataset.id);
    const df = dayField();
    const done = { ...(k.routineDone?.[df] || {}) };
    const on = !done[el.dataset.rid];
    if (on) done[el.dataset.rid] = true;
    else delete done[el.dataset.rid];
    update({ [`members.${k.id}.routineDone.${df}.${el.dataset.rid}`]: on ? true : DEL });
    const total = routineOf(k).length;
    if (on && Object.keys(done).length === total && total > 0) {
      celebrate(`${josa(k.name, '이', '가')} 오늘 루틴을 다 했어요! 🎉`);
    }
  },

  // 달력
  'cal-move': (el) => {
    const base = S.calMonth ? parseDay(S.calMonth) : new Date();
    S.calMonth = dayKey(new Date(base.getFullYear(), base.getMonth() + +el.dataset.delta, 1));
    render(true);
  },
  'cal-today': () => { S.calMonth = null; S.calDay = dayKey(); render(true); },
  'cal-day': (el) => {
    S.calDay = el.dataset.date;
    const d = parseDay(S.calDay);
    const base = S.calMonth ? parseDay(S.calMonth) : new Date();
    if (d.getMonth() !== base.getMonth() || d.getFullYear() !== base.getFullYear()) S.calMonth = dayKey(new Date(d.getFullYear(), d.getMonth(), 1));
    render(true);
  },
  'del-event': (el) => {
    if (confirm('이 일정을 지울까요?')) update({ [`events.${el.dataset.eid}`]: DEL });
  },

  // 설정
  'set-theme': (el) => { applyTheme(el.dataset.theme); update({ theme: el.dataset.theme }); },
  'toggle-member': (el) => { S.openMember = S.openMember === el.dataset.id ? null : el.dataset.id; render(true); },
  'add-member': (el) => {
    const p = PRESETS[+el.dataset.i];
    const order = Math.max(-1, ...members().map((m) => m.order ?? 0)) + 1;
    const m = newMember(p, order);
    S.openMember = m.id;
    update({ [`members.${m.id}`]: m });
  },
  'm-emoji': (el) => update({ [`members.${el.dataset.id}.emoji`]: el.dataset.e }),
  'm-color': (el) => update({ [`members.${el.dataset.id}.color`]: el.dataset.c }),
  'm-kind': (el) => update({ [`members.${el.dataset.id}.kind`]: el.dataset.kind }),
  'm-day': (el) => {
    const m = member(el.dataset.id);
    const day = +el.dataset.day;
    const days = m.weekly?.days || [];
    const next = days.includes(day) ? days.filter((x) => x !== day) : [...days, day];
    update({ [`members.${m.id}.weekly.days`]: next });
  },
  'm-move': (el) => {
    const list = members();
    const i = list.findIndex((m) => m.id === el.dataset.id);
    const j = i + +el.dataset.delta;
    if (j < 0 || j >= list.length) return;
    [list[i], list[j]] = [list[j], list[i]];
    const p = {};
    list.forEach((m, k) => { p[`members.${m.id}.order`] = k; });
    update(p);
  },
  'm-delete': (el) => {
    const m = member(el.dataset.id);
    if (!confirm(`${josa(m.name, '을', '를')} 가족 보드에서 뺄까요?`)) return;
    update({ [`members.${m.id}`]: DEL });
  },
  'del-routine': (el) => update({ [`members.${el.dataset.id}.routine.${el.dataset.rid}`]: DEL }),
  share: () => shareFamily(),
  'copy-link': () => copyText(shareLink()),
  'select-all': (el) => el.select(),
  'enter-board': () => enterBoard(),
  'exit-board': () => exitBoard(),
  leave: () => {
    if (confirm('이 기기에서 가족 보드를 나갈까요?\n가족 코드로 언제든 다시 들어올 수 있어요.')) leaveFamily();
  },
};

const changes = {
  'eta-time': (el) => {
    if (!el.value) return;
    let at = hmToDate(el.value);
    if (at.getTime() < Date.now() - 30 * 60_000) at = addDays(at, 1); // 이미 지난 시간이면 내일로
    el.blur();
    setEta(el.dataset.id, at.getTime());
  },
  'fam-name': (el) => { const v = el.value.trim(); if (v) update({ name: v }); },
  'night-dim': (el) => update({ nightDim: el.checked }),
  'm-name': (el) => { const v = el.value.trim(); if (v) update({ [`members.${el.dataset.id}.name`]: v }); },
  'm-w-label': (el) => update({ [`members.${el.dataset.id}.weekly.label`]: el.value.trim() }),
  'm-w-out': (el) => update({ [`members.${el.dataset.id}.weekly.out`]: el.value }),
  'm-w-back': (el) => update({ [`members.${el.dataset.id}.weekly.back`]: el.value }),
};

const forms = {
  async create(form) {
    const name = form.name.value.trim();
    if (!name) return;
    const famName = /이네$|네$/.test(name) ? name : name + '이네';
    const presets = S.setup.picked.map((i) => PRESETS[i]);
    const data = newFamily(famName, presets);
    let code = familyCode();
    try {
      while (await store.exists(code)) code = familyCode();
      await store.create(code, data);
    } catch (e) {
      console.error(e);
      toast('보드를 만들지 못했어요. 인터넷 연결을 확인해 주세요.');
      return;
    }
    const meIdx = S.setup.me;
    const meId = meIdx === 'board' ? 'board' : Object.values(data.members).find((m) => m.order === S.setup.picked.indexOf(meIdx))?.id;
    S.setup = null;
    joinFamily(code, meId || null);
    S.modal = { type: 'shared' };
  },
  async join(form) {
    const code = normalizeCode(form.code.value);
    if (code.length < 6) { toast('코드를 확인해 주세요.'); return; }
    if (!(await safeExists(code))) {
      toast(store.mode === 'local' ? '이 기기에서 그 코드를 찾지 못했어요. (Firebase 연결 전에는 같은 기기에서만 돼요)' : '그 코드의 가족 보드가 없어요.');
      return;
    }
    S.setup = null;
    joinFamily(code, null);
  },
  'add-event'(form) {
    const title = form.title.value.trim();
    if (!title) return;
    const e = {
      date: form.date.value,
      title,
      time: form.time.value || '',
      end: form.end.value || '',
      memberId: form.memberId.value || '',
      dday: form.dday.checked,
      at: Date.now(),
    };
    S.calDay = e.date;
    update({ [`events.${uid()}`]: e });
    form.title.blur();
    form.reset();
    toast('일정을 넣었어요');
  },
  'add-routine'(form) {
    const id = form.dataset.id;
    const text = form.text.value.trim();
    if (!text) return;
    const order = routineOf(member(id)).length;
    form.text.blur();
    update({ [`members.${id}.routine.${uid()}`]: { text, order } });
  },
  'send-custom'(form) {
    const text = form.text.value.trim();
    if (!text) return;
    form.text.blur();
    sendMessage({ icon: '💬', text });
  },
};

function bindEvents() {
  document.addEventListener('click', (ev) => {
    const el = ev.target.closest('[data-act]');
    if (!el) return;
    // 모달 안쪽을 누른 것은 배경 닫기로 처리하지 않음
    if (el.dataset.act === 'close-modal' && el.classList.contains('modal-bg') && ev.target.closest('[data-stop]')) return;
    const fn = actions[el.dataset.act];
    if (fn) { ev.preventDefault(); fn(el, ev); }
  });
  document.addEventListener('change', (ev) => {
    const el = ev.target.closest('[data-change]');
    if (el) changes[el.dataset.change]?.(el, ev);
  });
  document.addEventListener('submit', (ev) => {
    const form = ev.target.closest('[data-form]');
    if (!form) return;
    ev.preventDefault();
    forms[form.dataset.form]?.(form);
  });
  document.addEventListener('focusout', () => {
    setTimeout(() => { if ($('#view').dataset.stale === '1' && !isEditing($('#view'))) render(); }, 0);
  });
  document.addEventListener('keydown', (ev) => {
    if (ev.key === 'Escape' && S.modal) closeModal();
  });
  window.addEventListener('hashchange', () => {
    S.view = location.hash.slice(1) || 'board';
    window.scrollTo(0, 0);
    if (S.data) render(true);
  });
  document.addEventListener('visibilitychange', () => {
    if (!document.hidden && S.boardMode && S.view === 'board') requestWakeLock();
  });
}

function keepSetupName() {
  const inp = $('[data-form="create"] [name="name"]');
  if (inp) S.setup.name = inp.value;
}

function setEta(id, at) {
  const m = member(id);
  const p = { [`members.${id}.eta`]: { at, setAt: Date.now() } };
  // 오는 시간을 알려 주면 상태도 '집에 가는 중'으로 (이미 이동 중이 아니라면)
  if (m && (m.status?.key === 'home' || !m.status)) {
    p[`members.${id}.status`] = { key: 'coming', icon: m.kind === 'kid' ? '🚶' : '🚗', text: '집에 가는 중', at: Date.now() };
  }
  update(p);
  toast(`${fmtTime(at)}에 온다고 보드에 보여요`);
}

function sendMessage(x) {
  const from = S.modal?.from || S.me;
  if (!member(from)) return;
  const id = Date.now().toString(36) + uid().slice(0, 4);
  const p = { [`messages.${id}`]: { from, icon: x.icon, text: x.text, at: Date.now() } };
  // 오래된 메시지는 40개까지만 남김
  const old = Object.entries(S.data.messages || {}).sort((a, b) => b[1].at - a[1].at).slice(39);
  old.forEach(([oid]) => { p[`messages.${oid}`] = DEL; });
  if (x.text === '집에 왔어요') {
    p[`members.${from}.status`] = { ...HOME, at: Date.now() };
    p[`members.${from}.eta`] = null;
  }
  S.seenMsgs?.add(id);
  update(p);
  closeModal();
  celebrate(`${parentsLabel()}에게 보냈어요! ${x.icon}`, false);
}

// ── 가족 들어가기·나가기 ──

function joinFamily(code, meId) {
  S.code = code;
  storage.set(LS.code, code);
  S.me = meId;
  if (meId) storage.set(LS.me, meId);
  else storage.remove(LS.me);
  S.view = 'board';
  history.replaceState(null, '', location.pathname + '#board');
  connect(code);
  if (meId === 'board') enterBoard();
}

function leaveFamily(silent = false) {
  const wasDemo = isDemoCode(S.code);
  const code = S.code;
  S.unsub?.();
  S.unsub = null;
  if (wasDemo && code) store.remove(code);
  ['code', 'me', 'board'].forEach((k) => storage.remove(LS[k]));
  Object.assign(S, { code: null, me: null, data: null, modal: null, boardMode: false, setup: null });
  closeModal();
  document.body.classList.remove('kiosk');
  exitFullscreen();
  history.replaceState(null, '', location.pathname);
  applyTheme('sky');
  renderWelcome();
  if (!silent) toast('이 기기에서 나갔어요');
}

function shareLink() {
  return `${location.origin}${location.pathname}?family=${S.code}`;
}

async function shareFamily() {
  const url = shareLink();
  const text = `우리 가족 보드 '언제 와요?'에 들어와요!\n가족 코드: ${S.code}`;
  if (navigator.share) {
    try { await navigator.share({ title: `${S.data.name} 가족 보드`, text, url }); return; } catch (e) { if (e.name === 'AbortError') return; }
  }
  copyText(`${text}\n${url}`);
}

async function copyText(t) {
  try {
    await navigator.clipboard.writeText(t);
    toast('복사했어요. 카카오톡이나 문자에 붙여 넣어 보내 주세요.');
  } catch {
    prompt('아래 내용을 복사해 주세요', t);
  }
}

// ── 거실 보드 모드 ──

async function enterBoard() {
  S.boardMode = true;
  storage.set(LS.board, '1');
  location.hash = 'board';
  S.view = 'board';
  render(true);
  try { await document.documentElement.requestFullscreen?.(); } catch { /* 지원하지 않는 기기 */ }
  requestWakeLock();
  toast('거실 보드로 켜 뒀어요. 오른쪽 위 ✕ 로 끌 수 있어요.');
}

function exitBoard() {
  S.boardMode = false;
  storage.remove(LS.board);
  S.wakeLock?.release?.();
  S.wakeLock = null;
  exitFullscreen();
  if (S.me === 'board') {
    S.me = null;
    storage.remove(LS.me);
  }
  render(true);
}

function exitFullscreen() {
  if (document.fullscreenElement) document.exitFullscreen?.().catch(() => {});
}

async function requestWakeLock() {
  try { S.wakeLock = await navigator.wakeLock?.request('screen'); } catch { /* 지원하지 않는 기기 */ }
}

// ── 예시 보드 ──

async function startDemo() {
  const code = 'DEMO' + familyCode().slice(0, 4);
  const now = new Date();
  const data = newFamily('서찬이네', [PRESETS[0], PRESETS[1], PRESETS[7], PRESETS[8], PRESETS[2]]);
  const [mom, dad, kid1, kid2, grandma] = Object.values(data.members).sort((a, b) => a.order - b.order);
  kid1.name = '첫째';
  kid2.name = '둘째';
  const mins = (n) => Date.now() + n * 60_000;
  const hm = (d) => `${pad(d.getHours())}:${pad(d.getMinutes())}`;
  mom.status = { ...HOME, at: mins(-62) };
  dad.status = { key: 'work', icon: '🏢', text: '회사에서 일하는 중', at: mins(-75) };
  dad.eta = { at: mins(-43), setAt: mins(-140) };
  dad.weekly = { days: [1, 2, 3, 4, 5], label: '회사 가요', out: '08:30', back: '18:30' };
  kid1.status = { key: 'school', icon: '🏫', text: '학교에 있어요', at: mins(-70) };
  kid1.eta = { at: mins(137), setAt: mins(-60) };
  kid2.status = { key: 'kinder', icon: '🎒', text: '유치원에 있어요', at: mins(-68) };
  kid2.eta = { at: mins(192), setAt: mins(-60) };
  grandma.status = { key: 'custom', icon: '🌷', text: '복지관에 계세요', at: mins(-30) };
  const r1 = routineOf(kid1);
  kid1.routineDone = { [dayField()]: { [r1[0].id]: true } };
  const today = dayKey(now);
  const ev = (o) => { data.events[uid()] = { time: '', end: '', memberId: '', dday: false, at: Date.now(), ...o }; };
  ev({ date: today, title: '내과 진료', time: '11:00', memberId: mom.id });
  ev({ date: today, title: '피아노', time: hm(new Date(mins(70))), end: hm(new Date(mins(120))), memberId: kid1.id });
  ev({ date: today, title: '영어 학원', time: hm(new Date(mins(130))), memberId: kid1.id });
  ev({ date: today, title: '태권도', time: hm(new Date(mins(130))), end: hm(new Date(mins(180))), memberId: kid2.id });
  ev({ date: today, title: '노래 교실', time: hm(new Date(mins(-120))), memberId: grandma.id });
  ev({ date: today, title: '저녁은 외식해요 🍖', time: '18:40' });
  ev({ date: dayKey(addDays(now, 9)), title: '학예회', dday: true, memberId: kid1.id });
  ev({ date: dayKey(addDays(now, 12)), title: '외할머니 생신', dday: true });
  ev({ date: dayKey(addDays(now, 30)), title: '가족 여행 ✈️', dday: true });
  data.pickup[today] = dad.id;
  data.messages[uid()] = { from: kid1.id, icon: '🍚', text: '배고파요', at: mins(-5) };
  await store.create(code, data);
  joinFamily(code, mom.id);
}

// ── 알림 ──

function watchChanges(first) {
  const msgs = Object.entries(S.data.messages || {});
  if (first || !S.seenMsgs) {
    S.seenMsgs = new Set(msgs.map(([id]) => id));
  } else {
    for (const [id, msg] of msgs.sort((a, b) => a[1].at - b[1].at)) {
      if (S.seenMsgs.has(id)) continue;
      S.seenMsgs.add(id);
      if (msg.from === S.me) continue;
      const from = member(msg.from);
      notify(`${from?.emoji || '💬'} ${from?.name || '가족'}`, `${msg.icon || ''} ${msg.text}`);
    }
  }
  // 다른 가족의 상태 변화는 화면 안에서만 짧게 알려 줌
  for (const m of members()) {
    const at = m.status?.at;
    const prev = S.lastStatus[m.id];
    S.lastStatus[m.id] = at;
    if (!first && prev && at && at !== prev && m.id !== S.me) {
      toast(`${m.emoji} ${josa(m.name, '은', '는')} 지금 ${m.status.text}`);
    }
  }
}

function notify(title, body) {
  toast(`${title}: ${body}`, 6000);
  if (!('Notification' in window) || Notification.permission !== 'granted' || !document.hidden) return;
  navigator.serviceWorker?.ready
    .then((reg) => reg.showNotification(title, { body, icon: 'icons/icon-192.png', badge: 'icons/icon-192.png', tag: 'family-msg' }))
    .catch(() => { try { new Notification(title, { body }); } catch { /* 무시 */ } });
}

// ── 시간마다 ──

function tick() {
  updateClock();
  const now = new Date();
  if (now.getMinutes() !== S.lastMinute) {
    const firstTick = S.lastMinute === -1;
    S.lastMinute = now.getMinutes();
    if (!firstTick && S.data && (S.view === 'board' || S.view === 'me')) render();
    updateNight();
  }
}

function updateNight() {
  const h = new Date().getHours();
  const on = !!S.data && S.view === 'board' && S.data.nightDim !== false && (h >= 21 || h < 7);
  document.body.classList.toggle('night-dim', on);
}

// ── 테마·토스트·축하 ──

function applyTheme(key) {
  document.documentElement.dataset.theme = key;
  const bg = getComputedStyle(document.documentElement).getPropertyValue('--bg').trim();
  $('meta[name="theme-color"]')?.setAttribute('content', bg || '#dcecff');
}

function toast(text, ms = 3000) {
  const el = document.createElement('div');
  el.className = 'toast';
  el.textContent = text;
  $('#toast-root').appendChild(el);
  setTimeout(() => el.classList.add('out'), ms);
  setTimeout(() => el.remove(), ms + 400);
}

function celebrate(text, confetti = true) {
  toast(text, 3500);
  if (!confetti || matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  const box = document.createElement('div');
  box.className = 'confetti';
  const bits = ['🎉', '⭐', '🌟', '💛', '🎈', '✨'];
  box.innerHTML = Array.from({ length: 36 }, () => {
    const left = Math.random() * 100;
    const delay = Math.random() * 0.6;
    const dur = 1.8 + Math.random() * 1.4;
    return `<span style="left:${left}%;animation-delay:${delay}s;animation-duration:${dur}s">${bits[Math.floor(Math.random() * bits.length)]}</span>`;
  }).join('');
  document.body.appendChild(box);
  setTimeout(() => box.remove(), 4000);
}

function registerSW() {
  if ('serviceWorker' in navigator && location.protocol !== 'file:') {
    navigator.serviceWorker.register('sw.js').catch(() => {});
  }
}
