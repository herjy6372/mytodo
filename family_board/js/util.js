// 날짜·시간·문자열 도우미

export const $ = (sel, root = document) => root.querySelector(sel);
export const $$ = (sel, root = document) => [...root.querySelectorAll(sel)];

const ESC = { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' };
export const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ESC[c]);

function randomFrom(alphabet, n) {
  const buf = new Uint32Array(n);
  crypto.getRandomValues(buf);
  return [...buf].map((v) => alphabet[v % alphabet.length]).join('');
}

/** 문서 안에서 쓰는 짧은 id */
export const uid = () => randomFrom('abcdefghjkmnpqrstuvwxyz23456789', 10);

/** 가족 코드: 헷갈리는 글자(0/O, 1/I/L)를 뺀 대문자·숫자 8자리 */
export const familyCode = () => randomFrom('ABCDEFGHJKMNPQRSTUVWXYZ23456789', 8);
export const normalizeCode = (s) => String(s || '').toUpperCase().replace(/[^A-Z0-9]/g, '');

export const pad = (n) => String(n).padStart(2, '0');
export const WEEK = ['일', '월', '화', '수', '목', '금', '토'];

/** 'YYYY-MM-DD' */
export const dayKey = (d = new Date()) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
/** Firestore 필드 이름으로 쓰기 좋은 날짜 키: d20261205 */
export const dayField = (key = dayKey()) => 'd' + key.replace(/-/g, '');
export const parseDay = (key) => {
  const [y, m, d] = key.split('-').map(Number);
  return new Date(y, m - 1, d);
};
export const addDays = (d, n) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + n);

/** '오후 4시 5분' */
export function fmtTime(date) {
  const d = date instanceof Date ? date : new Date(date);
  const h = d.getHours();
  const m = d.getMinutes();
  const ampm = h < 12 ? '오전' : '오후';
  const h12 = h % 12 || 12;
  return m ? `${ampm} ${h12}시 ${m}분` : `${ampm} ${h12}시`;
}

/** '오후 1:47' */
export function fmtClock(date = new Date()) {
  const h = date.getHours();
  return `${h < 12 ? '오전' : '오후'} ${h % 12 || 12}:${pad(date.getMinutes())}`;
}

/** 'HH:MM' → '오후 3:00' */
export function fmtHM(hm) {
  if (!hm) return '';
  const [h, m] = hm.split(':').map(Number);
  return `${h < 12 ? '오전' : '오후'} ${h % 12 || 12}:${pad(m)}`;
}

/** 'HH:MM' → 오늘 그 시각의 Date */
export function hmToDate(hm, base = new Date()) {
  const [h, m] = hm.split(':').map(Number);
  return new Date(base.getFullYear(), base.getMonth(), base.getDate(), h, m);
}

/** '11월 16일 월요일' */
export const fmtDate = (d = new Date()) => `${d.getMonth() + 1}월 ${d.getDate()}일 ${WEEK[d.getDay()]}요일`;

/** 2시간 17분 */
export function fmtDuration(ms) {
  const mins = Math.max(0, Math.round(ms / 60000));
  if (mins < 60) return `${mins}분`;
  const h = Math.floor(mins / 60);
  const m = mins % 60;
  return m ? `${h}시간 ${m}분` : `${h}시간`;
}

/** 방금 · 5분 전 · 2시간 전 · 3일 전 */
export function ago(ts) {
  if (!ts) return '';
  const diff = Date.now() - ts;
  if (diff < 60_000) return '방금';
  if (diff < 3_600_000) return `${Math.floor(diff / 60_000)}분 전`;
  if (diff < 86_400_000) return `${Math.floor(diff / 3_600_000)}시간 전`;
  return `${Math.floor(diff / 86_400_000)}일 전`;
}

/** 받침에 따라 조사 고르기: josa('엄마','은','는') → '엄마는' */
export function josa(word, withFinal, withoutFinal) {
  const w = String(word || '');
  const code = w.charCodeAt(w.length - 1);
  if (code < 0xac00 || code > 0xd7a3) return w + withoutFinal;
  return w + ((code - 0xac00) % 28 ? withFinal : withoutFinal);
}

/** 오늘로부터 며칠 남았는지: D-9, D-DAY, D+2 */
export function dday(key) {
  const today = parseDay(dayKey());
  const diff = Math.round((parseDay(key) - today) / 86_400_000);
  if (diff === 0) return 'D-DAY';
  return diff > 0 ? `D-${diff}` : `D+${-diff}`;
}
