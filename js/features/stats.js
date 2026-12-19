/* ============================================================
   features/stats.js — pestaña de estadísticas en tiempo real
   Autocontenido: desglose de producción por constructor,
   multiplicadores activos y sparkline SVG de ladrillos/s.
   ============================================================ */

(function () {
  const MAX_SAMPLES = 60; // últimos 2 min (1 muestra cada 2 s)
  const SAMPLE_MS = 2000;
  const history = [];

  function sample() {
    if (typeof getProduction !== 'function') return;
    history.push(getProduction());
    if (history.length > MAX_SAMPLES) history.shift();
  }

  function renderSummary() {
    const el = document.getElementById('stats-summary');
    if (!el || typeof S === 'undefined') return;
    const totalOwned = S.gens.reduce((a, b) => a + b, 0);
    const bps = getProduction();
    const peak = history.length ? Math.max(...history) : bps;
    const claimed = window.EventsFeature && typeof EventsFeature.getClaimedCount === 'function'
      ? EventsFeature.getClaimedCount()
      : 0;
    const pctAch = Math.round((achCount() / ACHIEVEMENTS.length) * 100);

    el.innerHTML = `
      <div class="stat-tile"><span>Producción actual</span><b>${fmt(bps)} /s</b></div>
      <div class="stat-tile"><span>Pico (sesión)</span><b>${fmt(peak)} /s</b></div>
      <div class="stat-tile"><span>Constructores</span><b>${fmtInt(totalOwned)}</b></div>
      <div class="stat-tile"><span>Valor de clic</span><b>${fmt(clickValue())}</b></div>
      <div class="stat-tile"><span>Eventos cobrados</span><b>${fmtInt(claimed)}</b></div>
      <div class="stat-tile"><span>Logros</span><b>${achCount()}/${ACHIEVEMENTS.length} (${pctAch}%)</b></div>
    `;
  }

  function renderSparkline() {
    const wrap = document.getElementById('stats-sparkline');
    if (!wrap) return;
    if (history.length < 2) {
      wrap.innerHTML = '<p class="muted" style="margin:6px 0 0">Recopilando datos de producción…</p>';
      return;
    }

    const w = 360;
    const h = 84;
    const pad = 6;
    const min = 0;
    const max = Math.max(...history, 1);
    const span = max - min || 1;

    const pts = history.map((v, i) => {
      const x = pad + (i / (history.length - 1)) * (w - pad * 2);
      const y = h - pad - ((v - min) / span) * (h - pad * 2);
      return `${x.toFixed(1)},${y.toFixed(1)}`;
    });

    const areaPts = `${pad},${h - pad} ${pts.join(' ')} ${(w - pad).toFixed(1)},${h - pad}`;
    const latest = history[history.length - 1];

    wrap.innerHTML = `
      <svg viewBox="0 0 ${w} ${h}" class="spark-svg" preserveAspectRatio="none" aria-label="Historial de producción">
        <defs>
          <linearGradient id="sparkFill" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stop-color="#f2c14e" stop-opacity="0.38"/>
            <stop offset="100%" stop-color="#f2c14e" stop-opacity="0.02"/>
          </linearGradient>
        </defs>
        <polygon points="${areaPts}" fill="url(#sparkFill)"/>
        <polyline points="${pts.join(' ')}" fill="none" stroke="#f2c14e" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>
      </svg>
      <div class="spark-legend">
        <span>Hace ${Math.round((history.length - 1) * SAMPLE_MS / 1000)}s</span>
        <span>Máx: <b>${fmt(max)}/s</b> · Ahora: <b>${fmt(latest)}/s</b></span>
      </div>
    `;
  }

  function renderMults() {
    const el = document.getElementById('stats-mults');
    if (!el || typeof globalMult !== 'function') return;
    const rows = [
      ['Pisos (altura)', floorMult()],
      ['Hitos cada 10 pisos', milestoneMult()],
      ['Planos (prestigio)', planoMult()],
      ['Cimientos (taller)', cimientosMult()],
      ['Logros', achMult()],
      ['Mejoras globales', upgradeGlobalMult()],
      ['Buffs temporales', typeof buffMult === 'function' ? buffMult() : 1],
      ['Ciudad (distritos)', typeof cityMult === 'function' ? cityMult() : 1],
      ['Avenidas (taller)', typeof avenidaMult === 'function' ? avenidaMult() : 1]
    ];

    el.innerHTML = rows.map(([label, val]) => `
      <div class="kv"><span>${label}</span><b class="${val > 1 ? 'mult-active' : ''}">×${fmt(val)}</b></div>
    `).join('') + `
      <div class="kv mult-total"><span>Total combinado</span><b>×${fmt(globalMult())}</b></div>
    `;
  }

  function renderBreakdown() {
    const el = document.getElementById('stats-breakdown');
    if (!el || typeof GENERATORS === 'undefined') return;
    const total = getProduction();
    if (total <= 0) {
      el.innerHTML = '<p class="muted" style="margin:4px 0 0">Contrata al menos un constructor para ver el reparto.</p>';
      return;
    }

    const items = [];
    for (let i = 0; i < GENERATORS.length; i++) {
      if (S.gens[i] <= 0) continue;
      const out = genOutput(i);
      items.push({
        icon: GENERATORS[i].icon,
        name: GENERATORS[i].name,
        owned: S.gens[i],
        out,
        pct: (out / total) * 100,
        hue: (i * 30) % 360
      });
    }

    items.sort((a, b) => b.out - a.out);

    el.innerHTML = items.map(it => `
      <div class="bar-row">
        <div class="bar-head">
          <span>${it.icon} <b>${it.name}</b> <span class="muted">×${fmtInt(it.owned)}</span></span>
          <span class="num">${fmt(it.out)}/s <span class="muted">(${it.pct < 0.1 ? '<0.1' : it.pct.toFixed(1)}%)</span></span>
        </div>
        <div class="bar-track">
          <div class="bar-fill" style="width:${Math.max(1.5, it.pct).toFixed(1)}%;background:linear-gradient(90deg,hsl(${it.hue} 65% 50%),hsl(${it.hue} 70% 62%))"></div>
        </div>
      </div>
    `).join('');
  }

  function renderStats() {
    if (typeof UI === 'undefined' || UI.activeTab !== 'stats') return;
    renderSummary();
    renderSparkline();
    renderMults();
    renderBreakdown();
  }

  function initStats() {
    sample();
    setInterval(() => {
      sample();
      renderStats();
    }, SAMPLE_MS);

    const tabs = document.getElementById('tabs');
    if (tabs) {
      tabs.addEventListener('click', () => {
        setTimeout(renderStats, 0);
      });
    }
    setInterval(renderStats, 500);
  }

  window.StatsFeature = { renderStats, getHistory: () => history.slice() };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initStats);
  } else {
    initStats();
  }
})();
