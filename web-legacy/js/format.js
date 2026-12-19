/* ============================================================
   format.js — formateo de números grandes y utilidades
   ============================================================ */

const SUFFIXES = [
  '', 'K', 'M', 'B', 'T',
  'Qa', 'Qi', 'Sx', 'Sp', 'Oc', 'No',
  'Dc', 'UDc', 'DDc', 'TDc', 'QaDc', 'QiDc', 'SxDc', 'SpDc', 'OcDc', 'NoDc',
  'Vg', 'UVg', 'DVg', 'TVg', 'QaVg', 'QiVg', 'SxVg', 'SpVg', 'OcVg', 'NoVg',
  'Tg'
];

/** Formatea un número al estilo incremental: 1.23K, 45.6M, 7.89e42... */
function fmt(n) {
  if (n === Infinity) return '∞';
  if (!isFinite(n) || isNaN(n)) return '0';
  if (n < 0) return '-' + fmt(-n);
  if (n < 1) return n === 0 ? '0' : n.toFixed(2);
  if (n < 1000) return n < 10 ? trimZeros(n.toFixed(2)) : Math.floor(n).toString();

  let tier = Math.floor(Math.log10(n) / 3);
  let scaled = n / Math.pow(10, tier * 3);
  let dec = scaled < 10 ? 2 : scaled < 100 ? 1 : 0;

  // Si al redondear se alcanza 1000 (p.ej. 999.988 -> "1000K"), sube de escala
  if (Number(scaled.toFixed(dec)) >= 1000) {
    tier++;
    scaled /= 1000;
    dec = 2;
  }

  if (tier >= SUFFIXES.length) return n.toExponential(3).replace('e+', 'e');
  return scaled.toFixed(dec) + SUFFIXES[tier];
}

/** Igual que fmt pero sin decimales para enteros pequeños (pisos, unidades). */
function fmtInt(n) {
  if (n < 1e6) return Math.floor(n).toLocaleString('es-ES');
  return fmt(n);
}

function trimZeros(s) {
  return s.replace(/\.?0+$/, '');
}

/** 3725 -> "1h 2m 5s" */
function fmtTime(seconds) {
  seconds = Math.max(0, Math.floor(seconds));
  const d = Math.floor(seconds / 86400);
  const h = Math.floor(seconds % 86400 / 3600);
  const m = Math.floor(seconds % 3600 / 60);
  const s = seconds % 60;
  const parts = [];
  if (d) parts.push(d + 'd');
  if (h) parts.push(h + 'h');
  if (m) parts.push(m + 'm');
  if (!d && !h) parts.push(s + 's');
  return parts.join(' ');
}

/** Coste total de comprar `amount` unidades de una serie geométrica. */
function geomCost(base, growth, owned, amount) {
  if (amount <= 0) return 0;
  return base * Math.pow(growth, owned) * (Math.pow(growth, amount) - 1) / (growth - 1);
}

/** Cuántas unidades puedo permitirme con `money`. */
function geomMax(base, growth, owned, money) {
  const first = base * Math.pow(growth, owned);
  if (money < first) return 0;
  const v = money * (growth - 1) / first + 1;
  const n = Math.floor(Math.log(v) / Math.log(growth));
  return Math.max(0, Math.min(n, 100000));
}
