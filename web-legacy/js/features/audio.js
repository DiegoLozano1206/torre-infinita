/* ============================================================
   features/audio.js — efectos de sonido y música ambiente (Web Audio)
   Autocontenido: no requiere archivos externos ni modifica game.js/main.js.
   ============================================================ */

(function () {
  const KEY_SFX = 'torre_infinita_sfx';
  const KEY_MUSIC = 'torre_infinita_music';
  const KEY_VOL = 'torre_infinita_volume';

  let ctx = null;
  let masterGain = null;
  let musicGain = null;
  let musicTimer = null;
  let chordIdx = 0;

  let sfxEnabled = true;
  let musicEnabled = false;
  let volume = 0.35;

  const last = {
    floors: -1,
    achs: -1,
    prestiges: -1,
    cities: -1,
    gens: -1,
    upgrades: -1,
    planos: -1
  };

  function loadPrefs() {
    try {
      const s = localStorage.getItem(KEY_SFX);
      const m = localStorage.getItem(KEY_MUSIC);
      const v = localStorage.getItem(KEY_VOL);
      sfxEnabled = s === null ? true : s === '1';
      musicEnabled = m === '1';
      if (v !== null) {
        const n = parseFloat(v);
        if (!Number.isNaN(n)) volume = Math.max(0, Math.min(1, n));
      }
    } catch (_) {}
  }

  function savePrefs() {
    try {
      localStorage.setItem(KEY_SFX, sfxEnabled ? '1' : '0');
      localStorage.setItem(KEY_MUSIC, musicEnabled ? '1' : '0');
      localStorage.setItem(KEY_VOL, String(volume));
    } catch (_) {}
  }

  function ensureCtx() {
    if (!ctx) {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return null;
      ctx = new AC();
      masterGain = ctx.createGain();
      masterGain.gain.value = volume;
      masterGain.connect(ctx.destination);

      musicGain = ctx.createGain();
      musicGain.gain.value = 0.16;
      musicGain.connect(masterGain);
    }
    if (ctx.state === 'suspended') {
      ctx.resume().catch(() => {});
    }
    return ctx;
  }

  function tone(freq, opts) {
    if (!sfxEnabled) return;
    const ac = ensureCtx();
    if (!ac) return;
    opts = opts || {};
    const now = ac.currentTime + (opts.delay || 0);
    const dur = opts.dur || 0.1;
    const osc = ac.createOscillator();
    const g = ac.createGain();
    osc.type = opts.type || 'triangle';
    osc.frequency.setValueAtTime(freq, now);
    if (opts.toFreq) {
      osc.frequency.exponentialRampToValueAtTime(Math.max(20, opts.toFreq), now + dur);
    }
    const peak = opts.gain || 0.22;
    g.gain.setValueAtTime(0.0001, now);
    g.gain.linearRampToValueAtTime(peak, now + (opts.attack || 0.008));
    g.gain.exponentialRampToValueAtTime(0.0001, now + dur);
    osc.connect(g);
    g.connect(masterGain);
    osc.start(now);
    osc.stop(now + dur + 0.02);
  }

  function playClick() {
    const jitter = 0.92 + Math.random() * 0.18;
    tone(190 * jitter, { toFreq: 95 * jitter, dur: 0.065, type: 'triangle', gain: 0.18 });
  }

  function playBuy() {
    tone(523.25, { dur: 0.09, type: 'sine', gain: 0.18 });
    tone(659.25, { dur: 0.12, delay: 0.045, type: 'sine', gain: 0.16 });
  }

  function playFloor() {
    [392.0, 493.88, 587.33, 783.99].forEach((f, i) => {
      tone(f, { dur: 0.16, delay: i * 0.04, type: 'triangle', gain: 0.15 });
    });
  }

  function playAchievement() {
    [523.25, 659.25, 783.99, 1046.5].forEach((f, i) => {
      tone(f, { dur: 0.26, delay: i * 0.075, type: 'sine', gain: 0.18 });
    });
  }

  function playPrestige() {
    tone(140, { toFreq: 48, dur: 0.55, type: 'sawtooth', gain: 0.18 });
    [220, 330, 440, 660].forEach((f, i) => {
      tone(f, { dur: 0.45, delay: 0.12 + i * 0.08, type: 'sine', gain: 0.14 });
    });
  }

  function playEventSpawn() {
    tone(880, { dur: 0.18, type: 'sine', gain: 0.16 });
    tone(1174.66, { dur: 0.28, delay: 0.09, type: 'sine', gain: 0.14 });
  }

  function playEventClaim() {
    [587.33, 783.99, 987.77, 1318.51].forEach((f, i) => {
      tone(f, { dur: 0.2, delay: i * 0.055, type: 'triangle', gain: 0.17 });
    });
  }

  /* ---------- Música ambiente (acordes pentatónicos suaves) ---------- */

  const CHORDS = [
    [196.0, 246.94, 293.66, 392.0], // G
    [164.81, 246.94, 293.66, 329.63], // Em7
    [130.81, 196.0, 246.94, 329.63], // Cmaj7
    [146.83, 220.0, 293.66, 369.99]  // D
  ];

  function playChord() {
    if (!musicEnabled) return;
    const ac = ensureCtx();
    if (!ac || ac.state !== 'running') return;
    const notes = CHORDS[chordIdx % CHORDS.length];
    chordIdx++;
    const now = ac.currentTime;
    const dur = 6.2;

    notes.forEach(freq => {
      const osc = ac.createOscillator();
      const filter = ac.createBiquadFilter();
      const g = ac.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(freq, now);
      filter.type = 'lowpass';
      filter.frequency.value = 650;
      g.gain.setValueAtTime(0.0001, now);
      g.gain.linearRampToValueAtTime(0.09, now + 1.8);
      g.gain.linearRampToValueAtTime(0.0001, now + dur);
      osc.connect(filter);
      filter.connect(g);
      g.connect(musicGain);
      osc.start(now);
      osc.stop(now + dur + 0.1);
    });
  }

  function startMusic() {
    stopMusic();
    if (!musicEnabled) return;
    ensureCtx();
    playChord();
    musicTimer = setInterval(playChord, 5400);
  }

  function stopMusic() {
    if (musicTimer) {
      clearInterval(musicTimer);
      musicTimer = null;
    }
  }

  /* ---------- Observador de cambios del juego ---------- */

  function snapshot() {
    if (typeof S === 'undefined') return null;
    return {
      floors: S.floors || 0,
      achs: typeof achCount === 'function' ? achCount() : Object.keys(S.achievements || {}).length,
      prestiges: S.prestiges || 0,
      cities: S.cityFoundings || 0,
      gens: Array.isArray(S.gens) ? S.gens.reduce((a, b) => a + b, 0) : 0,
      upgrades: Object.keys(S.upgrades || {}).length,
      planos: Object.values(S.planoLevels || {}).reduce((a, b) => a + b, 0)
    };
  }

  function pollState() {
    const cur = snapshot();
    if (!cur) return;
    if (last.floors < 0) {
      Object.assign(last, cur);
      return;
    }
    if (cur.cities > last.cities) {
      playPrestige();
      [523.25, 659.25, 783.99, 1046.5, 1318.51].forEach((f, i) => {
        tone(f, { dur: 0.4, delay: 0.28 + i * 0.08, type: 'triangle', gain: 0.16 });
      });
    } else if (cur.prestiges > last.prestiges) {
      playPrestige();
    } else if (cur.achs > last.achs) {
      playAchievement();
    } else if (cur.floors > last.floors) {
      playFloor();
    } else if (cur.upgrades > last.upgrades || cur.planos > last.planos || cur.gens > last.gens) {
      playBuy();
    }
    Object.assign(last, cur);
  }

  function bindUI() {
    const sfxEl = document.getElementById('toggle-sfx');
    const musEl = document.getElementById('toggle-music');
    const volEl = document.getElementById('audio-volume');

    if (sfxEl) {
      sfxEl.checked = sfxEnabled;
      sfxEl.addEventListener('change', e => {
        sfxEnabled = e.target.checked;
        savePrefs();
        if (sfxEnabled) playBuy();
      });
    }
    if (musEl) {
      musEl.checked = musicEnabled;
      musEl.addEventListener('change', e => {
        musicEnabled = e.target.checked;
        savePrefs();
        if (musicEnabled) startMusic();
        else stopMusic();
      });
    }
    if (volEl) {
      volEl.value = String(Math.round(volume * 100));
      volEl.addEventListener('input', e => {
        volume = Math.max(0, Math.min(1, Number(e.target.value) / 100));
        if (masterGain) masterGain.gain.value = volume;
        savePrefs();
      });
    }

    const clickBtn = document.getElementById('click-btn');
    if (clickBtn) {
      clickBtn.addEventListener('click', () => playClick());
    }

    document.addEventListener('keydown', e => {
      if (e.code !== 'Space') return;
      const backdrop = document.getElementById('modal-backdrop');
      if (backdrop && !backdrop.hidden) return;
      const tag = document.activeElement && document.activeElement.tagName;
      if (tag === 'TEXTAREA' || tag === 'INPUT') return;
      playClick();
    });

    document.addEventListener('torre:event-spawn', () => playEventSpawn());
    document.addEventListener('torre:event-claim', () => playEventClaim());

    // Desbloquea AudioContext y arranca música si estaba activada
    document.addEventListener('pointerdown', () => {
      ensureCtx();
      if (musicEnabled && !musicTimer) startMusic();
    }, { once: true });
  }

  function initAudio() {
    loadPrefs();
    bindUI();
    pollState();
    setInterval(pollState, 160);
  }

  window.AudioFeature = {
    playClick,
    playBuy,
    playFloor,
    playAchievement,
    playPrestige,
    playEventSpawn,
    playEventClaim,
    setSfx: v => { sfxEnabled = !!v; savePrefs(); },
    setMusic: v => { musicEnabled = !!v; savePrefs(); if (musicEnabled) startMusic(); else stopMusic(); },
    setVolume: v => { volume = Math.max(0, Math.min(1, v)); if (masterGain) masterGain.gain.value = volume; savePrefs(); }
  };

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', initAudio);
  } else {
    initAudio();
  }
})();
