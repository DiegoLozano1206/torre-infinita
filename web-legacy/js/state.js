/* ============================================================
   state.js — estado de la partida, guardado y carga
   ============================================================ */

const SAVE_KEY = 'torre_infinita_v1';

function defaultState() {
  return {
    version: 1,

    // recursos de la ronda actual
    bricks: 0,
    totalBricks: 0,       // acumulado de la ronda (para desbloqueos)
    gens: GENERATORS.map(() => 0),
    genLevels: GENERATORS.map(() => 0),   // niveles de mejora comprados por constructor
    upgrades: {},         // id -> true
    floors: 0,

    // prestigio (persiste entre demoliciones)
    planos: 0,
    totalPlanos: 0,
    prestiges: 0,
    planoLevels: {},      // id -> nivel
    autoPlano: false,     // auto-compra del taller de planos (Consejo automático)

    // meta-prestigio "Ciudad" (persiste entre fundaciones de distrito,
    // que a su vez resetean todo lo de arriba — ver doFoundCity() en game.js)
    districts: 0,
    totalDistricts: 0,
    districtLevels: {},   // id -> nivel
    cityFoundings: 0,

    // logros (persisten)
    achievements: {},

    // buffs temporales (p.ej. eventos aleatorios de obra). Ver addBuff() en
    // game.js — API pensada para que features nuevas no tengan que tocar
    // el motor. Cada entrada: { id, label, icon, mult, endsAt }
    buffs: [],

    // ajustes / contadores
    buyAmount: 1,
    autoGen: false,
    autoFloor: false,
    clicks: 0,
    playtime: 0,
    allTimeBricks: 0,
    lastSave: Date.now(),
    startedAt: Date.now()
  };
}

let S = defaultState();

/* ---------- Guardado ---------- */

function saveGame(silent) {
  S.lastSave = Date.now();
  try {
    localStorage.setItem(SAVE_KEY, JSON.stringify(S));
    if (!silent) toast('Partida guardada', 'good');
    return true;
  } catch (e) {
    if (!silent) toast('No se pudo guardar: ' + e.message, 'bad');
    return false;
  }
}

function loadGame() {
  let raw = null;
  try {
    raw = localStorage.getItem(SAVE_KEY);
  } catch (e) {
    return false;
  }
  if (!raw) return false;

  try {
    const data = JSON.parse(raw);
    S = migrate(data);
    return true;
  } catch (e) {
    console.error('Guardado corrupto:', e);
    return false;
  }
}

/** Mezcla un guardado antiguo con la estructura actual (por si añadimos contenido). */
function migrate(data) {
  const base = defaultState();
  const out = Object.assign(base, data);

  // Los arrays deben tener la longitud actual de GENERATORS
  out.gens = GENERATORS.map((_, i) => Number(data.gens && data.gens[i]) || 0);
  out.genLevels = GENERATORS.map((_, i) => Number(data.genLevels && data.genLevels[i]) || 0);

  out.upgrades = data.upgrades || {};
  out.planoLevels = data.planoLevels || {};
  out.districtLevels = data.districtLevels || {};
  out.achievements = data.achievements || {};
  out.buffs = Array.isArray(data.buffs) ? data.buffs : [];

  // Saneado numérico
  ['bricks', 'totalBricks', 'planos', 'totalPlanos', 'prestiges', 'floors',
   'clicks', 'playtime', 'allTimeBricks', 'districts', 'totalDistricts',
   'cityFoundings'].forEach(k => {
    const v = Number(out[k]);
    out[k] = isFinite(v) && v >= 0 ? v : 0;
  });

  if (!out.lastSave) out.lastSave = Date.now();
  if (!out.startedAt) out.startedAt = Date.now();
  return out;
}

function exportSave() {
  return btoa(unescape(encodeURIComponent(JSON.stringify(S))));
}

function importSave(text) {
  try {
    const json = decodeURIComponent(escape(atob(text.trim())));
    const data = JSON.parse(json);
    if (typeof data !== 'object' || data === null) throw new Error('formato inválido');
    S = migrate(data);
    saveGame(true);
    return true;
  } catch (e) {
    toast('Código de importación inválido', 'bad');
    return false;
  }
}

function wipeSave() {
  try { localStorage.removeItem(SAVE_KEY); } catch (e) { /* ignorado */ }
  S = defaultState();
}
