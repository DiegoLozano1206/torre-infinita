/* ============================================================
   data.js — definición estática del contenido del juego
   ============================================================ */

/* ---------- Constantes de balance ---------- */

const CONF = {
  genGrowth:        1.15,   // crecimiento de coste de constructores
  floorBaseCost:    100,    // coste del primer piso
  floorGrowth:      1.13,   // crecimiento de coste por piso
  floorLinearBonus: 0.05,   // +5% producción por piso (aditivo)
  floorExpBonus:    1.006,  // y además ×1.006 por piso (compuesto)
  milestoneEvery:   10,     // un hito cada N pisos
  milestoneMult:    1.2,    // multiplicador por hito
  planoBonus:       0.10,   // +10% producción por plano total ganado
  prestigeMinFloors: 25,    // pisos mínimos para demoler
  prestigeDiv:      1e4,    // planos = (ladrillos de la obra / div) ^ exp
  prestigeExp:      0.15,
  achBonus:         0.02,   // +2% por logro
  clickFromBps:     0.03,   // el clic también da 3% de la producción/s
  offlineBaseHours: 4,      // horas de progreso offline base
  offlineRate:      0.75,   // eficiencia del progreso offline

  // --- Meta-prestigio "Ciudad" (M3): una capa por encima de los planos.
  // Fundar un distrito resetea bricks/gens/floors/upgrades/planos/totalPlanos
  // (como una demolición, pero un piso más arriba) a cambio de un
  // multiplicador permanente y mucho más fuerte que planoMult.
  cityMinPlanos:   500,   // totalPlanos mínimos para poder fundar
  cityDiv:         100,   // distritos = floor((totalPlanos / div) ^ exp)
  cityExp:         0.5,
  cityMult:        1.5    // ×1.5 producción por distrito total (compuesto)
};

/* ---------- Constructores (generadores de ladrillos) ---------- */

const GENERATORS = [
  { id: 'peon',       name: 'Peón',                  icon: '🧍', cost: 12,      prod: 0.15,     desc: 'Carga ladrillos a mano. Despacio, pero empieza por algo.' },
  { id: 'albanil',    name: 'Albañil',               icon: '🧱', cost: 100,     prod: 1,        desc: 'Sabe lo que hace. Pone hileras rectas.' },
  { id: 'carretilla', name: 'Carretilla Motorizada', icon: '🛒', cost: 1.1e3,   prod: 8,        desc: 'Mueve media tonelada por viaje.' },
  { id: 'hormigon',   name: 'Hormigonera',           icon: '🚚', cost: 1.2e4,   prod: 47,       desc: 'Masa continua de material fresco.' },
  { id: 'grua',       name: 'Grúa Torre',            icon: '🏗️', cost: 1.3e5,   prod: 260,      desc: 'Lo sube todo a cualquier altura.' },
  { id: 'andamio',    name: 'Andamio Autónomo',      icon: '🪜', cost: 1.4e6,   prod: 1400,     desc: 'Se monta solo mientras duermes.' },
  { id: 'fabrica',    name: 'Fábrica de Ladrillos',  icon: '🏭', cost: 2e7,     prod: 7800,     desc: 'Produce material en vez de comprarlo.' },
  { id: 'impresora',  name: 'Impresora 3D Colosal',  icon: '🖨️', cost: 3.3e8,   prod: 44000,    desc: 'Extruye plantas enteras en una pasada.' },
  { id: 'nano',       name: 'Nanoensamblador',       icon: '⚛️', cost: 5.1e9,   prod: 260000,   desc: 'Construye átomo a átomo, muy rápido.' },
  { id: 'portal',     name: 'Portal de Materia',     icon: '🌀', cost: 7.5e10,  prod: 1.6e6,    desc: 'Importa ladrillos de otra dimensión.' },
  { id: 'forja',      name: 'Forja Estelar',         icon: '⭐', cost: 1e12,    prod: 1e7,      desc: 'Fundes una estrella pequeña. Rinde.' },
  { id: 'singular',   name: 'Singularidad Obrera',   icon: '🕳️', cost: 1.4e13,  prod: 6.5e7,    desc: 'La obra se construye a sí misma.' }
];

/* ---------- Mejoras compradas con ladrillos ---------- */
/* Se generan automáticamente: cada constructor tiene niveles que lo duplican. */

const UPGRADE_TIERS = [
  { req: 10,  mult: 10,      label: 'I' },
  { req: 25,  mult: 120,     label: 'II' },
  { req: 50,  mult: 1200,    label: 'III' },
  { req: 100, mult: 2e4,     label: 'IV' },
  { req: 175, mult: 5e5,     label: 'V' },
  { req: 250, mult: 2e7,     label: 'VI' }
];

const UPGRADES = [];

GENERATORS.forEach((gen, gi) => {
  UPGRADE_TIERS.forEach((tier, ti) => {
    UPGRADES.push({
      id: `${gen.id}_${ti}`,
      name: `${gen.name} ${tier.label}`,
      icon: gen.icon,
      desc: `Duplica la producción de ${gen.name}.`,
      cost: gen.cost * tier.mult,
      kind: 'gen',
      target: gi,
      unlock: S => S.gens[gi] >= tier.req
    });
  });
});

/* Mejoras globales de clic y producción */
const GLOBAL_UPGRADES = [
  { id: 'g_guantes',  name: 'Guantes reforzados',   icon: '🧤', desc: 'Duplica los ladrillos por clic.',            cost: 500,    kind: 'click', value: 2,    unlock: S => S.clicks >= 15 },
  { id: 'g_maza',     name: 'Maza de obra',         icon: '🔨', desc: 'Duplica los ladrillos por clic.',            cost: 5e4,    kind: 'click', value: 2,    unlock: S => S.clicks >= 60 },
  { id: 'g_exo',      name: 'Exoesqueleto',         icon: '🦾', desc: 'Multiplica ×5 los ladrillos por clic.',      cost: 1e7,    kind: 'click', value: 5,    unlock: S => S.clicks >= 150 },
  { id: 'g_cafe',     name: 'Café de obra',         icon: '☕', desc: '+10% de producción global.',                 cost: 2e3,    kind: 'all',   value: 1.1,  unlock: S => S.totalBricks >= 1e3 },
  { id: 'g_radio',    name: 'Radio en la obra',     icon: '📻', desc: '+15% de producción global.',                 cost: 1e5,    kind: 'all',   value: 1.15, unlock: S => S.totalBricks >= 5e4 },
  { id: 'g_seguro',   name: 'Seguro de obra',       icon: '📋', desc: '+25% de producción global.',                 cost: 5e6,    kind: 'all',   value: 1.25, unlock: S => S.totalBricks >= 2e6 },
  { id: 'g_sindicato',name: 'Convenio colectivo',   icon: '🤝', desc: '+50% de producción global.',                 cost: 8e8,    kind: 'all',   value: 1.5,  unlock: S => S.totalBricks >= 3e8 },
  { id: 'g_drones',   name: 'Enjambre de drones',   icon: '🛸', desc: 'Duplica la producción global.',              cost: 4e10,   kind: 'all',   value: 2,    unlock: S => S.totalBricks >= 2e10 },
  { id: 'g_ia',       name: 'IA de planificación',  icon: '🧠', desc: 'Multiplica ×3 la producción global.',        cost: 9e12,   kind: 'all',   value: 3,    unlock: S => S.totalBricks >= 5e12 },
  { id: 'g_ascensor', name: 'Ascensor expreso',     icon: '🛗', desc: '+1% de producción por cada piso construido.',cost: 2e6,    kind: 'floor', value: 0.01, unlock: S => S.floors >= 15 },
  { id: 'g_mirador',  name: 'Mirador panorámico',   icon: '🔭', desc: '+1% de producción por cada piso construido.',cost: 5e9,    kind: 'floor', value: 0.01, unlock: S => S.floors >= 60 },
  { id: 'g_satelite', name: 'Antena satelital',     icon: '📡', desc: '+2% de producción por cada piso construido.',cost: 3e13,   kind: 'floor', value: 0.02, unlock: S => S.floors >= 120 }
];

GLOBAL_UPGRADES.forEach(u => UPGRADES.push(u));

/* ---------- Mejoras compradas con planos (permanentes) ---------- */

const PLANO_UPGRADES = [
  {
    id: 'cimientos', name: 'Cimientos de acero', icon: '🏛️',
    desc: 'Multiplica ×1.5 toda la producción por nivel.',
    cost: lvl => 2 * Math.pow(1.8, lvl), max: Infinity,
    effect: lvl => `×${fmt(Math.pow(1.5, lvl))} producción`
  },
  {
    id: 'martillo', name: 'Martillo neumático', icon: '🔧',
    desc: 'Multiplica ×2 los ladrillos por clic por nivel.',
    cost: lvl => 1 * Math.pow(1.7, lvl), max: Infinity,
    effect: lvl => `×${fmt(Math.pow(2, lvl))} por clic`
  },
  {
    id: 'modular', name: 'Andamiaje modular', icon: '🧩',
    desc: 'Los pisos cuestan un 3% menos por nivel.',
    cost: lvl => 5 * Math.pow(2.1, lvl), max: 25,
    effect: lvl => `−${((1 - Math.pow(0.97, lvl)) * 100).toFixed(1)}% coste de pisos`
  },
  {
    id: 'logistica', name: 'Logística de obra', icon: '📦',
    desc: 'Los constructores cuestan un 2% menos por nivel.',
    cost: lvl => 8 * Math.pow(2.4, lvl), max: 20,
    effect: lvl => `−${((1 - Math.pow(0.98, lvl)) * 100).toFixed(1)}% coste de constructores`
  },
  {
    id: 'herencia', name: 'Herencia de la obra', icon: '💰',
    desc: 'Empiezas cada demolición con más ladrillos (×25 por nivel).',
    cost: lvl => 3 * Math.pow(2.6, lvl), max: 15,
    effect: lvl => lvl === 0 ? 'Sin ladrillos iniciales' : `Empiezas con ${fmt(1000 * Math.pow(25, lvl - 1))} ladrillos`
  },
  {
    id: 'turno', name: 'Turno nocturno', icon: '🌙',
    desc: '+2 horas de progreso sin conexión por nivel.',
    cost: lvl => 4 * Math.pow(2, lvl), max: 10,
    effect: lvl => `${CONF.offlineBaseHours + lvl * 2} h de progreso offline`
  },
  {
    id: 'compuesto', name: 'Prestigio compuesto', icon: '📈',
    desc: 'Ganas un 15% más de planos al demoler, por nivel.',
    cost: lvl => 10 * Math.pow(3, lvl), max: 20,
    effect: lvl => `×${Math.pow(1.15, lvl).toFixed(2)} planos ganados`
  },
  {
    id: 'capataz', name: 'Capataz automático', icon: '👷',
    desc: 'Compra constructores por ti de forma automática.',
    cost: () => 30, max: 1,
    effect: lvl => lvl ? 'Activo (se controla en ⚙)' : 'Inactivo'
  },
  {
    id: 'arquitecto', name: 'Arquitecto automático', icon: '📐',
    desc: 'Construye pisos por ti de forma automática.',
    cost: () => 80, max: 1,
    effect: lvl => lvl ? 'Activo (se controla en ⚙)' : 'Inactivo'
  }
];

/* ---------- Mejoras compradas con distritos (meta-prestigio "Ciudad") ----------
 * Un nivel por encima del taller de planos: se compran con `S.districts`,
 * requieren `districtLvl(id)` / `districtCost(def)` / `isDistrictMaxed(def)`
 * en game.js (mismo patrón que PLANO_UPGRADES + planoLvl/planoCost). */

const DISTRICT_UPGRADES = [
  {
    id: 'avenida', name: 'Avenida principal', icon: '🛣️',
    desc: 'Multiplica ×1.4 toda la producción por nivel.',
    cost: lvl => 5 * Math.pow(1.9, lvl), max: Infinity,
    effect: lvl => `×${fmt(Math.pow(1.4, lvl))} producción`
  },
  {
    id: 'banco', name: 'Banco municipal', icon: '🏦',
    desc: 'Los pisos cuestan un 4% menos por nivel (se suma al Andamiaje modular).',
    cost: lvl => 8 * Math.pow(2.2, lvl), max: 15,
    effect: lvl => `−${((1 - Math.pow(0.96, lvl)) * 100).toFixed(1)}% coste de pisos`
  },
  {
    id: 'gremio', name: 'Gremio de constructores', icon: '⚒️',
    desc: 'Los constructores cuestan un 3% menos por nivel (se suma a Logística de obra).',
    cost: lvl => 8 * Math.pow(2.2, lvl), max: 15,
    effect: lvl => `−${((1 - Math.pow(0.97, lvl)) * 100).toFixed(1)}% coste de constructores`
  },
  {
    id: 'archivo', name: 'Archivo municipal', icon: '🗄️',
    desc: 'Al fundar el próximo distrito, conservas un 20% de los niveles del taller de planos por nivel (100% con nivel 5).',
    cost: lvl => 20 * Math.pow(3, lvl), max: 5,
    effect: lvl => lvl === 0 ? 'No se conserva nada' : `Se conserva ${lvl * 20}% del taller de planos`
  },
  {
    id: 'consejo', name: 'Consejo automático', icon: '🏛️',
    desc: 'Compra mejoras del taller de planos por ti de forma automática.',
    cost: () => 50, max: 1,
    effect: lvl => lvl ? 'Activo (se controla en ⚙)' : 'Inactivo'
  }
];

/* ---------- Nombres temáticos de distrito ----------
 * Uno por cada vez que se funda una ciudad (S.cityFoundings), en orden,
 * cíclico si se funda más veces de las que hay nombres. Pedido abierto en
 * HISTORIA.md ("Ideas para expandir"): usados en el toast de doFoundCity()
 * en game.js. Mismo tono que la Crónica (js/features/story.js). */

const DISTRICT_NAMES = [
  'Distrito de la Tiza',
  'Distrito de las Facturas Viejas',
  'Distrito de Don Anselmo',
  'Distrito del Archivo',
  'Distrito de la Cuadrilla',
  'Distrito de las Aduanas Orbitales',
  'Distrito de la Cláusula 14-B',
  'Distrito del Pie de Página',
  'Distrito del Solar de 4×4',
  'Distrito de la Letra que Aún No Nace'
];

/* ---------- Nombres de hitos (cada 10 pisos) ---------- */

const MILESTONE_NAMES = [
  ['Cimentación',        '🪨'], ['Planta baja',        '🚪'], ['Primer mirador',     '🪟'],
  ['Zona residencial',   '🛏️'], ['Oficinas',           '💼'], ['Centro comercial',   '🛍️'],
  ['Jardín colgante',    '🌿'], ['Piscina en altura',  '🏊'], ['Nivel de las nubes', '☁️'],
  ['Helipuerto',         '🚁'], ['Observatorio',       '🔭'], ['Estación de radio',  '📡'],
  ['Hotel de lujo',      '🛎️'], ['Sobre la tormenta',  '⛈️'], ['Estratosfera',       '🎈'],
  ['Puerto de drones',   '🛸'], ['Laboratorio',        '🧪'], ['Mesosfera',          '❄️'],
  ['Termosfera',         '🔥'], ['Órbita baja',        '🛰️'], ['Ascensor espacial',  '🛗'],
  ['Astillero orbital',  '🚀'], ['Anillo exterior',    '💍'], ['Hacia la Luna',      '🌙'],
  ['Base lunar',         '🌕'], ['Cinturón',           '☄️'], ['Rumbo a Marte',      '🔴'],
  ['Más allá',           '🪐'], ['Borde del sistema',  '🌌'], ['Infinito',           '♾️']
];

/* ---------- Logros ---------- */

const ACHIEVEMENTS = [
  { id: 'a1',  icon: '🧱', name: 'Primer ladrillo',   desc: 'Consigue 1 ladrillo',          check: S => S.totalBricks >= 1 },
  { id: 'a2',  icon: '📦', name: 'Mil y pico',        desc: '1.000 ladrillos totales',      check: S => S.totalBricks >= 1e3 },
  { id: 'a3',  icon: '🏚️', name: 'Pequeña obra',      desc: '1M de ladrillos totales',      check: S => S.totalBricks >= 1e6 },
  { id: 'a4',  icon: '🏢', name: 'Constructora',      desc: '1B de ladrillos totales',      check: S => S.totalBricks >= 1e9 },
  { id: 'a5',  icon: '🏙️', name: 'Imperio',           desc: '1T de ladrillos totales',      check: S => S.totalBricks >= 1e12 },
  { id: 'a6',  icon: '🌐', name: 'Monopolio',         desc: '1Qa de ladrillos totales',     check: S => S.totalBricks >= 1e15 },
  { id: 'a7',  icon: '💫', name: 'Absurdo',           desc: '1Sx de ladrillos totales',     check: S => S.totalBricks >= 1e21 },

  { id: 'b1',  icon: '1️⃣', name: 'Planta uno',        desc: 'Construye 1 piso',             check: S => S.floors >= 1 },
  { id: 'b2',  icon: '🔟', name: 'Dos cifras',        desc: 'Construye 10 pisos',           check: S => S.floors >= 10 },
  { id: 'b3',  icon: '🏨', name: 'Rascacielos',       desc: 'Construye 50 pisos',           check: S => S.floors >= 50 },
  { id: 'b4',  icon: '☁️', name: 'Sobre las nubes',   desc: 'Construye 100 pisos',          check: S => S.floors >= 100 },
  { id: 'b5',  icon: '🛰️', name: 'Órbita',            desc: 'Construye 200 pisos',          check: S => S.floors >= 200 },
  { id: 'b6',  icon: '🌙', name: 'A la Luna',         desc: 'Construye 300 pisos',          check: S => S.floors >= 300 },

  { id: 'c1',  icon: '🧍', name: 'Primer fichaje',    desc: 'Contrata 1 peón',              check: S => S.gens[0] >= 1 },
  { id: 'c2',  icon: '👷', name: 'Cuadrilla',         desc: '50 peones',                    check: S => S.gens[0] >= 50 },
  { id: 'c3',  icon: '🏗️', name: 'Maquinaria pesada', desc: '25 grúas torre',               check: S => S.gens[4] >= 25 },
  { id: 'c4',  icon: '🏭', name: 'Industrialización', desc: '25 fábricas de ladrillos',     check: S => S.gens[6] >= 25 },
  { id: 'c5',  icon: '🌀', name: 'Interdimensional',  desc: 'Compra 1 portal de materia',   check: S => S.gens[9] >= 1 },
  { id: 'c6',  icon: '🕳️', name: 'Autoconstrucción',  desc: 'Compra 1 singularidad obrera', check: S => S.gens[11] >= 1 },

  { id: 'd1',  icon: '👆', name: 'Manos a la obra',   desc: '100 clics manuales',           check: S => S.clicks >= 100 },
  { id: 'd2',  icon: '💪', name: 'Callos',            desc: '1.000 clics manuales',         check: S => S.clicks >= 1000 },

  { id: 'e1',  icon: '💥', name: 'Abajo todo',        desc: 'Demuele la torre una vez',     check: S => S.prestiges >= 1 },
  { id: 'e2',  icon: '📜', name: 'Arquitecto',        desc: 'Consigue 25 planos totales',   check: S => S.totalPlanos >= 25 },
  { id: 'e3',  icon: '🏆', name: 'Maestro de obras',  desc: 'Consigue 250 planos totales',  check: S => S.totalPlanos >= 250 },
  { id: 'e4',  icon: '♻️', name: 'Reciclador',        desc: 'Demuele 10 veces',             check: S => S.prestiges >= 10 },

  { id: 'f1',  icon: '⏱️', name: 'Veterano',          desc: 'Juega 1 hora en total',        check: S => S.playtime >= 3600 },
  { id: 'f2',  icon: '⚡', name: 'A toda máquina',    desc: 'Alcanza 1M de ladrillos/s',    check: () => getProduction() >= 1e6 },

  { id: 'g1',  icon: '🏙️', name: 'Nueva ciudad',      desc: 'Funda tu primer distrito',     check: S => S.totalDistricts >= 1 },
  { id: 'g2',  icon: '🌆', name: 'Metrópolis',        desc: 'Funda 10 distritos en total',  check: S => S.totalDistricts >= 10 },

  // Logro secreto pedido en HISTORIA.md: coincide con el capítulo final de
  // la Crónica de la Obra (js/features/story.js, c13).
  { id: 'g3',  icon: '✒️', name: 'La marca de tiza',   desc: 'Funda 25 distritos y termina la Crónica de la Obra', check: S => (S.totalDistricts || 0) >= 25 }
];
