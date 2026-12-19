/* ============================================================
   features/ciudad.js — panel de meta-prestigio "Ciudad" (M3)
   Autocontenido: consume la API de js/data.js y js/game.js
   (DISTRICT_UPGRADES, districtsOnFound, doFoundCity,
   buyDistrictUpgrade, cityMult, avenidaMult, districtLvl).
   ============================================================ */

(function () {
  let lastSig = '';

  function isReady() {
    return typeof S !== 'undefined'
      && typeof DISTRICT_UPGRADES !== 'undefined'
      && typeof doFoundCity === 'function'
      && typeof districtLvl === 'function';
  }

  function renderCiudad(force) {
    if (!isReady()) return;

    const can = canFoundCity();
    const badge = document.getElementById('badge-ciudad');
    if (badge) {
      badge.textContent = can ? fmtInt(districtsOnFound()) : '';
      badge.classList.toggle('show', can);
    }

    // Sincronizar toggle "Consejo automático" en Ajustes
    const autoEl = document.getElementById('auto-plano');
    if (autoEl) {
      const hasConsejo = districtLvl('consejo') > 0;
      autoEl.disabled = !hasConsejo;
      autoEl.parentElement.classList.toggle('disabled', !hasConsejo);
      autoEl.checked = !!(S.autoPlano && hasConsejo);
    }

    if (typeof UI === 'undefined' || UI.activeTab !== 'ciudad') return;

    const gain = districtsOnFound();
    const minPlanos = CONF.cityMinPlanos || 500;
    const pct = Math.min(100, Math.round((S.totalPlanos / minPlanos) * 100));

    const el = id => document.getElementById(id);
    if (el('city-gain')) el('city-gain').textContent = fmtInt(gain);
    if (el('city-planos')) el('city-planos').textContent = `${fmtInt(S.totalPlanos)} / ${fmtInt(minPlanos)}`;
    if (el('city-districts')) el('city-districts').textContent = fmtInt(S.districts);
    if (el('city-total')) el('city-total').textContent = fmtInt(S.totalDistricts);
    if (el('city-mult')) el('city-mult').textContent = '×' + fmt(cityMult() * avenidaMult());
    if (el('city-count')) el('city-count').textContent = fmtInt(S.cityFoundings);
    if (el('city-progress-fill')) el('city-progress-fill').style.width = pct + '%';

    const btn = el('city-found-btn');
    const req = el('city-req');
    if (btn) btn.disabled = gain <= 0;
    if (req) {
      req.textContent = gain > 0
        ? `+${fmtInt(gain)} distrito${gain === 1 ? '' : 's'}`
        : `Necesitas ${fmtInt(minPlanos)} planos totales (${pct}%)`;
    }

    const sig = DISTRICT_UPGRADES.map(d => districtLvl(d.id)).join(',') + '|' + Math.floor(S.districts);
    if (!force && sig === lastSig) return;
    lastSig = sig;

    const list = el('district-list');
    if (!list) return;
    list.innerHTML = '';

    DISTRICT_UPGRADES.forEach(def => {
      const lvl = districtLvl(def.id);
      const maxed = isDistrictMaxed(def);
      const cost = districtCost(def);
      const afford = !maxed && cost <= S.districts;

      const row = document.createElement('div');
      row.className = 'row' + (afford ? ' affordable' : '') + (maxed ? ' locked' : '');
      row.innerHTML = `
        <div class="row-icon">${def.icon}</div>
        <div class="row-main">
          <div class="row-name">${def.name} ${def.max !== Infinity ? `<span class="tag city">${lvl}/${def.max}</span>` : `<span class="tag city">niv. ${lvl}</span>`}</div>
          <div class="row-desc">${def.desc}</div>
          <div class="row-prod">${def.effect(lvl)}</div>
        </div>
        <div class="row-right">
          <div class="row-cost">${maxed ? 'MÁX' : fmt(cost) + ' 🏙️'}</div>
        </div>`;
      if (!maxed) {
        row.onclick = () => {
          if (buyDistrictUpgrade(def.id)) {
            if (typeof toast === 'function') toast('Mejora municipal: ' + def.name, 'good');
            if (typeof renderAll === 'function') renderAll(true);
            renderCiudad(true);
          } else if (typeof toast === 'function') {
            toast('Distritos insuficientes', 'bad');
          }
        };
      }
      list.appendChild(row);
    });
  }

  function bindCiudad() {
    const foundBtn = document.getElementById('city-found-btn');
    if (foundBtn) {
      foundBtn.addEventListener('click', () => {
        if (!isReady()) return;
        const gain = districtsOnFound();
        if (gain <= 0) return;
        const carryPct = Math.min(100, districtLvl('archivo') * 20);
        const keepNote = carryPct > 0
          ? ` (conservas ${carryPct}% del taller de planos por Archivo municipal)`
          : '';
        showModal('¿Fundar un nuevo distrito?',
          `<p>Vas a abrir otro solar de 4×4 metros y comenzar una nueva era de la ciudad.</p>
           <div class="kv"><span>Ganas</span><b>+${fmtInt(gain)} distrito${gain === 1 ? '' : 's'} 🏙️</b></div>
           <div class="kv"><span>Pierdes</span><b>ladrillos, constructores, pisos, mejoras y planos${keepNote}</b></div>
           <div class="kv"><span>Conservas</span><b>distritos, taller municipal y logros</b></div>`,
          [
            { label: 'Cancelar' },
            {
              label: '🏙️ Fundar distrito',
              danger: true,
              onClick: () => {
                if (doFoundCity()) {
                  if (typeof UI !== 'undefined') {
                    UI.genSig = '';
                    UI.upgradeSig = '';
                    UI.planoSig = '';
                    UI.msSig = -1;
                    UI.towerSig = -1;
                  }
                  lastSig = '';
                  if (typeof renderAll === 'function') renderAll(true);
                  renderCiudad(true);
                }
              }
            }
          ]);
      });
    }

    const autoEl = document.getElementById('auto-plano');
    if (autoEl) {
      autoEl.addEventListener('change', e => {
        if (typeof S !== 'undefined') S.autoPlano = e.target.checked;
      });
    }

    const tabs = document.getElementById('tabs');
    if (tabs) {
      tabs.addEventListener('click', () => setTimeout(() => renderCiudad(true), 0));
    }
  }

  function initCiudad() {
    bindCiudad();
    renderCiudad(true);
    setInterval(() => renderCiudad(false), 300);
  }

  window.CiudadFeature = { renderCiudad };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initCiudad);
  } else {
    initCiudad();
  }
})();
