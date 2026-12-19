/* ============================================================
   game.js — reglas, cálculos y acciones del juego
   ============================================================ */

const UPGRADE_BY_ID = {};
UPGRADES.forEach(u => { UPGRADE_BY_ID[u.id] = u; });

const PLANO_BY_ID = {};
PLANO_UPGRADES.forEach(p => { PLANO_BY_ID[p.id] = p; });

const DISTRICT_BY_ID = {};
DISTRICT_UPGRADES.forEach(d => { DISTRICT_BY_ID[d.id] = d; });

/* ---------- Helpers de prestigio (planos) ---------- */

function planoLvl(id) {
  return S.planoLevels[id] || 0;
}

function planoCost(def) {
  return Math.ceil(def.cost(planoLvl(def.id)));
}

function isPlanoMaxed(def) {
  return planoLvl(def.id) >= def.max;
}

/* ---------- Helpers de meta-prestigio (distritos) ---------- */
/* Mismo patrón que arriba, una capa más alta: ver doFoundCity() más abajo. */

function districtLvl(id) {
  return S.districtLevels[id] || 0;
}

function districtCost(def) {
  return Math.ceil(def.cost(districtLvl(def.id)));
}

function isDistrictMaxed(def) {
  return districtLvl(def.id) >= def.max;
}

/* ---------- Constructores ---------- */

function genCostMult() {
  return Math.pow(0.98, planoLvl('logistica')) * Math.pow(0.97, districtLvl('gremio'));
}

function genCost(i, amount) {
  return geomCost(GENERATORS[i].cost * genCostMult(), CONF.genGrowth, S.gens[i], amount);
}

function genMaxBuy(i) {
  return geomMax(GENERATORS[i].cost * genCostMult(), CONF.genGrowth, S.gens[i], S.bricks);
}

/** Producción base (sin multiplicador global) de un constructor. */
function genBaseOutput(i) {
  return S.gens[i] * GENERATORS[i].prod * Math.pow(2, S.genLevels[i]);
}

/** Producción real de un constructor, ya multiplicada. */
function genOutput(i) {
  return genBaseOutput(i) * globalMult();
}

function isGenVisible(i) {
  if (i === 0) return true;
  if (S.gens[i] > 0) return true;
  // Visible cuando ya tienes el anterior o te acercas al precio
  return S.gens[i - 1] >= 1 && S.totalBricks >= GENERATORS[i].cost * 0.35;
}

/* ---------- Pisos ---------- */

function floorCostMult() {
  return Math.pow(0.97, planoLvl('modular')) * Math.pow(0.96, districtLvl('banco'));
}

function floorCost(amount) {
  return geomCost(CONF.floorBaseCost * floorCostMult(), CONF.floorGrowth, S.floors, amount);
}

function floorMaxBuy() {
  return geomMax(CONF.floorBaseCost * floorCostMult(), CONF.floorGrowth, S.floors, S.bricks);
}

/** Bonus por piso aportado por mejoras tipo 'floor'. */
function floorUpgradeBonus() {
  let extra = 0;
  UPGRADES.forEach(u => {
    if (u.kind === 'floor' && S.upgrades[u.id]) extra += u.value;
  });
  return extra;
}

function floorMult() {
  const perFloor = CONF.floorLinearBonus + floorUpgradeBonus();
  return (1 + perFloor * S.floors) * Math.pow(CONF.floorExpBonus, S.floors);
}

function milestoneCount() {
  return Math.floor(S.floors / CONF.milestoneEvery);
}

function milestoneMult() {
  return Math.pow(CONF.milestoneMult, milestoneCount());
}

function milestoneInfo(index) {
  const named = MILESTONE_NAMES[index];
  return named
    ? { name: named[0], icon: named[1] }
    : { name: 'Nivel ' + ((index + 1) * CONF.milestoneEvery), icon: '✨' };
}

/* ---------- Multiplicadores ---------- */

function planoMult() {
  return 1 + CONF.planoBonus * S.totalPlanos;
}

function achCount() {
  return Object.keys(S.achievements).length;
}

function achMult() {
  return 1 + CONF.achBonus * achCount();
}

function upgradeGlobalMult() {
  let m = 1;
  UPGRADES.forEach(u => {
    if (u.kind === 'all' && S.upgrades[u.id]) m *= u.value;
  });
  return m;
}

function cimientosMult() {
  return Math.pow(1.5, planoLvl('cimientos'));
}

/* ---------- Buffs temporales ----------
 * API pensada para features autocontenidas (eventos aleatorios, bonus por
 * tiempo limitado, etc.) que no necesitan tocar el motor: basta con llamar
 * a addBuff() desde el archivo de la feature. */

/** Añade un multiplicador temporal. Ej:
 *  addBuff({ id: 'inspeccion', label: 'Inspección sorpresa', icon: '📋', mult: 2, durationMs: 60000 })
 *  Si se repite un `id` activo, reemplaza al anterior (no se acumulan duplicados). */
function addBuff(buff) {
  const id = buff.id || ('buff_' + Date.now() + '_' + Math.random().toString(36).slice(2, 7));
  S.buffs = S.buffs.filter(b => b.id !== id);
  S.buffs.push({
    id,
    label: buff.label || 'Bonus',
    icon: buff.icon || '✨',
    mult: buff.mult > 0 ? buff.mult : 1,
    endsAt: Date.now() + Math.max(0, buff.durationMs || 0)
  });
  return id;
}

/** Quita expirados y devuelve los buffs vigentes (para que la UI los liste). */
function activeBuffs() {
  const now = Date.now();
  if (S.buffs.some(b => b.endsAt <= now)) {
    S.buffs = S.buffs.filter(b => b.endsAt > now);
  }
  return S.buffs;
}

function buffMult() {
  let m = 1;
  activeBuffs().forEach(b => { m *= b.mult; });
  return m;
}

/* ---------- Meta-prestigio "Ciudad" ---------- */

/** ×CONF.cityMult por cada distrito fundado (nunca se resetea). */
function cityMult() {
  return Math.pow(CONF.cityMult, S.totalDistricts);
}

function avenidaMult() {
  return Math.pow(1.4, districtLvl('avenida'));
}

function globalMult() {
  return floorMult() * milestoneMult() * planoMult() * achMult()
       * upgradeGlobalMult() * cimientosMult() * buffMult()
       * cityMult() * avenidaMult();
}

/* ---------- Producción y clic ---------- */

function baseProduction() {
  let p = 0;
  for (let i = 0; i < GENERATORS.length; i++) p += genBaseOutput(i);
  return p;
}

function getProduction() {
  return baseProduction() * globalMult();
}

function clickValue() {
  let v = 1;
  UPGRADES.forEach(u => {
    if (u.kind === 'click' && S.upgrades[u.id]) v *= u.value;
  });
  v *= Math.pow(2, planoLvl('martillo'));
  return v * globalMult() + getProduction() * CONF.clickFromBps;
}

/* ---------- Acciones ---------- */

function doClick() {
  const gain = clickValue();
  addBricks(gain);
  S.clicks++;
  return gain;
}

function addBricks(n) {
  S.bricks += n;
  S.totalBricks += n;
  S.allTimeBricks += n;
}

function resolveAmount(maxFn) {
  if (S.buyAmount === 'max') return Math.max(1, maxFn());
  return S.buyAmount;
}

function buyGenerator(i, forcedAmount) {
  let amount = forcedAmount != null ? forcedAmount : resolveAmount(() => genMaxBuy(i));
  if (amount <= 0) return false;
  const cost = genCost(i, amount);
  if (cost > S.bricks) return false;
  S.bricks -= cost;
  S.gens[i] += amount;
  return true;
}

function buyFloors(forcedAmount) {
  let amount = forcedAmount != null ? forcedAmount : resolveAmount(floorMaxBuy);
  if (amount <= 0) return false;
  const cost = floorCost(amount);
  if (cost > S.bricks) return false;
  const before = milestoneCount();
  S.bricks -= cost;
  S.floors += amount;
  const after = milestoneCount();
  if (after > before && !forcedAmount) {
    const info = milestoneInfo(after - 1);
    toast(`${info.icon} Hito alcanzado: ${info.name}`, 'good');
  }
  return true;
}

function buyUpgrade(id) {
  const u = UPGRADE_BY_ID[id];
  if (!u || S.upgrades[id] || u.cost > S.bricks) return false;
  S.bricks -= u.cost;
  S.upgrades[id] = true;
  if (u.kind === 'gen') S.genLevels[u.target]++;
  return true;
}

function isUpgradeAvailable(u) {
  return !S.upgrades[u.id] && u.unlock(S);
}

function availableUpgrades() {
  return UPGRADES.filter(isUpgradeAvailable);
}

function affordableUpgradeCount() {
  return availableUpgrades().filter(u => u.cost <= S.bricks).length;
}

function buyPlanoUpgrade(id) {
  const def = PLANO_BY_ID[id];
  if (!def || isPlanoMaxed(def)) return false;
  const cost = planoCost(def);
  if (cost > S.planos) return false;
  S.planos -= cost;
  S.planoLevels[id] = planoLvl(id) + 1;
  if (id === 'capataz') S.autoGen = true;
  if (id === 'arquitecto') S.autoFloor = true;
  return true;
}

function buyDistrictUpgrade(id) {
  const def = DISTRICT_BY_ID[id];
  if (!def || isDistrictMaxed(def)) return false;
  const cost = districtCost(def);
  if (cost > S.districts) return false;
  S.districts -= cost;
  S.districtLevels[id] = districtLvl(id) + 1;
  if (id === 'consejo') S.autoPlano = true;
  return true;
}

/* ---------- Prestigio ---------- */

/**
 * Planos al demoler: crece como potencia de los ladrillos producidos en esta
 * obra (ley de potencias, no logarítmica) para que cada demolición rinda más
 * que la anterior. Los pisos son el requisito de entrada.
 */
function planosOnReset() {
  if (S.floors < CONF.prestigeMinFloors) return 0;
  const raw = Math.pow(Math.max(0, S.totalBricks) / CONF.prestigeDiv, CONF.prestigeExp);
  return Math.floor(raw * Math.pow(1.15, planoLvl('compuesto')));
}

function canPrestige() {
  return planosOnReset() > 0;
}

function doPrestige() {
  const gain = planosOnReset();
  if (gain <= 0) return false;

  S.planos += gain;
  S.totalPlanos += gain;
  S.prestiges++;

  const herencia = planoLvl('herencia');
  const startBricks = herencia > 0 ? 1000 * Math.pow(25, herencia - 1) : 0;

  S.bricks = startBricks;
  S.totalBricks = startBricks;
  S.gens = GENERATORS.map(() => 0);
  S.genLevels = GENERATORS.map(() => 0);
  S.upgrades = {};
  S.floors = 0;

  toast(`💥 Torre demolida. +${fmt(gain)} planos`, 'good');
  return true;
}

/* ---------- Meta-prestigio "Ciudad" ---------- */

/**
 * Distritos al fundar: potencia de los planos totales ganados en esta "era"
 * (misma forma que planosOnReset, una capa más arriba). Requiere
 * CONF.cityMinPlanos de totalPlanos acumulados para poder fundar.
 */
function districtsOnFound() {
  if (S.totalPlanos < CONF.cityMinPlanos) return 0;
  const raw = Math.pow(S.totalPlanos / CONF.cityDiv, CONF.cityExp);
  return Math.floor(raw);
}

function canFoundCity() {
  return districtsOnFound() > 0;
}

/**
 * Fundar un distrito nuevo: resetea la torre Y el taller de planos (como una
 * demolición, pero un piso más arriba) a cambio de `districts` permanentes,
 * que multiplican la producción mucho más fuerte que un plano (cityMult).
 * El "Archivo municipal" permite conservar una fracción de los niveles del
 * taller de planos en vez de perderlos todos.
 */
function doFoundCity() {
  const gain = districtsOnFound();
  if (gain <= 0) return false;

  const name = DISTRICT_NAMES[S.cityFoundings % DISTRICT_NAMES.length];

  S.districts += gain;
  S.totalDistricts += gain;
  S.cityFoundings++;

  const carryPct = Math.min(1, districtLvl('archivo') * 0.2);
  const carried = {};
  if (carryPct > 0) {
    Object.keys(S.planoLevels).forEach(id => {
      const lvl = Math.floor(S.planoLevels[id] * carryPct);
      if (lvl > 0) carried[id] = lvl;
    });
  }

  S.bricks = 0;
  S.totalBricks = 0;
  S.gens = GENERATORS.map(() => 0);
  S.genLevels = GENERATORS.map(() => 0);
  S.upgrades = {};
  S.floors = 0;
  S.planos = 0;
  S.totalPlanos = 0;
  S.prestiges = 0;
  S.planoLevels = carried;

  toast(`🏙️ ${name} fundado. +${fmt(gain)} distritos`, 'good');
  return true;
}

/* ---------- Logros ---------- */

function checkAchievements() {
  ACHIEVEMENTS.forEach(a => {
    if (!S.achievements[a.id] && a.check(S)) {
      S.achievements[a.id] = true;
      toast(`${a.icon} Logro: ${a.name}`, 'good');
    }
  });
}

/* ---------- Automatización ---------- */

function runAutobuyers() {
  if (S.autoFloor && planoLvl('arquitecto') > 0) {
    if (floorCost(1) <= S.bricks) buyFloors(1);
  }

  if (S.autoGen && planoLvl('capataz') > 0) {
    let best = -1;
    let bestRatio = Infinity;
    for (let i = 0; i < GENERATORS.length; i++) {
      if (!isGenVisible(i)) continue;
      const cost = genCost(i, 1);
      if (cost > S.bricks) continue;
      const added = GENERATORS[i].prod * Math.pow(2, S.genLevels[i]);
      const ratio = cost / added;
      if (ratio < bestRatio) { bestRatio = ratio; best = i; }
    }
    if (best >= 0) buyGenerator(best, 1);
  }

  if (S.autoPlano && districtLvl('consejo') > 0) {
    let best = null, bestRatio = Infinity;
    for (const def of PLANO_UPGRADES) {
      if (isPlanoMaxed(def)) continue;
      const cost = planoCost(def);
      if (cost > S.planos) continue;
      if (cost < bestRatio) { bestRatio = cost; best = def.id; }
    }
    if (best) buyPlanoUpgrade(best);
  }
}

/* ---------- Tick ---------- */

function tick(dt) {
  activeBuffs();   // purga expirados también fuera de getProduction()
  const produced = getProduction() * dt;
  if (produced > 0) addBricks(produced);
  S.playtime += dt;
  runAutobuyers();
  checkAchievements();
}

/* ---------- Progreso sin conexión ---------- */

function offlineCapSeconds() {
  return (CONF.offlineBaseHours + planoLvl('turno') * 2) * 3600;
}

function computeOffline() {
  const elapsed = (Date.now() - S.lastSave) / 1000;
  if (elapsed < 30) return null;
  const capped = Math.min(elapsed, offlineCapSeconds());
  const gained = getProduction() * capped * CONF.offlineRate;
  if (gained <= 0) return { elapsed, capped, gained: 0 };
  addBricks(gained);
  return { elapsed, capped, gained };
}
