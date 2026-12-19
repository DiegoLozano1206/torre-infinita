/* ============================================================
   features/story.js — "Crónica de la Obra" (historia progresiva)
   Autocontenido: desbloquea capítulos según tu progreso real
   sin modificar js/data.js, js/state.js ni js/game.js.
   ============================================================ */

(function () {
  const STORAGE_KEY = 'torre_infinita_story_seen';

  const CHAPTERS = [
    {
      id: 'c0',
      tag: 'Prólogo',
      title: 'El solar de 4×4',
      icon: '📜',
      reqText: 'Inicio',
      check: () => true,
      text: 'Heredaste un terreno minúsculo en el centro del barrio, un ladrillo suelto y una llana torcida. En el suelo alguien pintó con tiza: «Aquí se apoyó la primera.» Nadie en la calle recuerda qué significa.'
    },
    {
      id: 'c1',
      tag: 'Capítulo I',
      title: 'La cláusula 14-B',
      icon: '🧱',
      reqText: '1 piso',
      check: s => s.floors >= 1,
      text: 'Ya tienes tu primer piso. Don Anselmo, el inspector municipal, llegó con una multa preparada… hasta que leyó el pie de página de la escritura: «Se autoriza edificar sin límite de altura.» Guardó el bolígrafo muy despacio.'
    },
    {
      id: 'c2',
      tag: 'Capítulo II',
      title: 'Inspección municipal',
      icon: '📋',
      reqText: '10 pisos',
      check: s => s.floors >= 10,
      text: 'Tu torre ya le tapa el sol a la cafetera de la alcaldía. Don Anselmo volvió a subir —esta vez con casco y un termo— solo para comprobar que los muros no se mueven. «Algo aquí no me cuadra», murmuró mirando la cimentación.'
    },
    {
      id: 'c3',
      tag: 'Capítulo III',
      title: 'Vecinos con vértigo',
      icon: '🏘️',
      reqText: '25 pisos',
      check: s => s.floors >= 25,
      text: 'Las palomas han empezado a pedir permiso para descansar en el balcón. A esta altura los ingenieros dejan de hablar de reformas y empiezan a hablar de demoliciones… con una sonrisa inquietante.'
    },
    {
      id: 'c4',
      tag: 'Capítulo IV',
      title: 'El reverso de la factura',
      icon: '💥',
      reqText: '1.ª demolición',
      check: s => s.prestiges >= 1 || s.totalPlanos >= 1,
      text: 'Al caer la torre no quedó solo polvo. Entre los escombros aparecieron planos impecables, dibujados en el reverso de facturas antiguas con tu propia letra. Marta, del Archivo Municipal, solo dijo: «No preguntes. Empieza otra vez.»'
    },
    {
      id: 'c5',
      tag: 'Capítulo V',
      title: 'Sobre las nubes',
      icon: '☁️',
      reqText: '100 pisos',
      check: s => s.floors >= 100,
      text: 'Ya no llueve sobre la obra; llueve debajo. La radio local emite el parte meteorológico mirando por tu ventana, y los obreros piden prima de altura y bufanda.'
    },
    {
      id: 'c6',
      tag: 'Capítulo VI',
      title: 'Aduanas orbitales',
      icon: '🛰️',
      reqText: '200 pisos',
      check: s => s.floors >= 200,
      text: 'El Consejo Municipal abrió a toda prisa una ventanilla de Aduanas Orbitales en el piso 200. Te piden tres fotocopias del permiso de obra por cada satélite que pasa rozando el andamio.'
    },
    {
      id: 'c7',
      tag: 'Capítulo VII',
      title: 'Importación interdimensional',
      icon: '🌀',
      reqText: '1 Portal de Materia o 1B ladrillos',
      check: s => (s.gens && s.gens[9] >= 1) || s.totalBricks >= 1e9,
      text: 'Los proveedores del polígono se quedaron sin arcilla, así que empezaste a traer ladrillos de otro universo. Llegan tibios, perfectamente apilados y con un pequeño sello: «Favor de devolver la paleta.»'
    },
    {
      id: 'c8',
      tag: 'Capítulo VIII',
      title: 'La obra que se firma sola',
      icon: '🕳️',
      reqText: '1 Singularidad Obrera o 300 pisos',
      check: s => (s.gens && s.gens[11] >= 1) || s.floors >= 300,
      text: 'La torre ha aprendido a ponerse sus propios ladrillos antes de que se los pidas. Don Anselmo por fin encontró un expediente sellado bajo tres candados: la cláusula 14-B no fue un descuido. La Torre sostiene algo.'
    },
    {
      id: 'c9',
      tag: 'Epílogo',
      title: 'El primer distrito',
      icon: '🌆',
      reqText: '1.er Distrito (Ciudad)',
      check: s => (s.districts || s.totalDistricts || 0) >= 1,
      text: 'Una sola columna ya no bastaba para aguantar el cielo del barrio. Con el primer Distrito fundado, el Archivo te entrega un nuevo mapa lleno de solares de 4×4 metros… y en cada uno hay una vieja marca de tiza.'
    },
    {
      id: 'c10',
      tag: 'Interludio',
      title: 'Se acabaron los nombres',
      icon: '🗺️',
      reqText: '400 pisos',
      check: s => s.floors >= 400,
      text: 'El Consejo Municipal se quedó sin nombres de barrio en el piso 300 y, desde entonces, numera los niveles a mano. Don Anselmo colgó su casco: el inspector nuevo ni siquiera pregunta ya qué hay ahí arriba.'
    },
    {
      id: 'c11',
      tag: 'Capítulo IX',
      title: 'El archivo desborda',
      icon: '🗃️',
      reqText: '10.ª demolición',
      check: s => s.prestiges >= 10,
      text: 'Marta dejó de archivar los planos por fecha y empezó a archivarlos por número de serie. La décima torre cayó más rápido que las nueve anteriores juntas, y ni ella sabe ya cuál de los planos es el original.'
    },
    {
      id: 'c12',
      tag: 'Capítulo X',
      title: 'La ciudad que no tiene nombre',
      icon: '🏘️',
      reqText: '5 Distritos',
      check: s => (s.totalDistricts || 0) >= 5,
      text: 'Con cinco solares de 4×4 ya en pie, alguien en el Consejo pregunta, por fin, cómo se llama todo esto. Nadie tiene respuesta. En el acta queda anotado, provisional: "la obra de siempre, pero cinco veces".'
    },
    {
      id: 'c13',
      tag: 'Capítulo final',
      title: 'La marca de tiza',
      icon: '✒️',
      reqText: '25 Distritos',
      check: s => (s.totalDistricts || 0) >= 25,
      text: 'En el solar original, bajo veinticinco ciudades de distancia, la marca de tiza sigue ahí: "Aquí se apoyó la primera." Nadie la borró nunca. Resulta que no hacía falta: era, desde el principio, el plano de todo lo demás.'
    }
  ];

  let seen = {};
  let lastUnlockedSig = '';

  function loadSeen() {
    try {
      seen = JSON.parse(localStorage.getItem(STORAGE_KEY) || '{}') || {};
    } catch (_) {
      seen = {};
    }
  }

  function saveSeen() {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(seen));
    } catch (_) {}
  }

  function unlockedChapters() {
    if (typeof S === 'undefined') return [];
    return CHAPTERS.filter(c => {
      try { return !!c.check(S); } catch (_) { return false; }
    });
  }

  function updateBadge(unlocked) {
    const badge = document.getElementById('badge-story');
    if (!badge) return;
    const unread = unlocked.filter(c => !seen[c.id]).length;
    badge.textContent = unread;
    badge.classList.toggle('show', unread > 0);
  }

  function checkUnlocks(notify) {
    const unlocked = unlockedChapters();
    const sig = unlocked.map(c => c.id).join(',');
    if (sig !== lastUnlockedSig) {
      if (notify && lastUnlockedSig !== '') {
        const prev = new Set(lastUnlockedSig.split(',').filter(Boolean));
        unlocked.forEach(c => {
          if (!prev.has(c.id) && typeof toast === 'function') {
            toast(`📖 Nuevo capítulo: ${c.title}`, 'good');
          }
        });
      }
      lastUnlockedSig = sig;
      renderStory();
    }
    updateBadge(unlocked);
  }

  function renderStory() {
    const wrap = document.getElementById('story-list');
    const prog = document.getElementById('story-progress');
    if (!wrap || typeof S === 'undefined') return;

    const unlocked = unlockedChapters();
    const unlockedIds = new Set(unlocked.map(c => c.id));
    if (prog) prog.textContent = `(${unlocked.length}/${CHAPTERS.length} capítulos)`;

    wrap.innerHTML = CHAPTERS.map(c => {
      const open = unlockedIds.has(c.id);
      if (!open) {
        return `<article class="story-card locked">
          <div class="story-head">
            <span class="story-icon">🔒</span>
            <div>
              <div class="story-tag">${c.tag}</div>
              <div class="story-title">Capítulo bloqueado</div>
            </div>
            <span class="story-req">${c.reqText}</span>
          </div>
        </article>`;
      }
      const isNew = !seen[c.id];
      return `<article class="story-card${isNew ? ' unread' : ''}">
        <div class="story-head">
          <span class="story-icon">${c.icon}</span>
          <div>
            <div class="story-tag">${c.tag}${isNew ? ' · Nuevo' : ''}</div>
            <div class="story-title">${c.title}</div>
          </div>
          <span class="story-req">${c.reqText}</span>
        </div>
        <p class="story-body">${c.text}</p>
      </article>`;
    }).join('');
  }

  function markAllRead() {
    const unlocked = unlockedChapters();
    let changed = false;
    unlocked.forEach(c => {
      if (!seen[c.id]) {
        seen[c.id] = true;
        changed = true;
      }
    });
    if (changed) {
      saveSeen();
      updateBadge(unlocked);
      renderStory();
    }
  }

  function initStory() {
    loadSeen();
    checkUnlocks(false);
    setInterval(() => checkUnlocks(true), 1200);

    const tabs = document.getElementById('tabs');
    if (tabs) {
      tabs.addEventListener('click', e => {
        const btn = e.target.closest('[data-tab]');
        if (!btn) return;
        if (btn.dataset.tab === 'story') {
          setTimeout(() => {
            renderStory();
            markAllRead();
          }, 0);
        }
      });
    }
  }

  window.StoryFeature = {
    CHAPTERS,
    renderStory,
    checkUnlocks: () => checkUnlocks(true),
    getUnlockedCount: () => unlockedChapters().length
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initStory);
  } else {
    initStory();
  }
})();
