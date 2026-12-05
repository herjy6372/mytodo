// 데이터 저장소
//  - firebase-config.js 가 채워져 있으면 Firestore(familyBoards/{가족코드}) 문서 하나를
//    가족 모두가 함께 읽고 쓰며, 바뀐 내용이 모든 기기에 바로 반영됩니다.
//  - 비어 있으면 이 브라우저의 localStorage 에만 저장합니다(같은 기기의 다른 탭끼리는 동기화).
//  - 코드가 DEMO 로 시작하는 예시 보드는 항상 이 기기에만 저장합니다.
//
// 변경은 { 'members.abc.status': {...}, 'events.xyz': DEL } 처럼 "경로 → 값" 묶음으로 보내므로
// 두 사람이 동시에 다른 항목을 바꿔도 서로 덮어쓰지 않습니다.

import { firebaseConfig } from '../firebase-config.js';

export const DEL = Symbol('delete');

const SDK = 'https://www.gstatic.com/firebasejs/10.12.2';
const COLLECTION = 'familyBoards';
const lsKey = (code) => `fb.family.${code}`;

// 샌드박스(iframe) 등에서 localStorage 를 못 쓰면 메모리에 보관
const memory = new Map();
export const storage = {
  get(k) {
    try { return localStorage.getItem(k); } catch { return memory.get(k) ?? null; }
  },
  set(k, v) {
    try { localStorage.setItem(k, v); } catch { memory.set(k, v); }
  },
  remove(k) {
    try { localStorage.removeItem(k); } catch { memory.delete(k); }
  },
};

function applyPatches(obj, patches) {
  for (const [path, value] of Object.entries(patches)) {
    const parts = path.split('.');
    let o = obj;
    for (let i = 0; i < parts.length - 1; i++) {
      const p = parts[i];
      if (o[p] == null || typeof o[p] !== 'object') o[p] = {};
      o = o[p];
    }
    const last = parts[parts.length - 1];
    if (value === DEL) delete o[last];
    else o[last] = value;
  }
  return obj;
}

const local = {
  mode: 'local',
  listeners: new Map(),
  read(code) {
    const raw = storage.get(lsKey(code));
    return raw ? JSON.parse(raw) : null;
  },
  async exists(code) {
    return this.read(code) != null;
  },
  async create(code, data) {
    storage.set(lsKey(code), JSON.stringify(data));
    this.emit(code);
  },
  subscribe(code, cb) {
    const fire = () => cb(this.read(code));
    const onStorage = (e) => { if (e.key === lsKey(code)) fire(); };
    window.addEventListener('storage', onStorage);
    const set = this.listeners.get(code) || new Set();
    set.add(fire);
    this.listeners.set(code, set);
    queueMicrotask(fire);
    return () => {
      window.removeEventListener('storage', onStorage);
      set.delete(fire);
    };
  },
  async update(code, patches) {
    const data = this.read(code);
    if (!data) throw new Error('가족 보드를 찾을 수 없어요');
    storage.set(lsKey(code), JSON.stringify(applyPatches(data, patches)));
    this.emit(code);
  },
  async remove(code) {
    storage.remove(lsKey(code));
    this.emit(code);
  },
  emit(code) {
    this.listeners.get(code)?.forEach((f) => f());
  },
};

function cloud(fs, db) {
  const ref = (code) => fs.doc(db, COLLECTION, code);
  return {
    mode: 'cloud',
    async exists(code) {
      return (await fs.getDoc(ref(code))).exists();
    },
    async create(code, data) {
      await fs.setDoc(ref(code), data);
    },
    subscribe(code, cb) {
      return fs.onSnapshot(
        ref(code),
        (snap) => cb(snap.exists() ? snap.data() : null),
        (err) => cb(undefined, err),
      );
    },
    async update(code, patches) {
      const p = {};
      for (const [k, v] of Object.entries(patches)) p[k] = v === DEL ? fs.deleteField() : v;
      await fs.updateDoc(ref(code), p);
    },
    async remove() {
      // 가족 보드 삭제는 막아 두었습니다(규칙에서도 delete 금지). 이 기기에서 나가기만 합니다.
    },
  };
}

export const isDemoCode = (code) => String(code).startsWith('DEMO');

export const store = {
  impl: local,
  initError: null,
  get mode() {
    return this.impl.mode;
  },
  pick(code) {
    return isDemoCode(code) ? local : this.impl;
  },
  async init() {
    if (!firebaseConfig?.apiKey || !firebaseConfig?.projectId || !firebaseConfig?.appId) return;
    try {
      const [appMod, fs, authMod] = await Promise.all([
        import(`${SDK}/firebase-app.js`),
        import(`${SDK}/firebase-firestore.js`),
        import(`${SDK}/firebase-auth.js`),
      ]);
      const app = appMod.initializeApp(firebaseConfig);
      await authMod.signInAnonymously(authMod.getAuth(app));
      this.impl = cloud(fs, fs.getFirestore(app));
    } catch (e) {
      console.warn('Firebase 연결에 실패해 이 기기 모드로 실행합니다.', e);
      this.initError = e;
    }
  },
  exists: (code) => store.pick(code).exists(code),
  create: (code, data) => store.pick(code).create(code, data),
  subscribe: (code, cb) => store.pick(code).subscribe(code, cb),
  update: (code, patches) => store.pick(code).update(code, patches),
  remove: (code) => store.pick(code).remove(code),
};
