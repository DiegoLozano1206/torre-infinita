extends Node
## Format.gd — formateo de números grandes y utilidades geométricas.
## Equivalente a web-legacy/js/format.js. Autoload (singleton): se usa
## en todo el proyecto como `Format.fmt(x)`, `Format.geom_cost(...)`, etc.

const SUFFIXES: Array[String] = [
	"", "K", "M", "B", "T",
	"Qa", "Qi", "Sx", "Sp", "Oc", "No",
	"Dc", "UDc", "DDc", "TDc", "QaDc", "QiDc", "SxDc", "SpDc", "OcDc", "NoDc",
	"Vg", "UVg", "DVg", "TVg", "QaVg", "QiVg", "SxVg", "SpVg", "OcVg", "NoVg",
	"Tg"
]


## Formatea un número al estilo incremental: 1.23K, 45.6M, 7.89e42...
static func fmt(n: float) -> String:
	if is_inf(n):
		return "∞"
	if is_nan(n):
		return "0"
	if n < 0.0:
		return "-" + fmt(-n)
	if n < 1.0:
		return "0" if n == 0.0 else _fixed(n, 2)
	if n < 1000.0:
		if n < 10.0:
			return _trim_zeros(_fixed(n, 2))
		return str(int(floor(n)))

	var tier: int = int(floor(log(n) / log(10.0) / 3.0))
	var scaled: float = n / pow(10.0, tier * 3)
	var dec: int = 2 if scaled < 10.0 else (1 if scaled < 100.0 else 0)

	# Corrige el borde por redondeo de coma flotante (p.ej. 999.988 -> "1000K")
	if float(_fixed(scaled, dec)) >= 1000.0:
		tier += 1
		scaled /= 1000.0
		dec = 2

	if tier >= SUFFIXES.size():
		return _scientific(n)

	return _fixed(scaled, dec) + SUFFIXES[tier]


## Igual que fmt() pero con separador de miles para enteros chicos (pisos, unidades).
static func fmt_int(n: float) -> String:
	if n < 1000000.0:
		return _thousands(int(floor(n)))
	return fmt(n)


## 3725 -> "1h 2m 5s"
static func fmt_time(seconds: float) -> String:
	var secs: int = int(max(0.0, floor(seconds)))
	var d: int = secs / 86400
	var h: int = (secs % 86400) / 3600
	var m: int = (secs % 3600) / 60
	var s: int = secs % 60

	var parts: Array[String] = []
	if d > 0:
		parts.append(str(d) + "d")
	if h > 0:
		parts.append(str(h) + "h")
	if m > 0:
		parts.append(str(m) + "m")
	if d == 0 and h == 0:
		parts.append(str(s) + "s")

	var out: String = ""
	for i in range(parts.size()):
		if i > 0:
			out += " "
		out += parts[i]
	return out


## Coste total de comprar `amount` unidades de una serie geométrica.
static func geom_cost(base: float, growth: float, owned: int, amount: int) -> float:
	if amount <= 0:
		return 0.0
	return base * pow(growth, owned) * (pow(growth, amount) - 1.0) / (growth - 1.0)


## Cuántas unidades se pueden pagar con `money`.
static func geom_max(base: float, growth: float, owned: int, money: float) -> int:
	var first: float = base * pow(growth, owned)
	if money < first:
		return 0
	var v: float = money * (growth - 1.0) / first + 1.0
	var n: int = int(floor(log(v) / log(growth)))
	return max(0, min(n, 100000))


static func _fixed(x: float, dec: int) -> String:
	match dec:
		0:
			return "%.0f" % x
		1:
			return "%.1f" % x
		_:
			return "%.2f" % x


static func _trim_zeros(s: String) -> String:
	if not s.contains("."):
		return s
	var trimmed: String = s.rstrip("0")
	return trimmed.rstrip(".")


static func _scientific(n: float) -> String:
	var exp: int = int(floor(log(n) / log(10.0)))
	var mantissa: float = n / pow(10.0, exp)
	return _fixed(mantissa, 3) + "e" + str(exp)


static func _thousands(n: int) -> String:
	var neg: bool = n < 0
	var s: String = str(abs(n))
	var out: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i != 0:
			out = "." + out
	return ("-" + out) if neg else out
