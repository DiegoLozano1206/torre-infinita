#!/usr/bin/env node
/* ============================================================
   tools/balance-check.js
   ------------------------------------------------------------
   Simulador de partidas para revisar el balance de Torre Infinita
   sin abrir el navegador. Sin dependencias (solo Node + vm).

   Uso:
     node tools/balance-check.js            progresión normal
     node tools/balance-check.js --verbose   además, una sim corta con
                                              compras detalladas

   Qué hace: carga format.js/data.js/state.js/game.js en un sandbox
   (vm), juega una IA simple (compra lo más rentable disponible: la
   mejora más barata que pueda pagar, luego el generador con mejor
   ladrillos-por-coste, luego pisos) durante distintos horizontes de
   tiempo, y en varias "vidas" de prestigio, para mostrar cómo
   evoluciona pisos/producción/multiplicador/planos.

   No es un test de aserciones estricto (el balance es una decisión de
   diseño, no un invariante fijo), pero sí falla con código de salida 1
   si detecta algo roto: números negativos/NaN/Infinito, o que el
   prestigio deje de rendir más en vidas sucesivas (señal de que una
   fórmula se estancó).
   ============================================================ */

const fs = require('fs');
const path = require('path');
const vm = require('vm');

const ROOT = path.join(__dirname, '..');
const FILES = ['js/format.js', 'js/data.js', 'js/state.js', 'js/game.js'];

function loadSandbox() {
  const sandbox = {
    console,
    Math, Date, JSON, Object, Array, Number, String, Boolean, isFinite, isNaN,
    performance: { now: () => Date.now() },
    toast: () => {},                 // ui.js se encarga de esto normalmente
    localStorage: null               // state.js solo lo usa dentro de try/catch
  };
  vm.createContext(sandbox);
  FILES.forEach(rel => {
    let src = fs.readFileSync(path.join(ROOT, rel), 'utf8');
    // `const`/`let` de nivel superior no quedan como propiedades del objeto
    // global en un script clásico (ni en un navegador ni aquí) — solo `var`
    // y las funciones declaradas sí. Los convertimos para poder leerlos
    // desde fuera (sb.GENERATORS, sb.CONF, ...) sin tocar el comportamiento:
    // dentro de estos archivos nunca dependen de ser de verdad de bloque.
    src = src.replace(/^(const|let) /gm, 'var ');
    vm.runInContext(src, sandbox, { filename: rel });
  });
  return sandbox;
}

/** Juega `seconds` segundos con una IA simple de "compra lo más rentable".
 *  `initTotalPlanos` simula empezar la vida con planos ya ganados antes
 *  (afecta a planoMult() desde el primer instante, no solo en el display). */
function simulate(sb, seconds, clicksPerSecond, initTotalPlanos) {
  sb.S = sb.defaultState();
  if (initTotalPlanos) sb.S.totalPlanos = initTotalPlanos;
  const dt = 0.25;
  let t = 0;

  while (t < seconds) {
    sb.addBricks(sb.getProduction() * dt);
    for (let c = 0; c < clicksPerSecond * dt; c++) sb.doClick();

    let acted = true;
    while (acted) {
      acted = false;

      for (const u of sb.availableUpgrades()) {
        if (u.cost <= sb.S.bricks * 0.5) { sb.buyUpgrade(u.id); acted = true; }
      }

      let best = -1, bestRatio = Infinity;
      for (let i = 0; i < sb.GENERATORS.length; i++) {
        if (!sb.isGenVisible(i)) continue;
        const cost = sb.genCost(i, 1);
        if (cost > sb.S.bricks * 0.5) continue;
        const ratio = cost / (sb.GENERATORS[i].prod * Math.pow(2, sb.S.genLevels[i]));
        if (ratio < bestRatio) { bestRatio = ratio; best = i; }
      }
      if (best >= 0) { sb.buyGenerator(best, 1); acted = true; }

      if (sb.floorCost(1) <= sb.S.bricks * 0.35) { sb.buyFloors(1); acted = true; }
    }

    sb.checkAchievements();
    t += dt;
  }
  return sb.S;
}

function checkFinite(label, value) {
  if (!isFinite(value) || isNaN(value) || value < 0) {
    throw new Error(`${label} = ${value} (debería ser un número finito >= 0)`);
  }
}

function run(verbose) {
  const sb = loadSandbox();
  let problems = [];

  console.log('=== Progresión en una sola vida (0 planos) ===');
  const horizons = [60, 300, 600, 1200, 1800, 3600, 7200];
  horizons.forEach(s => {
    const S = simulate(sb, s, 2);
    sb.S = S;
    const prod = sb.getProduction();
    const mult = sb.globalMult();
    checkFinite(`producción a t=${s}s`, prod);
    checkFinite(`multiplicador a t=${s}s`, mult);
    console.log(
      `t=${sb.fmtTime(s).padEnd(8)} pisos=${String(S.floors).padStart(4)}  ` +
      `bps=${sb.fmt(prod).padStart(9)}  mult=${sb.fmt(mult).padStart(9)}  ` +
      `logros=${sb.achCount()}  planos@reset=${sb.planosOnReset()}`
    );
  });

  console.log('\n=== Ganancia de planos a través de varias demoliciones (20 min por vida) ===');
  const LIFE_SECONDS = 1200;   // suficiente para superar los 25 pisos mínimos de CONF.prestigeMinFloors
  let planos = 0;
  let prevGain = -1;
  for (let life = 0; life < 6; life++) {
    const S = simulate(sb, LIFE_SECONDS, 2, planos);
    sb.S = S;
    const gain = sb.planosOnReset();
    checkFinite(`planos ganados en vida ${life}`, gain);
    console.log(
      `vida ${life}  planos previos=${String(planos).padStart(6)}  ` +
      `pisos=${String(S.floors).padStart(4)}  mult=${sb.fmt(sb.globalMult()).padStart(9)}  ` +
      `gana=${gain}`
    );
    if (life >= 2 && gain < prevGain) {
      problems.push(`La ganancia de planos bajó entre vidas (vida ${life - 1}: ${prevGain} -> vida ${life}: ${gain}). ` +
        'Revisar prestigeExp/prestigeDiv en CONF: cada demolición debería rendir igual o más que la anterior.');
    }
    prevGain = gain;
    planos += gain;
  }

  console.log('\n=== Distritos a través de varias fundaciones de ciudad (meta-prestigio) ===');
  // No simulamos el juego completo acá (fundar exige totalPlanos altísimos,
  // fuera del alcance de una sim de minutos): fijamos totalPlanos directo y
  // probamos la cadena fundar -> gastar en el taller de distritos -> fundar
  // de nuevo, igual que haría un jugador en partidas muy largas.
  sb.S = sb.defaultState();
  let totalPlanosForCity = 2000;
  let prevDistrictGain = -1;
  for (let city = 0; city < 5; city++) {
    sb.S.totalPlanos = totalPlanosForCity;
    const gain = sb.districtsOnFound();
    checkFinite(`distritos ganados al fundar #${city}`, gain);
    sb.doFoundCity();
    checkFinite(`cityMult tras fundar #${city}`, sb.cityMult());
    checkFinite(`avenidaMult tras fundar #${city}`, sb.avenidaMult());

    // Gasta todo lo que se pueda en el taller de distritos antes de la próxima fundación
    let bought = true;
    while (bought) {
      bought = false;
      for (const def of sb.DISTRICT_UPGRADES) {
        if (!sb.isDistrictMaxed(def) && sb.districtCost(def) <= sb.S.districts) {
          sb.buyDistrictUpgrade(def.id); bought = true;
        }
      }
    }

    console.log(
      `ciudad ${city}  totalPlanos=${String(totalPlanosForCity).padStart(6)}  ` +
      `gana=${String(gain).padStart(4)} distritos  totalDistricts=${String(sb.S.totalDistricts).padStart(5)}  ` +
      `cityMult=${sb.fmt(sb.cityMult())}  avenidaMult=${sb.fmt(sb.avenidaMult())}`
    );
    if (city >= 1 && gain < prevDistrictGain) {
      problems.push(`Los distritos ganados bajaron entre fundaciones (ciudad ${city - 1}: ${prevDistrictGain} -> ciudad ${city}: ${gain}). ` +
        'Revisar cityExp/cityDiv en CONF.');
    }
    prevDistrictGain = gain;
    totalPlanosForCity *= 4;   // cada "era" siguiente acumula bastantes más planos
  }
  if (sb.S.districts < 0 || sb.S.totalDistricts < 0) {
    problems.push('S.districts o S.totalDistricts quedaron negativos tras fundar ciudades.');
  }

  console.log('\n=== Formateo de números (bordes de escala) ===');
  const samples = [0, 0.5, 9.456, 999, 999.6, 999988, 1e6, 1e9, 1e15, 1e21, 1e33, 1e100, Infinity, NaN];
  samples.forEach(n => console.log(`  ${String(n).padEnd(12)} -> ${sb.fmt(n)}`));

  if (verbose) {
    console.log('\n=== Sim corta con detalle de compras (60s) ===');
    sb.S = sb.defaultState();
    for (let t = 0; t < 60; t += 1) {
      sb.addBricks(sb.getProduction());
      sb.doClick();
      sb.GENERATORS.forEach((g, i) => {
        if (sb.isGenVisible(i) && sb.genCost(i, 1) <= sb.S.bricks) {
          if (sb.buyGenerator(i, 1)) console.log(`  t=${t}s compra ${g.name} (#${sb.S.gens[i]})`);
        }
      });
    }
  }

  console.log('\n' + (problems.length
    ? '✗ Problemas de balance detectados:\n  - ' + problems.join('\n  - ')
    : '✓ Balance razonable: la producción y los planos crecen de forma consistente.'));

  return problems;
}

if (require.main === module) {
  const verbose = process.argv.includes('--verbose');
  let problems;
  try {
    problems = run(verbose);
  } catch (e) {
    console.error('✗ Fallo al simular:', e.message);
    process.exit(1);
  }
  process.exit(problems.length ? 1 : 0);
}

module.exports = { loadSandbox, simulate };
