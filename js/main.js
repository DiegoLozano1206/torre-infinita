/* ============================================================
   main.js — arranque, bucle principal y eventos
   ============================================================ */

let lastFrame = performance.now();
let lastUIUpdate = 0;
let lastAutosave = 0;

/* ---------- Eventos ---------- */

function bindEvents() {

  // Pestañas
  $$('#tabs .tab').forEach(btn => {
    btn.onclick = () => {
      $$('#tabs .tab').forEach(b => b.classList.remove('active'));
      $$('.tab-pane').forEach(p => p.classList.remove('active'));
      btn.classList.add('active');
      UI.activeTab = btn.dataset.tab;
      $('#pane-' + UI.activeTab).classList.add('active');
      renderAll(true);
    };
  });

  // Cantidad de compra
  $$('#buy-amount button').forEach(btn => {
    btn.onclick = () => {
      $$('#buy-amount button').forEach(b => b.classList.remove('active'));
      btn.classList.add('active');
      const a = btn.dataset.amount;
      S.buyAmount = a === 'max' ? 'max' : Number(a);
      renderAll(true);
    };
  });

  // Clic principal
  $('#click-btn').addEventListener('click', e => {
    const gain = doClick();
    floatNumber(e.clientX, e.clientY - 20, '+' + fmt(gain));
    renderAll();
  });

  // Construir pisos
  $('#buy-floor-btn').onclick = () => {
    if (buyFloors()) renderAll(true);
    else toast('Ladrillos insuficientes', 'bad');
  };

  // Demoler
  $('#prestige-btn').onclick = () => {
    const gain = planosOnReset();
    if (gain <= 0) return;
    showModal('¿Demoler la torre?',
      `<p>Vas a tirar abajo <b>${fmtInt(S.floors)} pisos</b> y empezar de nuevo.</p>
       <div class="kv"><span>Ganas</span><b>${fmtInt(gain)} planos 📜</b></div>
       <div class="kv"><span>Pierdes</span><b>ladrillos, constructores, mejoras y pisos</b></div>
       <div class="kv"><span>Conservas</span><b>planos, taller y logros</b></div>`,
      [
        { label: 'Cancelar' },
        { label: '💥 Demoler', danger: true, onClick: () => { doPrestige(); renderAll(true); } }
      ]);
  };

  // Automatización
  $('#auto-gen').onchange = e => { S.autoGen = e.target.checked; };
  $('#auto-floor').onchange = e => { S.autoFloor = e.target.checked; };

  // Ajustes
  $('#save-btn').onclick = () => saveGame();

  $('#export-btn').onclick = () => {
    showModal('Exportar partida',
      '<p class="muted">Copia este código y guárdalo en un sitio seguro.</p>',
      [{ label: 'Cerrar' }],
      { input: true, inputValue: exportSave(), readOnly: true });
  };

  $('#import-btn').onclick = () => {
    showModal('Importar partida',
      '<p class="muted">Pega aquí un código de exportación. Sustituirá tu partida actual.</p>',
      [
        { label: 'Cancelar' },
        { label: 'Importar', danger: true, onClick: v => {
            if (importSave(v)) { toast('Partida importada', 'good'); renderAll(true); }
            else return false;
          }
        }
      ],
      { input: true });
  };

  $('#wipe-btn').onclick = () => {
    showModal('Borrar partida',
      '<p>Esto borra <b>todo</b>: ladrillos, pisos, planos y logros. No se puede deshacer.</p>',
      [
        { label: 'Cancelar' },
        { label: 'Borrar todo', danger: true, onClick: () => {
            wipeSave();
            UI.genSig = ''; UI.upgradeSig = ''; UI.planoSig = ''; UI.achSig = -1; UI.msSig = -1; UI.towerSig = -1;
            renderAll(true);
            toast('Partida borrada', 'bad');
          }
        }
      ]);
  };

  // Cerrar modal con fondo o Escape
  $('#modal-backdrop').addEventListener('click', e => {
    if (e.target.id === 'modal-backdrop') closeModal();
  });
  document.addEventListener('keydown', e => {
    if (e.key === 'Escape') { closeModal(); return; }

    // Barra espaciadora = poner ladrillos
    if (e.code !== 'Space') return;
    if (!$('#modal-backdrop').hidden) return;
    const tag = document.activeElement && document.activeElement.tagName;
    if (tag === 'TEXTAREA' || tag === 'INPUT') return;
    e.preventDefault();
    doClick();
    renderAll();
  });

  // Guardado al cerrar
  window.addEventListener('beforeunload', () => saveGame(true));
}

/* ---------- Bucle ---------- */

function loop(now) {
  const dt = Math.min((now - lastFrame) / 1000, 1);
  lastFrame = now;

  tick(dt);

  if (now - lastUIUpdate > 100) {
    lastUIUpdate = now;
    renderAll();
  }
  if (now - lastAutosave > 15000) {
    lastAutosave = now;
    saveGame(true);
  }

  requestAnimationFrame(loop);
}

/* ---------- Arranque ---------- */

function init() {
  const loaded = loadGame();

  // Restaura la cantidad de compra seleccionada
  $$('#buy-amount button').forEach(b => {
    b.classList.toggle('active', String(S.buyAmount) === b.dataset.amount);
  });

  bindEvents();

  if (loaded) {
    const off = computeOffline();
    if (off && off.gained > 0) {
      showModal('🌙 Mientras no estabas...',
        `<p>La obra siguió trabajando durante <b>${fmtTime(off.capped)}</b>
         (al ${Math.round(CONF.offlineRate * 100)}% de rendimiento).</p>
         <div class="kv"><span>Ladrillos conseguidos</span><b>${fmt(off.gained)}</b></div>
         ${off.elapsed > off.capped
           ? `<div class="kv"><span>Tiempo no aprovechado</span><b>${fmtTime(off.elapsed - off.capped)}</b></div>
              <p class="muted">Sube <b>Turno nocturno</b> en el taller de planos para ampliar el límite.</p>`
           : ''}`,
        [{ label: '¡A seguir!' }]);
    }
  }

  renderAll(true);
  requestAnimationFrame(loop);
}

document.addEventListener('DOMContentLoaded', init);
