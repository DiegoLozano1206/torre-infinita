extends Node
## Script de prueba manual, adjunto a scenes/test_game.tscn (no es parte del
## juego final). Corre con:
##   godot --headless --path . scenes/test_game.tscn
## Mirror de tools/balance-check.js: simula partidas y chequea que la
## producción y los planos crezcan de forma consistente.

func _ready() -> void:
	var problems: Array[String] = []

	print("=== Progresión en una sola vida ===")
	Game.state = Game.default_state()
	var horizons: Array[float] = [60, 300, 600, 1200, 1800, 3600, 7200]
	for s in horizons:
		_simulate(s, 2.0)
		var prod: float = Game.get_production()
		var mult: float = Game.global_mult()
		if is_nan(prod) or is_inf(prod) or prod < 0.0:
			problems.append("producción inválida a t=%s: %s" % [s, prod])
		print("t=%-8s pisos=%-5d bps=%-12s mult=%-10s logros=%d planos@reset=%d" % [
			Format.fmt_time(s), Game.state.floors, Format.fmt(prod), Format.fmt(mult),
			Game.ach_count(), Game.planos_on_reset()
		])

	print("\n=== Ganancia de planos a través de varias demoliciones ===")
	var prev_gain: float = -1.0
	var planos: float = 0.0
	for life in range(6):
		Game.state = Game.default_state()
		Game.state.total_planos = planos
		_simulate(1200.0, 2.0)
		var gain: float = Game.planos_on_reset()
		print("vida %d  planos_prev=%-8s pisos=%-5d gana=%s" % [life, planos, Game.state.floors, gain])
		if life >= 2 and gain < prev_gain:
			problems.append("La ganancia de planos bajó entre vidas (%s -> %s)" % [prev_gain, gain])
		prev_gain = gain
		planos += gain

	print("\n=== Ciudad: varias fundaciones seguidas ===")
	Game.state = Game.default_state()
	var total_planos_for_city: float = 2000.0
	var prev_district_gain: float = -1.0
	for city in range(5):
		Game.state.total_planos = total_planos_for_city
		var gain: float = Game.districts_on_found()
		Game.do_found_city()
		print("ciudad %d  total_planos=%-10s gana=%-6s total_districts=%-6s cityMult=%s" % [
			city, total_planos_for_city, gain, Game.state.total_districts, Format.fmt(Game.city_mult())
		])
		if city >= 1 and gain < prev_district_gain:
			problems.append("Los distritos bajaron entre fundaciones (%s -> %s)" % [prev_district_gain, gain])
		prev_district_gain = gain
		total_planos_for_city *= 4.0

	print("\n=== Cantidad de compra ×1/×10/Máx (sin forzar amount) ===")
	# Camino real de la UI: buy_generator(i)/buy_floors() SIN segundo
	# argumento, que pasa por _resolve_amount() en vez de un amount forzado.
	# Acá se coló antes un bug real (int == String tira error en GDScript).
	Game.state = Game.default_state()
	Game.state.bricks = 1e6
	for amount_opt in [1, 10, "max"]:
		Game.state.buy_amount = amount_opt
		var before: int = Game.state.gens[0]
		var ok: bool = Game.buy_generator(0)
		print("buy_amount=%s -> compró %s (antes %d, ahora %d)" % [amount_opt, ok, before, Game.state.gens[0]])
		if not ok:
			problems.append("buy_generator() con buy_amount=%s falló inesperadamente" % amount_opt)
	Game.state.floors = 0
	Game.state.bricks = 1e9
	Game.state.buy_amount = "max"
	var floors_before: int = Game.state.floors
	Game.buy_floors()
	print("buy_floors() con buy_amount=max -> pisos %d -> %d" % [floors_before, Game.state.floors])
	if Game.state.floors <= floors_before:
		problems.append("buy_floors() con buy_amount=max no compró nada")

	print("\n=== Guardado/carga ===")
	Game.state = Game.default_state()
	Game.state.bricks = 12345.0
	Game.state.floors = 42
	Game.save_game()
	Game.state = Game.default_state()
	Game.load_game()
	print("tras cargar: bricks=%s floors=%s" % [Game.state.bricks, Game.state.floors])
	if Game.state.bricks != 12345.0 or Game.state.floors != 42:
		problems.append("El guardado/carga no restauró el estado correctamente")
	Game.wipe_save()  # no dejar un savegame.json de prueba contaminando partidas reales

	print("\n" + ("✗ PROBLEMAS: " + str(problems) if not problems.is_empty() else "✓ Todo OK"))
	get_tree().quit(1 if not problems.is_empty() else 0)


func _simulate(seconds: float, clicks_per_second: float) -> void:
	var dt: float = 0.25
	var t: float = 0.0
	while t < seconds:
		Game.add_bricks(Game.get_production() * dt)
		# ceil(), no int(): int(0.5) trunca a 0 clics/tick y deja la sim
		# estancada en 0 para siempre (sin producción ni clics no hay forma
		# de pagar el primer constructor). Mismo comportamiento que el bucle
		# `for (c=0; c<clicksPerSec*dt; c++)` de tools/balance-check.js.
		var n_clicks: int = int(ceil(clicks_per_second * dt))
		for c in n_clicks:
			Game.do_click()

		var acted: bool = true
		while acted:
			acted = false
			for u in Game.available_upgrades():
				if u.cost <= Game.state.bricks * 0.5:
					Game.buy_upgrade(u.id)
					acted = true
			var best: int = -1
			var best_ratio: float = INF
			for i in Data.GENERATORS.size():
				if not Game.is_gen_visible(i):
					continue
				var cost: float = Game.gen_cost(i, 1)
				if cost > Game.state.bricks * 0.5:
					continue
				var ratio: float = cost / (Data.GENERATORS[i].prod * pow(2.0, Game.state.gen_levels[i]))
				if ratio < best_ratio:
					best_ratio = ratio
					best = i
			if best >= 0:
				Game.buy_generator(best, 1)
				acted = true
			if Game.floor_cost(1) <= Game.state.bricks * 0.35:
				Game.buy_floors(1)
				acted = true

		Game.check_achievements()
		t += dt
