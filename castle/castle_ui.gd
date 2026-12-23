extends CanvasLayer

const Mini = preload("res://castle/minimap.gd")
const Stick = preload("res://moonwood/hud.gd")
const CREAM := Color("#f2e6cb")
const SAND := Color("#e5b476")
const INK := Color("#121b2c")
const MUTED := Color("#b7bedb")
const PORTRAIT = preload("res://castle/icons/traveler.svg")
const ACTION_ICONS := {
	"attack": preload("res://castle/icons/attack.svg"),
	"dash": preload("res://castle/icons/dash.svg"),
	"skill": preload("res://castle/icons/skill.svg"),
	"potion": preload("res://castle/icons/potion.svg"),
	"interact": preload("res://castle/icons/interact.svg"),
}

var game: Node
var root: Control
var hp: Label
var meter: ProgressBar
var charge: ProgressBar
var charge_text: Label
var level_text: Label
var potion_count: Label
var mission: Label
var minimap: Control
var boss_panel: VBoxContainer
var boss_meter: ProgressBar
var status: Label
var potion: Button
var joystick: Control
var quick: HBoxContainer
var menu_buttons: Control
var layout: String = ""
var toast_label: Label
var toast_text := ""
var last_input := ""
var built_for := ""
var exclusions: Array = []

func _ready() -> void:
	layer = 10
	root = Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _style(bg: Color, edge: Color, radius := 5) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 11
	s.content_margin_right = 11
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	return s

func _label(parent: Control, message: String, px: int, color := CREAM) -> Label:
	var label := Label.new()
	label.text = message
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color",color)
	label.add_theme_color_override("font_outline_color",Color("#121928"))
	label.add_theme_constant_override("outline_size",4)
	label.add_theme_font_size_override("font_size",px)
	parent.add_child(label)
	return label

func _button(parent: Control, text: String, call: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(70,38)
	b.add_theme_font_size_override("font_size",14)
	var base := Color("#c9ae7d") if primary else Color("#242946f5")
	b.add_theme_stylebox_override("normal",_style(base,Color("#606989")))
	b.add_theme_stylebox_override("hover",_style(base.lightened(.14),Color("#d9bb8d")))
	b.add_theme_stylebox_override("pressed",_style(base.darkened(.14),Color("#d9bb8d")))
	if primary:
		for c in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
			b.add_theme_color_override(c,Color("#23191d"))
	parent.add_child(b)
	b.pressed.connect(call)
	return b

func _box(p: Control, rect: Rect2, preset: int) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel",_style(Color("#111527fa"),Color("#596387")))
	node.mouse_filter = Control.MOUSE_FILTER_STOP
	p.add_child(node)
	node.set_anchors_and_offsets_preset(preset)
	node.offset_left = rect.position.x
	node.offset_top = rect.position.y
	node.offset_right = rect.end.x
	node.offset_bottom = rect.end.y
	return node

func _place(node: Control, preset: int, x: float, y: float) -> void:
	root.add_child(node)
	node.set_anchors_and_offsets_preset(preset)
	node.offset_left = x
	node.offset_top = y

func _row(p: Control, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	p.add_child(row)
	var a := _label(row,title,14)
	a.custom_minimum_size.x = 132
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row

func _options(p: Control, title: String, names: Array[String], at: int, call: Callable) -> OptionButton:
	var row := _row(p,title)
	var o := OptionButton.new()
	o.custom_minimum_size.x = 132
	for s in names: o.add_item(s)
	o.select(clampi(at,0,names.size()-1))
	row.add_child(o)
	o.item_selected.connect(call)
	return o

func _slide(p: Control, title: String, low: float, high: float, initial: float, call: Callable) -> void:
	var row := _row(p,title)
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = 1
	s.value = initial
	s.custom_minimum_size = Vector2(107,26)
	row.add_child(s)
	var count := _label(row,str(roundi(initial)),12,SAND)
	count.custom_minimum_size.x = 26
	s.value_changed.connect(func(n: float) -> void:
		count.text = str(roundi(n))
		call.call(n)
	)

func _bar(parent: Control,color: Color,width := 170.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(width,7)
	b.add_theme_stylebox_override("background",_style(Color("#452837"),Color("#552b43"),3))
	b.add_theme_stylebox_override("fill",_style(color,color,3))
	parent.add_child(b)
	return b

func _open(menu: String) -> void:
	game.open_menu(menu)

func render_stage(next: String) -> void:
	if not is_instance_valid(root):
		return
	layout = next
	menu_buttons = null
	hp = null
	meter = null
	boss_panel = null
	boss_meter = null
	status = null
	potion = null
	joystick = null
	quick = null
	mission = null
	minimap = null
	last_input = ""
	for c: Node in root.get_children():
		root.remove_child(c)
		c.queue_free()
	if next == "forest":
		var back := _button(root,"↩ Lobi",func() -> void: game.choose_map("lobby"))
		back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		back.offset_left = -228
		back.offset_right = -147
		back.offset_top = 28
		back.offset_bottom = 64
	else:
		if next == "lobby":
			var brand := VBoxContainer.new()
			brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_place(brand,Control.PRESET_TOP_LEFT,27,17)
			_label(brand,"NAMXO",33)
			_label(brand,"BY ZAI X REY",11,SAND)
		var nav := HBoxContainer.new()
		nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nav.add_theme_constant_override("separation",5)
		root.add_child(nav)
		nav.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		nav.offset_left = -231
		nav.offset_right = -24
		nav.offset_top = 22
		menu_buttons = nav
		if next != "lobby":
			_button(nav,"Lobi",func() -> void: game.choose_map("lobby"))
		else:
			_button(nav,"Loadout",func() -> void: _open("Loadout"))
		_button(nav,"Settings",func() -> void: _open("Settings"))
		if next == "lobby":
			_lobby()
		else:
			_play_hud(next)
		if game.menu == "Loadout":
			_gear()
		elif game.menu == "Settings":
			_settings()
		elif game.menu == "Tutorial":
			_tutorial()
	toast_label = _label(root,toast_text,15,SAND)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toast_label.offset_left = -370
	toast_label.offset_right = 370
	toast_label.offset_top = -124
	toast_label.offset_bottom = -100
	_update_exclusions.call_deferred()

func _lobby() -> void:
	var text := VBoxContainer.new()
	_place(text,Control.PRESET_CENTER_LEFT,41,-135)
	text.add_theme_constant_override("separation",8)
	_label(text,"PETUALANGAN OFFLINE",12,SAND)
	_label(text,"Kastil\nNaga Bara",51)
	_label(text,"Lv.%d  •  %d / %d pet aktif" % [game.progress.level,game.progress.active_pets.size(),game.progress.slot_limit()],15,MUTED)
	if game.menu.is_empty():
		_button(text,"Masuk Kastil",func() -> void: game.choose_map("castle"),true)
		_button(text,"Reruntuhan Hutan Bulan",func() -> void: game.choose_map("forest"))
		_button(text,"Panduan",func() -> void: _open("Tutorial"))

func _play_hud(next: String) -> void:
	var left := HBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_theme_constant_override("separation",9)
	_place(left,Control.PRESET_TOP_LEFT,23,18)
	var portrait := TextureRect.new()
	portrait.texture = PORTRAIT
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(60,60)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(portrait)
	var stats := VBoxContainer.new()
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.add_theme_constant_override("separation",4)
	left.add_child(stats)
	var name := "Halaman Goblin" if next == "castle" else ("Ruang Inkubasi" if next == "nursery" else "Puncak Menara")
	level_text = _label(stats,name,13)
	var health := _status_meter(stats,Color("#bd3959"))
	meter = health[0]
	hp = health[1]
	var energy := _status_meter(stats,Color("#5074cc"))
	charge = energy[0]
	charge_text = energy[1]
	status = _label(stats,"",11,MUTED)
	mission = _label(root,"",13,CREAM)
	mission.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mission.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	mission.offset_left = -315
	mission.offset_right = -24
	mission.offset_top = 75
	mission.offset_bottom = 110
	minimap = Mini.new()
	minimap.game = game
	root.add_child(minimap)
	minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	minimap.offset_left = -138
	minimap.offset_right = -24
	minimap.offset_top = 96
	minimap.offset_bottom = 170
	boss_panel = VBoxContainer.new()
	root.add_child(boss_panel)
	boss_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	boss_panel.offset_left = -132
	boss_panel.offset_right = 132
	boss_panel.offset_top = 41
	var boss_name := _label(boss_panel,"N A G A   A P I",14,SAND)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_meter = _bar(boss_panel,Color("#f25d47"),267)
	boss_panel.visible = next == "summit"
	joystick = Stick.new()
	root.add_child(joystick)
	quick = HBoxContainer.new()
	quick.add_theme_constant_override("separation",9)
	root.add_child(quick)
	quick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	quick.offset_left = -346
	quick.offset_right = -23
	quick.offset_top = -97
	quick.offset_bottom = -25
	_action_button("dash","Dash",54)
	_action_button("skill","Skill",54)
	potion = _action_button("potion","Potion",52)
	potion_count = _label(potion,"",12)
	potion_count.position = Vector2(34,34)
	_action_button("interact","Aksi",54)
	_action_button("attack","Serang",66)
	quick.visible = false
	if not game.menu.is_empty():
		joystick.hide()
		quick.hide()

func _status_meter(parent: Control,color: Color) -> Array:
	var b := _bar(parent,color,151)
	b.custom_minimum_size = Vector2(151,15)
	b.add_theme_stylebox_override("background",_style(Color("#14182b"),Color("#616889"),4))
	b.add_theme_stylebox_override("fill",_style(color,color.lightened(.24),4))
	var t := _label(b,"",10,Color.WHITE)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return [b,t]

func _action_button(id: String,title: String,diameter: int) -> Button:
	var cell := VBoxContainer.new()
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.size_flags_vertical = Control.SIZE_SHRINK_END
	cell.add_theme_constant_override("separation",3)
	quick.add_child(cell)
	var main := id == "attack"
	var b := Button.new()
	b.icon = ACTION_ICONS[id]
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(diameter,diameter)
	var core := Color("#4b3a75") if main else Color("#181e38f2")
	var rim := Color("#d0b8f9") if main else Color("#929ed6")
	for state in ["normal","hover","pressed"]:
		var base := core if state == "normal" else core.lightened(.14 if state == "hover" else .28)
		var plate := _style(base,rim,diameter/2)
		plate.set_border_width_all(2 if main else 1)
		plate.shadow_color = Color("#0a081dcc")
		plate.shadow_size = 3
		b.add_theme_stylebox_override(state,plate)
	cell.add_child(b)
	b.pressed.connect(func() -> void: game.action(id))
	var caption := _label(cell,title,11)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b

func _form(title: String, desc: String) -> VBoxContainer:
	var panel := _box(root,Rect2(-377,73,356,429),Control.PRESET_TOP_RIGHT)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation",5)
	scroll.add_child(col)
	var header := HBoxContainer.new()
	col.add_child(header)
	var heading := _label(header,title,23,SAND)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(header,"Tutup",func() -> void: _open(game.menu))
	var desc_label := _label(col,desc,12,MUTED)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return col

func _gear() -> void:
	var col := _form("Loadout","Senjata dan pet aktif ikut tampil di lobi.")
	var weapon := _row(col,game.progress.weapon_name())
	_button(weapon,"Ganti",func() -> void:
		game.progress.cycle_weapon()
		game.refresh_lobby_menu("Loadout")
	)
	_label(col,"Slot pet %d / %d  •  Tambahan di Lv.10 dan Lv.25" % [game.progress.active_pets.size(),game.progress.slot_limit()],12,SAND)
	for id: String in ["dragon","cloud","fox"]:
		var row := _row(col,game.progress.pet_name(id))
		if not game.progress.pet_ids.has(id):
			var where := "Temukan telur" if id == "dragon" else ("Tiga Pecahan Bulan" if id == "cloud" else "Hadiah bos · Lv.10")
			_label(row,where,11,MUTED)
			continue
		var pet_id := id
		_button(row,"Lepas" if game.progress.active_pets.has(id) else "Pakai",func() -> void:
			if game.progress.toggle_pet(pet_id):
				game.refresh_lobby_menu("Loadout")
			else:
				game._toast("Slot aktif penuh.")
		)
		_button(row,"Lv.%d ↑" % game.progress.pet_level(id),func() -> void:
			if game.progress.upgrade_pet(pet_id):
				game.refresh_lobby_menu("Loadout")
			else:
				game._toast("Belum cukup esensi atau pet sudah maksimal.")
		)
	var potion_row := _row(col,"Potion pemulih")
	_label(potion_row,"%d • Slot cepat" % game.progress.potions,13,SAND)
	var shard := _row(col,"Esensi: %d" % game.progress.essence)
	_button(shard,"Api Lv.%d ↑" % game.progress.fire_rank,func() -> void:
		if game.progress.upgrade_fire():
			game.refresh_lobby_menu("Loadout")
		else:
			game._toast("Kalahkan Naga Api dan kumpulkan esensi.")
	)

func _settings() -> void:
	var col := _form("Pengaturan","Atur kontrol, grafik, efek dan suara.")
	var modes: Array[String] = ["Auto","Touch","Gamepad","Keyboard"]
	_options(col,"Kontrol",modes,modes.find(game.controls.mode),func(i:int) -> void: game.setting("mode",modes[i]))
	_options(col,"Grafik",["Smooth","Balanced","High","Ultra"],game.graphic,func(i:int) -> void: game.setting("graphic",i))
	_slide(col,"Intensitas VFX %",30,150,game.vfx_amount,func(v:float) -> void: game.setting("vfx",v))
	var max_fx := CheckButton.new()
	max_fx.button_pressed = game.free_vfx
	_row(col,"VFX bebas").add_child(max_fx)
	max_fx.toggled.connect(func(v:bool) -> void: game.setting("free_vfx",v))
	var frames := [30,60,120,0]
	_options(col,"Batas FPS",["30","60","120","Bebas"],frames.find(game.frame_option),func(i:int) -> void: game.setting("fps",frames[i]))
	_slide(col,"Sensitivitas",10,100,game.sensitivity,func(v:float) -> void: game.setting("camera",v))
	_slide(col,"Volume",0,100,game.volume,func(v:float) -> void: game.setting("volume",v))
	_label(col,"REMAP   •   KEYBOARD / GAMEPAD",12,SAND)
	for act: String in ["attack","dash","skill","potion","interact","pause"]:
		var action := act
		var row := _row(col,act.capitalize())
		var key: int = game.controls.get_binding(act)
		var binding := OS.get_keycode_string(key)
		_button(row,binding if not binding.is_empty() else "Keyboard",func() -> void: game.remap(action,false))
		var pad: int = game.controls.get_joy_binding(act)
		_button(row,"Pad %d" % pad,func() -> void: game.remap(action,true))

func _tutorial() -> void:
	var col := _form("Cara main","Map dan progres jalan tanpa akun atau internet.")
	for line: String in [
		"Sentuh: joystick kiri untuk gerak, geser kanan untuk kamera.",
		"Keyboard: WASD, tahan klik kanan untuk lihat sekitar.",
		"J serang, Space dash, Z skill, X potion, E interaksi. Semua bisa diubah.",
		"Di halaman kastil: kalahkan dua goblin lalu interaksi di gerbang.",
		"Di ruang inkubasi: temukan dan tetaskan telur naga. Naik ke menara lewat pintu belakang.",
		"Naga Api: menghindar ke samping, mendekat untuk menyerang. Kemenangan pertama membuka Warisan Api.",
		"Hutan: kumpulkan tiga Pecahan Bulan untuk mendapat Kera Awan."
	]:
		var l := _label(col,line,13,CREAM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _update_exclusions() -> void:
	if not is_instance_valid(game) or not is_instance_valid(game.controls):
		return
	exclusions.clear()
	for n in root.get_children():
		if n is Button or n is PanelContainer:
			if n.visible:
				exclusions.append(n.get_global_rect())
	for n: Control in [quick,menu_buttons]:
		if is_instance_valid(n) and n.visible:
			exclusions.append(n.get_global_rect())
	game.controls.set_touch_exclusions(exclusions)

func toast(msg: String) -> void:
	toast_text = msg
	if is_instance_valid(toast_label):
		toast_label.text = msg

func tick() -> void:
	if not is_instance_valid(game) or not is_instance_valid(hp) or not is_instance_valid(quick):
		return
	var p: RefCounted = game.progress
	hp.text = "%d / %d HP" % [p.hp,p.max_hp]
	var area := "Halaman Goblin" if layout == "castle" else ("Ruang Inkubasi" if layout == "nursery" else "Puncak Menara")
	level_text.text = "Lv. %d  ·  %s" % [p.level,area]
	var unlocked: bool = p.fire_unlocked or p.goblin_skill_unlocked
	var until: float = game.spell_cooldown
	charge.max_value = 4.0
	charge.value = 4.0 - until if unlocked else 0.0
	charge_text.text = ("Skill  %.1fs" % until if until > 0 else "Skill siap") if unlocked else "Skill terkunci"
	meter.max_value = p.max_hp
	meter.value = p.hp
	boss_meter.max_value = 1000
	boss_meter.value = game.boss_hp
	status.text = "%s  ·  %d esensi  ·  Potion %d" % [p.weapon_name(),p.essence,p.potions]
	minimap.queue_redraw()
	potion_count.text = str(p.potions)
	match layout:
		"castle": mission.text = "Penjaga gerbang  %d / 2" % game.kills
		"nursery": mission.text = "Anak Naga menetas" if p.hatched else ("Tetaskan telur" if p.egg_found else "Temukan Telur Naga")
		"summit": mission.text = "Warisan Api terbuka" if game.boss_hp <= 0 else "Kalahkan Naga Api"
	var input: String = game.controls.active_mode()
	if input != last_input:
		last_input = input
		quick.visible = input == "Touch" and game.menu.is_empty()
		joystick.visible = quick.visible
		_update_exclusions.call_deferred()
	joystick.dragging = game.controls.stick_touch >= 0
	joystick.axis = game.controls.stick_axis
	joystick.origin = game.controls.stick_origin
	if joystick.visible:
		joystick.queue_redraw()
