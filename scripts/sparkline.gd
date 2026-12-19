extends Control
## sparkline.gd — gráfico de línea simple para el historial de producción
## (pestaña Stats de ui_panel.gd). Equivalente al <svg><polyline>/<polygon>
## de web-legacy/js/features/stats.js, pero dibujado a mano con _draw()
## (CanvasItem) en vez de SVG — no hay nada parecido a un <svg> en Godot.
##
## Uso: crear, set_history(array), agregar al árbol. Se recrea entero en
## cada render de la pestaña (ver ui_panel.gd), así que no hace falta
## preocuparse por limpiar nada entre partidas.

var history: Array[float] = []
var line_color: Color = Color(0.95, 0.76, 0.31)


func set_history(h: Array[float]) -> void:
	history = h
	queue_redraw()


func _draw() -> void:
	if history.size() < 2 or size.x <= 0.0 or size.y <= 0.0:
		return

	var w: float = size.x
	var h: float = size.y
	var pad: float = 4.0
	var max_v: float = 1.0
	for v in history:
		max_v = max(max_v, v)

	var pts: PackedVector2Array = []
	var last_i: int = history.size() - 1
	for i in history.size():
		var x: float = pad + (float(i) / float(last_i)) * (w - pad * 2.0)
		var y: float = h - pad - (history[i] / max_v) * (h - pad * 2.0)
		pts.append(Vector2(x, y))

	var area: PackedVector2Array = []
	area.append(Vector2(pad, h - pad))
	for p in pts:
		area.append(p)
	area.append(Vector2(w - pad, h - pad))

	var fill: Color = line_color
	fill.a = 0.22
	draw_colored_polygon(area, fill)
	draw_polyline(pts, line_color, 2.0, true)
