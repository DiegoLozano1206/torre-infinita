/* ============================================================
   features/events.js — eventos aleatorios de obra y barra de buffs
   Autocontenido: usa addBuff() / activeBuffs() de js/game.js
   sin modificar state.js ni game.js.
   ============================================================ */

(function () {
  const STORAGE_KEY = 'torre_infinita_events_enabled';
  const MIN_DELAY_MS = 45000;
  const MAX_DELAY_MS = 95000;
  const LIFETIME_MS = 18000;

  const EVENT_POOL = [
    {
      id: 'entrega_urgente',
      label: 'Entrega urgente',
      icon: '🚚',
      weight: 3,
      kind: 'instant',
      seconds: 45,
      clickMult: 20,
      color: 'brick'
    },
    {
      id: 'hallazgo',
      label: 'Hallazgo en cimientos',
      icon: '💎',
      weight: 1,
      kind: 'instant',
      seconds: 100,
      clickMult: 50,
      color: 'gold'
    },
    {
      id: 'inspeccion',
      label: 'Inspección perfecta',
      icon: '📋',
      weight: 3,
      kind: 'buff',
      mult: 2,
      durationMs: 60000,
      color: 'blue'
    },
    {
      id: 'fiebre_hormigon',
      label: 'Fiebre del hormigón',
      icon: '🔥',
      weight: 2,
      kind: 'buff',
      mult: 3,
      durationMs: 25000,
      color: 'gold'
    },
    {
      id: 'oferta_material',
      label: 'Ladrillos de oferta',
      icon: '🏷️',
      weight: 3,
      kind: 'buff',
      mult: 1.5,
      durationMs: 90000,
      color: 'green'
    },
    {
      id: 'sobretiempo',
      label: 'Sobretiempo nocturno',
      icon: '🌙',
      weight: 2,
      kind: 'buff',
      mult: 2.5,
      durationMs: 35000,
      color: 'violet'
    }
  ];

  let enabled = true;
  let spawnTimer = null;
  let activeEl = null;
  let activeExpireTimer = null;
  let totalClaimed = 0;

  function loadPref() {
    try {
      const raw = localStorage.getItem(STORAGE_KEY);
      enabled = raw === null ? true : raw === '1';
    } catch (_) {
      enabled = true;
    }
  }

  function savePref() {
    try {
      localStorage.setItem(STORAGE_KEY, enabled ? '1' : '0');
    } catch (_) {}
  }

  function emit(name, detail) {
    document.dispatchEvent(new CustomEvent(name, { detail }));
  }

  function pickEvent() {
    const total = EVENT_POOL.reduce((acc, e) => acc + e.weight, 0);
    let r = Math.random() * total;
    for (const ev of EVENT_POOL) {
      r -= ev.weight;
      if (r <= 0) return ev;
    }
    return EVENT_POOL[0];
  }

  function clearActive() {
    if (activeExpireTimer) {
      clearTimeout(activeExpireTimer);
      activeExpireTimer = null;
    }
    if (activeEl) {
      activeEl.remove();
      activeEl = null;
    }
  }

  function scheduleNext(customMs) {
    if (spawnTimer) {
      clearTimeout(spawnTimer);
      spawnTimer = null;
    }
    if (!enabled) return;
    const delay = typeof customMs === 'number'
      ? customMs
      : MIN_DELAY_MS + Math.random() * (MAX_DELAY_MS - MIN_DELAY_MS);
    spawnTimer = setTimeout(() => {
      spawnTimer = null;
      if (!enabled) return;
      const started = typeof S !== 'undefined' && (S.totalBricks > 0 || S.clicks > 0);
      if (document.hidden || !started || activeEl) {
        scheduleNext(10000);
        return;
      }
      spawnEvent();
    }, delay);
  }

  function claimEvent(ev, x, y) {
    clearActive();
    totalClaimed++;

    let msg = '';
    if (ev.kind === 'instant') {
      const prod = typeof getProduction === 'function' ? getProduction() : 0;
      const cv = typeof clickValue === 'function' ? clickValue() : 1;
      const gain = Math.max(Math.ceil(cv * ev.clickMult), Math.ceil(prod * ev.seconds), 10);
      S.bricks += gain;
      S.totalBricks += gain;
      S.allTimeBricks += gain;
      msg = `${ev.icon} ${ev.label}: +${fmt(gain)} ladrillos`;
      if (typeof floatNumber === 'function') floatNumber(x, y, '+' + fmt(gain));
    } else if (typeof addBuff === 'function') {
      addBuff({
        id: ev.id,
        label: ev.label,
        icon: ev.icon,
        mult: ev.mult,
        durationMs: ev.durationMs
      });
      const secs = Math.round(ev.durationMs / 1000);
      msg = `${ev.icon} ${ev.label}: ×${ev.mult} durante ${secs}s`;
      if (typeof floatNumber === 'function') floatNumber(x, y, `×${ev.mult} (${secs}s)`);
    }

    if (typeof toast === 'function') toast(msg, 'good');
    emit('torre:event-claim', { event: ev, totalClaimed });
    if (typeof renderAll === 'function') renderAll();
    scheduleNext();
  }

  function spawnEvent(forcedId) {
    const sky = document.getElementById('sky');
    if (!sky) return null;
    clearActive();

    const ev = (forcedId && EVENT_POOL.find(e => e.id === forcedId)) || pickEvent();
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = `site-event ev-${ev.color || 'gold'}`;
    btn.title = ev.label + ' — ¡haz clic!';
    btn.setAttribute('aria-label', `Evento de obra: ${ev.label}. Haz clic para reclamar.`);

    // Posición aleatoria dentro del cielo evitando bordes y el badge de altura
    const leftPct = 22 + Math.random() * 56;
    const topPct = 20 + Math.random() * 54;
    btn.style.left = leftPct + '%';
    btn.style.top = topPct + '%';

    btn.innerHTML = `
      <span class="site-event-icon">${ev.icon}</span>
      <span class="site-event-label">${ev.label}</span>
      <span class="site-event-timer" style="animation-duration:${LIFETIME_MS}ms"></span>
    `;

    btn.addEventListener('click', e => {
      e.stopPropagation();
      const rect = btn.getBoundingClientRect();
      claimEvent(ev, e.clientX || rect.left + rect.width / 2, e.clientY || rect.top);
    });

    sky.appendChild(btn);
    activeEl = btn;
    emit('torre:event-spawn', { event: ev });

    activeExpireTimer = setTimeout(() => {
      if (activeEl === btn) {
        btn.classList.add('leaving');
        setTimeout(() => {
          if (activeEl === btn) clearActive();
        }, 280);
        scheduleNext();
      }
    }, LIFETIME_MS);

    return ev;
  }

  function renderBuffBar() {
    const bar = document.getElementById('buff-bar');
    if (!bar || typeof activeBuffs !== 'function') return;

    const list = activeBuffs();
    if (!list.length) {
      if (!bar.hidden) {
        bar.hidden = true;
        bar.innerHTML = '';
      }
      return;
    }

    const now = Date.now();
    bar.hidden = false;
    bar.innerHTML = list.map(b => {
      const rem = Math.max(0, Math.ceil((b.endsAt - now) / 1000));
      const remText = rem >= 60
        ? `${Math.floor(rem / 60)}:${String(rem % 60).padStart(2, '0')}`
        : `${rem}s`;
      return `<div class="buff-pill" title="${b.label}">
        <span>${b.icon}</span>
        <span class="buff-name">${b.label}</span>
        <b>×${b.mult}</b>
        <span class="buff-time">${remText}</span>
      </div>`;
    }).join('');
  }

  function bindToggle() {
    const chk = document.getElementById('toggle-events');
    if (!chk) return;
    chk.checked = enabled;
    chk.addEventListener('change', e => {
      setEnabled(e.target.checked);
    });
  }

  function setEnabled(val) {
    enabled = !!val;
    savePref();
    const chk = document.getElementById('toggle-events');
    if (chk) chk.checked = enabled;
    if (!enabled) {
      clearActive();
      if (spawnTimer) {
        clearTimeout(spawnTimer);
        spawnTimer = null;
      }
    } else {
      scheduleNext(20000);
    }
  }

  function initEvents() {
    loadPref();
    bindToggle();
    renderBuffBar();
    setInterval(renderBuffBar, 250);
    scheduleNext(25000 + Math.random() * 20000);
  }

  window.EventsFeature = {
    spawnEvent,
    isEnabled: () => enabled,
    setEnabled,
    renderBuffBar,
    getClaimedCount: () => totalClaimed
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initEvents);
  } else {
    initEvents();
  }
})();
