extends Node
## Prueba manual (no es parte del juego), adjunta a scenes/test_ui.tscn.
## Fuerza el render de las 7 pestañas del panel lateral con datos variados
## (algunos minions comprados, pisos, planos, distritos) para encontrar
## errores que solo aparecen con listas no vacías.

func _ready() -> void:
	var panel := Control.new()
	panel.set_script(load("res://scripts/ui_panel.gd"))
	add_child(panel)

	# Datos variados para que cada pestaña tenga algo real que mostrar.
	Game.state = Game.default_state()
	Game.state.bricks = 1e9
	Game.state.total_bricks = 1e9
	for i in Data.GENERATORS.size():
		Game.state.gens[i] = 5
	Game.state.floors = 60
	Game.state.planos = 500.0
	Game.state.total_planos = 2000.0
	Game.state.prestiges = 3
	Game.state.districts = 100.0
	Game.state.total_districts = 10.0
	Game.state.city_foundings = 2
	Game.check_achievements()
	# Historial falso para ejercitar el sparkline (sin esto, "stats" solo
	# pasa por la rama "recopilando datos", nunca dibuja nada de verdad).
	var fake_history: Array[float] = []
	for i in 10:
		fake_history.append(100.0 + sin(i) * 40.0)
	panel.stats_history = fake_history

	for tab in ["obra", "mejoras", "planos", "ciudad", "stats", "cronica", "logros", "ajustes"]:
		panel.current_tab = tab
		panel._render(true)
		print("render '", tab, "' -> filas: ", panel.content.get_child_count())

	# Camino real de clic en la pestaña (marca capítulos como leídos, ver
	# _on_tab_pressed) — sin esto nunca se ejercita esa rama.
	Game.state.prestiges = 1
	panel._on_tab_pressed("cronica")
	print("tras abrir Crónica de verdad -> capítulos leídos: ", Game.state.seen_chapters.size())

	# También con buy_amount = "max" (el otro camino de _resolve_amount /
	# _buy_amount_for, el que rompía con int==String).
	Game.state.buy_amount = "max"
	panel.current_tab = "obra"
	panel._render(true)
	print("render 'obra' con buy_amount=max -> filas: ", panel.content.get_child_count())
	panel.current_tab = "ajustes"
	panel._render(true)
	print("render 'ajustes' con buy_amount=max -> filas: ", panel.content.get_child_count())

	print("\n✓ Sin excepciones (si hubiera, Godot las imprime como SCRIPT ERROR arriba)")
	Game.wipe_save()
	get_tree().quit(0)
