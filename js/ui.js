/* ============================================================
   ui.js — render y eventos de interfaz
   ============================================================ */

const $ = sel => document.querySelector(sel);
const $$ = sel => Array.from(document.querySelectorAll(sel));

const UI = {
  gens: [],        // refs de filas de constructores
  genSig: '',
  upgradeSig: '',
  planoSig: '',
  achSig: -1,
  msSig: -1,
  towerSig: -1,
  activeTab: 'constructores'
};

/* ============================================================
   Toasts
   ============================================================ */

function toast(text, kind) {
  const el = document.createElement('div');
  el.className = 'toast' + (kind ? ' ' + kind : '');
  el.textContent = text;
  $('#toasts').appendChild(el);
  setTimeout(() => {
    el.style.transition = 'opacity .3s';
    el.style.opacity = '0';
    setTimeout(() => el.remove(), 300);
  }, 2600);
  // Evita acumular toasts infinitos
  const all = $('#toasts').children;
  while (all.length > 5) all[0].remove();
}

/* ============================================================
   Modal
   ============================================================ */

function showModal(title, bodyHTML, actions, opts) {
  opts = opts || {};
  $('#modal-title').textContent = title;
  $('#modal-body').innerHTML = bodyHTML;

  const input = $('#modal-input');
  input.hidden = !opts.input;
  if (opts.input) {
    input.value = opts.inputValue || '';
    input.readOnly = !!opts.readOnly;
  }

  const bar = $('#modal-actions');
  bar.innerHTML = '';
  (actions || [{ label: 'Cerrar' }]).forEach(a => {
    const b = document.createElement('button');
    b.className = 'mini-btn' + (a.danger ? ' danger' : '');
    b.textContent = a.label;
    b.onclick = () => {
      if (!a.onClick || a.onClick(input.value) !== false) closeModal();
    };
    bar.appendChild(b);
  });

  $('#modal-backdrop').hidden = false;
  if (opts.input && opts.readOnly) { input.focus(); input.select(); }
}

function closeModal() {
  $('#modal-backdrop').hidden = true;
}

/* ============================================================
   Números flotantes al hacer clic
   ============================================================ */

function floatNumber(x, y, text) {
  const el = document.createElement('div');
  el.className = 'float-num';
  el.textContent = text;
  el.style.left = x + 'px';
  el.style.top = y + 'px';
  document.body.appendChild(el);
  setTimeout(() => el.remove(), 900);
}

/* ============================================================
   Cabecera
   ============================================================ */

function renderHeader() {
  $('#stat-bricks').textContent = fmt(S.bricks);
  $('#stat-bps').textContent = fmt(getProduction()) + ' /s';
  $('#stat-floors').textContent = fmtInt(S.floors);
  $('#stat-floor-mult').textContent = '×' + fmt(floorMult() * milestoneMult());
  $('#stat-planos').textContent = fmtInt(S.planos);
  $('#stat-plano-mult').textContent = '×' + fmt(planoMult() * cimientosMult());
  $('#stat-global').textContent = '×' + fmt(globalMult());
  $('#stat-ach').textContent = achCount() + ' logros';
  $('#click-gain').textContent = '+' + fmt(clickValue());
  $('#tower-title').textContent = towerTitle();
  $('#height-value').textContent = fmtInt(S.floors * 3);

  // Atmósfera dinámica según la altura de la torre
  const sky = $('#sky');
  if (sky) {
    const alt = Math.min(1, S.floors / 250);
    sky.style.setProperty('--alt', alt.toFixed(3));
    const stars = $('#stars');
    if (stars) stars.style.opacity = Math.max(0, Math.min(1, (S.floors - 40) / 140)).toFixed(2);
    const skyline = $('#skyline');
    if (skyline) skyline.style.transform = `translateY(${Math.min(70, S.floors * 0.45)}px)`;
  }
}

function towerTitle() {
  const f = S.floors;
  if (f === 0) return 'Obra sin empezar';
  if (f < 5) return 'Caseta de obra';
  if (f < 15) return 'Edificio bajo';
  if (f < 40) return 'Bloque de pisos';
  if (f < 80) return 'Torre urbana';
  if (f < 150) return 'Rascacielos';
  if (f < 250) return 'Aguja de las nubes';
  if (f < 400) return 'Torre estratosférica';
  if (f < 600) return 'Ascensor espacial';
  return 'Torre infinita';
}

/* ============================================================
   Torre (visual)
   ============================================================ */

const MAX_DRAWN_FLOORS = 130;
let lastTowerDraw = 0;

function makeFloorEl(i, animate) {
  const d = document.createElement('div');
  const isMs = (i + 1) % CONF.milestoneEvery === 0;
  const styleTier = i >= 200 ? ' cosmic' : i >= 60 ? ' glass' : '';
  const terrace = (!isMs && i > 0 && i % 5 === 0) ? 4 : 0;
  d.className = 'floor' + styleTier + (isMs ? ' milestone' : '') + (animate ? ' new' : '');
  d.style.width = Math.max(30, 112 - i * 0.28 + terrace) + 'px';
  const hue = (Math.floor(i / 10) * 24) % 360;
  if (i >= 200) {
    d.style.background = `linear-gradient(180deg, hsl(${(hue + 210) % 360} 58% 60%), hsl(${(hue + 230) % 360} 48% 30%))`;
  } else if (i >= 60) {
    d.style.background = `linear-gradient(180deg, hsl(${(hue + 180) % 360} 36% 58%), hsl(${(hue + 190) % 360} 34% 34%))`;
  } else {
    d.style.background = `linear-gradient(180deg, hsl(${hue} 42% 52%), hsl(${hue} 38% 34%))`;
  }
  return d;
}

/**
 * Dibuja la torre de forma incremental: solo añade los pisos nuevos y recorta
 * por abajo, para no reanimar toda la pila en cada compra.
 */
function renderTower() {
  const total = S.floors;
  if (UI.towerSig === total) return;

  // Con el arquitecto automático los pisos cambian muchas veces por segundo
  const now = performance.now();
  if (now - lastTowerDraw < 120) return;
  lastTowerDraw = now;

  const wrap = $('#floors');
  const scroller = $('#tower-scroll');
  const wasAtTop = scroller.scrollTop < 40;

  // Reconstrucción completa tras demoler o al cargar la página
  const rebuild = UI.towerSig < 0 || total < UI.towerSig;
  if (rebuild) {
    wrap.innerHTML = '';
    UI.towerSig = 0;
  }

  const from = Math.max(UI.towerSig, total - MAX_DRAWN_FLOORS);
  const animate = !rebuild && total - UI.towerSig <= 5;
  for (let i = from; i < total; i++) wrap.appendChild(makeFloorEl(i, animate));

  while (wrap.childElementCount > MAX_DRAWN_FLOORS) wrap.removeChild(wrap.firstElementChild);

  const hidden = total - wrap.childElementCount;
  const note = $('#tower-note');
  note.hidden = hidden <= 0;
  if (hidden > 0) note.textContent = `⋮ +${fmtInt(hidden)} pisos más abajo ⋮`;

  UI.towerSig = total;

  // Mantiene la vista pegada a la cima, salvo que estés mirando la base
  if (wasAtTop) scroller.scrollTop = 0;
}

/* ============================================================
   Constructores
   ============================================================ */

function genSignature() {
  let n = 0;
  for (let i = 0; i < GENERATORS.length; i++) if (isGenVisible(i)) n = i + 1;
  return n + '|' + S.buyAmount;
}

function renderGenerators(force) {
  const sig = genSignature();
  if (!force && sig === UI.genSig) { updateGenerators(); return; }
  UI.genSig = sig;

  const list = $('#gen-list');
  list.innerHTML = '';
  UI.gens = [];

  GENERATORS.forEach((g, i) => {
    if (!isGenVisible(i)) return;

    const row = document.createElement('div');
    row.className = 'row';
    row.innerHTML = `
      <div class="row-icon">${g.icon}</div>
      <div class="row-main">
        <div class="row-name">${g.name}</div>
        <div class="row-desc">${g.desc}</div>
        <div class="row-prod" data-prod></div>
      </div>
      <div class="row-right">
        <div class="row-owned" data-owned>0</div>
        <div class="row-cost" data-cost></div>
        <div class="row-qty" data-qty></div>
      </div>`;
    row.onclick = () => {
      if (buyGenerator(i)) { renderAll(); } else { toast('Ladrillos insuficientes', 'bad'); }
    };
    list.appendChild(row);

    UI.gens.push({
      i, row,
      cost: row.querySelector('[data-cost]'),
      owned: row.querySelector('[data-owned]'),
      prod: row.querySelector('[data-prod]'),
      qty: row.querySelector('[data-qty]')
    });
  });

  updateGenerators();
}

function updateGenerators() {
  const gm = globalMult();
  UI.gens.forEach(r => {
    const i = r.i;
    const amount = S.buyAmount === 'max' ? Math.max(1, genMaxBuy(i)) : S.buyAmount;
    const cost = genCost(i, amount);
    const can = cost <= S.bricks;

    r.row.classList.toggle('affordable', can);
    r.cost.textContent = fmt(cost);
    r.qty.textContent = '×' + fmtInt(amount);
    r.owned.textContent = fmtInt(S.gens[i]);

    const each = GENERATORS[i].prod * Math.pow(2, S.genLevels[i]) * gm;
    const total = genBaseOutput(i) * gm;
    r.prod.textContent = S.gens[i] > 0
      ? `${fmt(total)}/s en total · ${fmt(each)}/s cada uno`
      : `${fmt(each)}/s cada uno`;
  });
}

/* ============================================================
   Pisos
   ============================================================ */

function renderFloors() {
  const amount = S.buyAmount === 'max' ? Math.max(1, floorMaxBuy()) : S.buyAmount;
  const cost = floorCost(amount);
  const can = cost <= S.bricks;

  $('#floor-count').textContent = fmtInt(S.floors);
  $('#floor-bonus').textContent = '×' + fmt(floorMult());
  $('#milestone-bonus').textContent = '×' + fmt(milestoneMult());

  const nextMs = (milestoneCount() + 1) * CONF.milestoneEvery;
  const info = milestoneInfo(milestoneCount());
  $('#next-milestone').textContent = `${info.icon} ${info.name} (piso ${nextMs})`;

  $('#floor-buy-amount').textContent = fmtInt(amount);
  $('#floor-cost').textContent = fmt(cost) + ' ladrillos';
  $('#buy-floor-btn').disabled = !can;

  renderMilestones();
}

function renderMilestones() {
  const done = milestoneCount();
  if (UI.msSig === done) return;
  UI.msSig = done;

  const list = $('#milestone-list');
  list.innerHTML = '';
  const start = Math.max(0, done - 3);
  const end = Math.min(MILESTONE_NAMES.length, Math.max(done + 6, 8));

  for (let i = start; i < end; i++) {
    const info = milestoneInfo(i);
    const el = document.createElement('div');
    el.className = 'ms' + (i < done ? ' done' : '');
    el.innerHTML = `
      <span class="ms-icon">${info.icon}</span>
      <div>
        <div class="ms-name">${info.name}</div>
        <div class="ms-req">Piso ${(i + 1) * CONF.milestoneEvery} · ×${CONF.milestoneMult} producción</div>
      </div>`;
    list.appendChild(el);
  }
}

/* ============================================================
   Mejoras
   ============================================================ */

function renderUpgrades(force) {
  const avail = availableUpgrades();
  const sig = avail.map(u => u.id).join(',');
  if (!force && sig === UI.upgradeSig) { updateUpgradeAffordability(); return; }
  UI.upgradeSig = sig;

  const list = $('#upgrade-list');
  list.innerHTML = '';

  if (avail.length === 0) {
    list.innerHTML = '<p class="muted">No hay mejoras disponibles ahora mismo. Contrata más constructores y sube pisos para desbloquearlas.</p>';
    return;
  }

  avail.sort((a, b) => a.cost - b.cost).forEach(u => {
    const row = document.createElement('div');
    row.className = 'row';
    row.dataset.cost = u.cost;
    const tag = u.kind === 'click' ? '<span class="tag">clic</span>'
              : u.kind === 'all' ? '<span class="tag gold">global</span>'
              : u.kind === 'floor' ? '<span class="tag green">altura</span>' : '';
    row.innerHTML = `
      <div class="row-icon">${u.icon}</div>
      <div class="row-main">
        <div class="row-name">${u.name} ${tag}</div>
        <div class="row-desc">${u.desc}</div>
      </div>
      <div class="row-right">
        <div class="row-cost">${fmt(u.cost)}</div>
      </div>`;
    row.onclick = () => {
      if (buyUpgrade(u.id)) { toast('Mejora comprada: ' + u.name, 'good'); renderAll(true); }
      else toast('Ladrillos insuficientes', 'bad');
    };
    list.appendChild(row);
  });

  updateUpgradeAffordability();
}

function updateUpgradeAffordability() {
  $$('#upgrade-list .row').forEach(row => {
    row.classList.toggle('affordable', Number(row.dataset.cost) <= S.bricks);
  });
  const n = affordableUpgradeCount();
  const badge = $('#badge-upgrades');
  badge.textContent = n;
  badge.classList.toggle('show', n > 0);
}

/* ============================================================
   Planos (prestigio)
   ============================================================ */

function renderPlanos(force) {
  const gain = planosOnReset();
  $('#prestige-gain').textContent = fmtInt(gain);
  $('#prestige-bricks').textContent = fmt(S.totalBricks);
  $('#prestige-total').textContent = fmtInt(S.totalPlanos);
  $('#prestige-bonus').textContent = '×' + fmt(planoMult());
  $('#prestige-count').textContent = fmtInt(S.prestiges);

  const btn = $('#prestige-btn');
  btn.disabled = gain <= 0;
  $('#prestige-req').textContent = gain > 0
    ? `+${fmtInt(gain)} planos`
    : `Necesitas ${CONF.prestigeMinFloors} pisos (tienes ${fmtInt(S.floors)})`;

  const sig = PLANO_UPGRADES.map(p => planoLvl(p.id)).join(',') + '|' + Math.floor(S.planos);
  if (!force && sig === UI.planoSig) return;
  UI.planoSig = sig;

  const list = $('#plano-list');
  list.innerHTML = '';

  PLANO_UPGRADES.forEach(def => {
    const lvl = planoLvl(def.id);
    const maxed = isPlanoMaxed(def);
    const cost = planoCost(def);
    const can = !maxed && cost <= S.planos;

    const row = document.createElement('div');
    row.className = 'row' + (can ? ' affordable' : '') + (maxed ? ' locked' : '');
    row.innerHTML = `
      <div class="row-icon">${def.icon}</div>
      <div class="row-main">
        <div class="row-name">${def.name} ${def.max !== Infinity ? `<span class="tag">${lvl}/${def.max}</span>` : `<span class="tag">niv. ${lvl}</span>`}</div>
        <div class="row-desc">${def.desc}</div>
        <div class="row-prod">${def.effect(lvl)}</div>
      </div>
      <div class="row-right">
        <div class="row-cost">${maxed ? 'MÁX' : fmt(cost) + ' 📜'}</div>
      </div>`;
    if (!maxed) {
      row.onclick = () => {
        if (buyPlanoUpgrade(def.id)) { toast('Plano aplicado: ' + def.name, 'good'); renderAll(true); }
        else toast('Planos insuficientes', 'bad');
      };
    }
    list.appendChild(row);
  });
}

/* ============================================================
   Logros
   ============================================================ */

function renderAchievements(force) {
  const n = achCount();
  if (!force && UI.achSig === n) return;
  UI.achSig = n;

  $('#ach-progress').textContent = `(${n}/${ACHIEVEMENTS.length} · ×${fmt(achMult())})`;

  const grid = $('#achievement-list');
  grid.innerHTML = '';
  ACHIEVEMENTS.forEach(a => {
    const el = document.createElement('div');
    el.className = 'ach' + (S.achievements[a.id] ? ' unlocked' : '');
    el.innerHTML = `
      <div class="ach-icon">${a.icon}</div>
      <div class="ach-name">${a.name}</div>
      <div class="ach-desc">${a.desc}</div>`;
    grid.appendChild(el);
  });
}

/* ============================================================
   Ajustes
   ============================================================ */

function renderSettings() {
  $('#stat-playtime').textContent = fmtTime(S.playtime);
  $('#stat-total-bricks').textContent = fmt(S.allTimeBricks);
  $('#stat-clicks').textContent = fmtInt(S.clicks);
  $('#stat-lastsave').textContent = new Date(S.lastSave).toLocaleTimeString('es-ES');

  const g = $('#auto-gen'), f = $('#auto-floor');
  const hasG = planoLvl('capataz') > 0, hasF = planoLvl('arquitecto') > 0;
  g.disabled = !hasG; f.disabled = !hasF;
  g.parentElement.classList.toggle('disabled', !hasG);
  f.parentElement.classList.toggle('disabled', !hasF);
  g.checked = S.autoGen && hasG;
  f.checked = S.autoFloor && hasF;
}

/* ============================================================
   Render global
   ============================================================ */

function renderAll(force) {
  renderHeader();
  renderTower();
  switch (UI.activeTab) {
    case 'constructores': renderGenerators(force); break;
    case 'pisos':         renderFloors(); break;
    case 'mejoras':       renderUpgrades(force); break;
    case 'planos':        renderPlanos(force); break;
    case 'logros':        renderAchievements(force); break;
    case 'ajustes':       renderSettings(); break;
  }
  updateUpgradeAffordability();
}
