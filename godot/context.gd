extends RefCounted

# A profile belongs to this installation. No location, account, network
# inspection, advertising ID, raw event history or age is ever written.
const SECTION = "turn_context_v1"
const CLOCK = ["Mattino", "Pomeriggio", "Sera", "Notte"]
const LABELS = ["Luogo", "Movimento", "Rete", "Età facoltativa"]
const CHOICES = [
	["Non indicato", "A casa", "Fuori"],
	["Non indicato", "Fermo", "Passeggero"],
	["Non indicata", "Wi-Fi", "Dati mobili", "Offline"],
	["Non indicata", "Meno di 18", "18–34", "35+"]
]
const NIGHTS = ["Prima notte", "Pioggia", "Mercato", "Trasporti", "Concerto"]
const TOGGLE = Rect2(692, 24, 230, 51)
const CLOSE = Rect2(697, 457, 225, 53)
const RESET = Rect2(38, 457, 279, 53)
const ANALYTICS = Rect2(675, 337, 247, 48)
const COUNTS = Rect2(38, 394, 884, 47)
const GROUPS = ["clock", "place", "motion", "connection", "night"]
const SIZES = [4, 3, 3, 4, 5]

var enabled := false
var choices := [0, 0, 0, 0]
var counting := false
var totals := {}
var pending := []
var local_only := true
var showing_counts := false

func _init() -> void:
	_clear_counts()

func _clear_counts() -> void:
	counting = false
	showing_counts = false
	pending.clear()
	totals = {"seconds": 0, "shifts": 0}
	for i in GROUPS.size():
		var counts := []
		counts.resize(SIZES[i])
		counts.fill(0)
		totals[GROUPS[i]] = counts

func _forget() -> void:
	enabled = false
	choices = [0, 0, 0, 0]
	_clear_counts()

func _count(value) -> int:
	if typeof(value) != TYPE_INT:
		return 0
	return clampi(value, 0, 1000000000)

func load_settings(config: ConfigFile) -> void:
	_forget()
	enabled = config.get_value(SECTION, "enabled", false) == true
	if not enabled:
		return
	# Counters survive a restart, adult declaration and collection do not.
	for name in ["seconds", "shifts"]:
		totals[name] = _count(config.get_value(SECTION, name, 0))
	for i in GROUPS.size():
		var group = GROUPS[i]
		var values = config.get_value(SECTION, group, [])
		if typeof(values) == TYPE_ARRAY and values.size() == SIZES[i]:
			for k in values.size():
				totals[group][k] = _count(values[k])

func save_settings(config: ConfigFile) -> void:
	if config.has_section(SECTION):
		config.erase_section(SECTION)
	if not enabled:
		return
	config.set_value(SECTION, "enabled", true)
	if totals.shifts > 0:
		for key in totals:
			config.set_value(SECTION, key, totals[key])

static func time_band(hour: int) -> int:
	if hour < 6:
		return 3
	if hour < 12:
		return 0
	if hour < 18:
		return 1
	return 2

func _now() -> int:
	return time_band(Time.get_time_dict_from_system(false).hour)

func _can_count() -> bool:
	return enabled and choices[3] >= 2 and counting

func begin() -> void:
	pending.clear()
	if _can_count():
		pending = [_now(), choices[0], choices[1], choices[2]]

func finish(duration: float, night: int, _ending: String) -> void:
	if pending.is_empty():
		return
	var sample = pending.duplicate()
	pending.clear()
	if not _can_count() or night < 0 or night > 4 or not is_finite(duration) or duration <= 0:
		return
	sample.append(night)
	for i in GROUPS.size():
		totals[GROUPS[i]][sample[i]] += 1
	totals.shifts += 1
	totals.seconds += roundi(duration)

func suggested_night() -> int:
	if not enabled or choices[3] == 1:
		return -1
	if choices[1] == 2:
		return 3
	if choices[0] == 2:
		return 2
	return [0, 2, 4, 1][_now()]

func summary() -> String:
	var night = suggested_night()
	if night == -1:
		return "Profilo disattivato" if not enabled else "Gioco senza profilo"
	return "%s   ·   %s" % [CLOCK[_now()], NIGHTS[night]]

func _option(row: int, index: int) -> Rect2:
	var width = 708.0 / CHOICES[row].size()
	return Rect2(215 + index * width, 119 + row * 53, width - 6, 46)

func press(p: Vector2) -> bool:
	if CLOSE.has_point(p):
		showing_counts = false
		return true
	if RESET.has_point(p) or (enabled and TOGGLE.has_point(p)):
		_forget()
		return false
	if TOGGLE.has_point(p):
		enabled = true
		return false
	if not enabled:
		return false
	if COUNTS.has_point(p) and choices[3] != 1 and totals.shifts > 0:
		showing_counts = not showing_counts
		return false
	if showing_counts:
		return false
	if ANALYTICS.has_point(p) and choices[3] >= 2:
		counting = not counting
		pending.clear()
		return false
	for row in CHOICES.size():
		for i in CHOICES[row].size():
			if _option(row, i).has_point(p):
				if choices[3] == 1 and row != 3:
					return false
				choices[row] = i
				if row == 3:
					pending.clear()
					counting = false
					if i == 1:
						choices = [0, 0, 0, 1]
				return false
	return false

func _key(host, rect: Rect2, caption: String, selected: bool, available: bool = true) -> void:
	var bg = host.MINT if selected else Color("30384b")
	var fg = host.INK if selected else (host.PAPER if available else Color("99a2ae"))
	host.card(rect.position.x, rect.position.y, rect.size.x, rect.size.y, bg)
	host.label_at(rect.get_center() + Vector2(0, 6), caption, 17, fg, true)

func _draw_counts(host) -> void:
	host.label_at(Vector2(38, 95), "Totali dei turni completati sul dispositivo. Nessuna cronologia individuale.", 17)
	var headings = ["Orario", "Luogo", "Movimento", "Rete", "Notte"]
	var columns = [CLOCK, CHOICES[0], CHOICES[1], CHOICES[2], NIGHTS]
	for row in GROUPS.size():
		var y = 116 + row * 53
		host.label_at(Vector2(38, y + 29), headings[row], 17, host.GOLD)
		var w = 726.0 / columns[row].size()
		for i in columns[row].size():
			var count = totals[GROUPS[row]][i]
			var x = 196 + w * i
			host.card(x, y, w - 6, 48, Color("30384b"))
			host.label_at(Vector2(x + w * .5 - 3, y + 19), columns[row][i], 14, host.PAPER, true)
			host.label_at(Vector2(x + w * .5 - 3, y + 40), str(count), 17, host.MINT, true)
	_key(host, COUNTS, "Torna alle preferenze", true)

func draw_ui(host) -> void:
	host.slab(Vector2.ZERO, 960, 540, host.INK)
	host.label_at(Vector2(38, 55), "Il tuo turno", 29, host.GOLD)
	host.label_at(Vector2(245, 53), "Solo su questo dispositivo", 17, host.MINT)
	_key(host, TOGGLE, "Disattiva e cancella" if enabled else "Attiva suggerimenti", enabled)
	_key(host, RESET, "Cancella il profilo", false, enabled)
	host.label_at(Vector2(339, 490), "Gioca solo da fermo o da passeggero.", 15, host.PAPER)
	_key(host, CLOSE, "Torna al menu", true)
	if showing_counts:
		_draw_counts(host)
		return
	host.label_at(Vector2(38, 99), "Usa la fascia oraria locale e le tue scelte per suggerire una notte. Nessun GPS o invio di dati.", 17)
	var available = enabled and choices[3] != 1
	for row in CHOICES.size():
		host.label_at(Vector2(38, 149 + row * 53), LABELS[row], 17)
		var selectable = available or (enabled and row == 3)
		for i in CHOICES[row].size():
			_key(host, _option(row, i), CHOICES[row][i], selectable and choices[row] == i, selectable)
	var note = "Totali facoltativi per orario, luogo, movimento, rete e notte. Solo 18+."
	host.label_at(Vector2(38, 355), note, 16, host.PAPER)
	host.label_at(Vector2(38, 381), "Età esclusa dai totali. Le scelte scadono e i conteggi si fermano a ogni riavvio.", 15, host.PAPER)
	_key(host, ANALYTICS, "Conteggi attivi" if counting else "Attiva conteggi", counting, enabled and choices[3] >= 2)
	host.card(38, 394, 884, 47, Color("232c40"))
	host.label_at(Vector2(54, 424), summary(), 18, host.MINT)
	if available and totals.shifts > 0:
		host.label_at(Vector2(463, 424), "%d turni   ·   %d min   ·   Vedi conteggi  →" % [totals.shifts, roundi(totals.seconds / 60.0)], 16)
