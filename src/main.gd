extends Node
## Wires the domain state to a touch-friendly, original landscape UI.
const Catalog = preload("res://src/catalog.gd")
const Profile = preload("res://src/profile.gd")
const World = preload("res://src/combat_world.gd")
const TouchPad = preload("res://src/touch_pad.gd")
const Minimap = preload("res://src/minimap.gd")
const INK := Color("10262e")
const PANEL := Color("11252eea")
const LIGHT := Color("e2f1ea")
const MUTED := Color("a9c4c4")
const TEAL := Color("9de8ca")
const GOLD := Color("e9bd77")

var profile := Profile.new()
var world := World.new()
var ui: Control
var pad: Control
var name_label: Label
var hp_bar: ProgressBar
var xp_bar: ProgressBar
var hp_text: Label
var energy_bar: ProgressBar
var currency_label: Label
var wave_label: Label
var zone_label: Label
var notice_label: Label
var auto_button: Button
var buttons: Dictionary = {}
var overlay: Control
var active_menu := ""
var menu_box: VBoxContainer
var toast_time := 0.0
var save_delay := -1.0
var touch_casts: Dictionary = {}
var save_error := false

func _ready() -> void:
	profile.load_profile()
	world.configure(profile)
	add_child(world)
	world.notice.connect(show_notice)
	world.wave_completed.connect(func(_wave: int): save_now())
	world.level_up.connect(func(value: int): show_notice("Level %s • +2 mastery shards" % value))
	world.player_down.connect(open_defeat)
	profile.changed.connect(mark_dirty)
	create_hud()
	show_notice("Move to engage • auto strikes • spend shards on runes")

func style(color: Color, radius: int=14, border: Color=Color("46626a"), width: int=1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_border_width_all(width)
	s.border_color = border
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 7
	s.content_margin_bottom = 7
	return s

func pos(c: Control,r: Rect2,parent: Node) -> Control:
	parent.add_child(c)
	c.position = r.position
	c.size = r.size
	return c

func label(value: String,size_px: int,color: Color=LIGHT) -> Label:
	var node := Label.new()
	node.text = value
	node.add_theme_font_size_override("font_size",size_px)
	node.add_theme_color_override("font_color",color)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

func button(value: String, size_px: int=16, accent: Color=Color("5f8587")) -> Button:
	var b := Button.new()
	b.text = value
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",size_px)
	b.add_theme_color_override("font_color",LIGHT)
	b.add_theme_color_override("font_pressed_color",LIGHT)
	b.add_theme_color_override("font_hover_color",Color("dcfff0"))
	b.add_theme_color_override("font_disabled_color",Color("819698"))
	b.add_theme_stylebox_override("normal",style(Color("213b43"),11,accent))
	b.add_theme_stylebox_override("hover",style(Color("2f5055"),11,accent.lightened(0.22)))
	b.add_theme_stylebox_override("pressed",style(Color("476968"),11,TEAL,2))
	b.add_theme_stylebox_override("disabled",style(Color("192e36"),11,Color("3f5359")))
	return b

func make_panel(rect: Rect2,parent: Node, color: Color=PANEL) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel",style(color,15,Color("46686d")))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pos(p,rect,parent)
	return p

func progress(parent: Node,rect: Rect2, tint: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = 100
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background",style(Color("253c43"),5,Color("253c43"),0))
	bar.add_theme_stylebox_override("fill",style(tint,5,tint,0))
	pos(bar,rect,parent)
	return bar

func create_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	var header := make_panel(Rect2(17,16,340,140),ui)
	var emblem := label("◈",40,GOLD)
	pos(emblem,Rect2(13,10,48,49),header)
	name_label = label("WAYFARER",19)
	pos(name_label,Rect2(62,13,260,28),header)
	hp_bar = progress(header,Rect2(16,52,308,17),Color("e8877d"))
	hp_text = label("",13)
	hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pos(hp_text,Rect2(16,49,308,22),header)
	energy_bar = progress(header,Rect2(16,76,308,11),Color("81cfe9"))
	xp_bar = progress(header,Rect2(16,94,308,8),Color("98d9b1"))
	currency_label = label("",15,GOLD)
	pos(currency_label,Rect2(16,108,308,26),header)
	var center := make_panel(Rect2(401,16,478,87),ui)
	zone_label = label("",22)
	zone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pos(zone_label,Rect2(10,8,458,31),center)
	wave_label = label("",15,TEAL)
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pos(wave_label,Rect2(10,43,458,25),center)
	var map_panel := make_panel(Rect2(1061,16,202,126),ui)
	var map_title := label("FIELD RADAR",12,MUTED)
	pos(map_title,Rect2(12,6,170,21),map_panel)
	var map := Minimap.new()
	map.world = world
	map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pos(map,Rect2(9,27,184,91),map_panel)
	var utility := button("ATELIER   ≡",16,Color("8faea3"))
	pos(utility,Rect2(1085,152,178,48),ui)
	utility.pressed.connect(func(): open_menu("arsenal"))
	var quest := button("CONTRACTS",14)
	pos(quest,Rect2(1085,208,178,41),ui)
	quest.pressed.connect(func(): open_menu("contracts"))
	pad = TouchPad.new()
	pos(pad,Rect2(34,475,180,180),ui)
	auto_button = button("AUTO  ON",14,Color("80b9a9"))
	pos(auto_button,Rect2(49,414,150,43),ui)
	auto_button.pressed.connect(func():
		world.auto_attack = not world.auto_attack
		show_notice("Automatic strikes enabled" if world.auto_attack else "Manual strikes enabled")
	)
	notice_label = label("",17,LIGHT)
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pos(notice_label,Rect2(247,590,480,50),ui)
	var caption := label("RUNE CIRCUIT  /  SHARDBOUND",12,Color("8daeb0"))
	pos(caption,Rect2(19,686,360,23),ui)
	var help := label("WASD / touch • 1–4 runes",13,Color("b1c5c5"))
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pos(help,Rect2(302,668,390,30),ui)
	var skill_panel := make_panel(Rect2(727,548,536,146),ui)
	var skill_title := label("ATTUNED RUNES",13,MUTED)
	pos(skill_title,Rect2(13,8,350,23),skill_panel)
	for i in range(Catalog.SKILL_ORDER.size()):
		var id: String = Catalog.SKILL_ORDER[i]
		var spec: Dictionary = Catalog.SKILLS[id]
		var b := button("",15,Color(spec.color).darkened(0.24))
		b.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		pos(b,Rect2(13+i*129,35,121,99),skill_panel)
		b.pressed.connect(func(): world.cast(id))
		buttons[id] = b
	update_hud()

func _process(dt: float) -> void:
	if ui == null:
		return
	if active_menu.is_empty():
		var raw := Vector2(
			float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		world.input_vector = (raw+pad.value).limit_length()
	else:
		world.input_vector = Vector2.ZERO
	if toast_time > 0:
		toast_time -= dt
		if toast_time<=0:
			notice_label.text = "Clear waves • earn gold • attune your runes"
	if save_delay >= 0:
		save_delay -= dt
		if save_delay<=0:
			save_now()
	update_hud()

func _input(event: InputEvent) -> void:
	if ui == null:
		return
	# Physical touch IDs permit a second finger to cast while the first moves.
	if event is InputEventScreenTouch:
		if event.pressed and active_menu.is_empty():
			for id in buttons:
				var b: Button = buttons[id]
				if b.get_global_rect().has_point(event.position):
					world.cast(id)
					touch_casts[event.index] = id
					# The native touch handler handles this cast, not the emulated click.
					get_viewport().set_input_as_handled()
					break
		elif not event.pressed and touch_casts.has(event.index):
			touch_casts.erase(event.index)
			get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			if not active_menu.is_empty() and active_menu != "defeat":
				close_menu()
			elif active_menu.is_empty():
				open_menu("arsenal")
		if active_menu.is_empty():
			match event.physical_keycode:
				KEY_1,KEY_SPACE: world.cast("strike")
				KEY_2: world.cast("pulse")
				KEY_3: world.cast("dash")
				KEY_4: world.cast("nova")
				KEY_I: open_menu("arsenal")
				KEY_J: open_menu("contracts")
				KEY_M: open_menu("travel")

func update_hud() -> void:
	name_label.text = "WAYFARER   /   LV %02d" % profile.level
	hp_bar.value = world.hp/float(profile.max_hp())*100
	hp_text.text = "%d / %d HP" % [ceil(world.hp),profile.max_hp()]
	energy_bar.value = world.energy
	xp_bar.value = float(profile.xp)/float(profile.xp_target())*100
	currency_label.text = "GOLD  %d       SHARDS  %d" % [profile.gold,profile.shards]
	zone_label.text = Catalog.ZONES[profile.zone].name.to_upper()
	wave_label.text = "WAVE %02d   •   %d REMAIN" % [world.wave,world.foes.size()]
	if world.intermission>0:
		wave_label.text = "WAVE CLEARED   •   NEXT IN %.1fs" % world.intermission
	auto_button.text = "AUTO  ON" if world.auto_attack else "AUTO  OFF"
	for i in range(Catalog.SKILL_ORDER.size()):
		var id: String = Catalog.SKILL_ORDER[i]
		var info: Dictionary = Catalog.SKILLS[id]
		var state := "READY"
		if float(world.cooldowns[id])>0:
			state = "%.1fs" % world.cooldowns[id]
		elif world.energy < float(info.energy):
			state = "LOW ENERGY"
		var b: Button = buttons[id]
		b.text = "%d   %s\n%s\n%s" % [i+1,info.symbol,info.name.to_upper(),state]
		b.disabled = float(world.cooldowns[id])>0 or world.energy<float(info.energy) or world.defeated or world.intermission>0
	if save_error:
		caption_error()

func caption_error() -> void:
	# Keep the error visible without preventing play.
	if toast_time<=0:
		notice_label.text = "Save failed • retry by opening and closing Atelier"

func show_notice(message: String) -> void:
	if notice_label == null:
		return
	notice_label.text = message
	toast_time = 3.5

func mark_dirty() -> void:
	save_delay = 0.65

func save_now() -> void:
	save_delay = -1.0
	save_error = not profile.save()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and profile != null:
		save_now()
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_now()

func open_menu(id: String) -> void:
	if world.defeated and id != "defeat":
		return
	active_menu = id
	world.playing = false
	pad.release()
	if overlay != null:
		overlay.hide()
		overlay.queue_free()
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	pos(overlay,Rect2(0,0,1280,720),ui)
	var scrim := ColorRect.new()
	scrim.color = Color(0.015,0.035,0.04,0.80)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pos(scrim,Rect2(0,0,1280,720),overlay)
	var panel := make_panel(Rect2(255,34,770,652),overlay,Color("132932"))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var heading := label("CIRCUIT ATELIER" if id!="defeat" else "CIRCUIT INTERRUPTED",25)
	pos(heading,Rect2(24,15,570,37),panel)
	if id!="defeat":
		var close := button("RESUME  ×",15)
		pos(close,Rect2(615,17,132,42),panel)
		close.pressed.connect(close_menu)
		var tabs := ["arsenal","runes","contracts","travel"]
		for i in range(tabs.size()):
			var tab: String = tabs[i]
			var tab_button := button(tab.to_upper(),15,TEAL if tab==id else Color("59767c"))
			pos(tab_button,Rect2(24+i*181,72,174,43),panel)
			tab_button.pressed.connect(func(): open_menu(tab))
		var purse := label("Gold %d    •    Mastery shards %d" % [profile.gold,profile.shards],16,GOLD)
		pos(purse,Rect2(25,122,700,26),panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pos(scroll,Rect2(23,160 if id!="defeat" else 100,724,469 if id!="defeat" else 525),panel)
	menu_box = VBoxContainer.new()
	menu_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_box.add_theme_constant_override("separation",10)
	scroll.add_child(menu_box)
	match id:
		"arsenal": build_arsenal()
		"runes": build_runes()
		"contracts": build_contracts()
		"travel": build_travel()
		"defeat": build_defeat()

func close_menu() -> void:
	if active_menu == "defeat":
		return
	if overlay != null:
		overlay.queue_free()
		overlay = null
	active_menu = ""
	world.playing = true
	pad.release()
	save_now()

func menu_heading(text: String) -> void:
	var l := label(text,18,TEAL)
	l.custom_minimum_size.y = 29
	menu_box.add_child(l)

func menu_row(title: String,description: String,action: String,callback: Callable,disabled: bool=false,tint: Color=TEAL) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",style(Color("1d3941"),12,Color("395a60")))
	menu_box.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",14)
	panel.add_child(row)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(details)
	var name := label(title,18,tint)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(name)
	var body := label(description,14,MUTED)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 414
	details.add_child(body)
	var b := button(action,14,tint.darkened(0.20))
	b.custom_minimum_size = Vector2(170,52)
	b.disabled = disabled
	row.add_child(b)
	b.pressed.connect(callback)

func build_arsenal() -> void:
	menu_heading("Weapons • one active attunement")
	for id in Catalog.WEAPON_ORDER:
		var spec: Dictionary = Catalog.WEAPONS[id]
		var owned := profile.weapons.has(id)
		var current: bool = profile.weapon==id
		var action := "EQUIPPED" if current else ("EQUIP" if owned else "FORGE  %dG" % spec.cost)
		menu_row(spec.name,spec.role+"\n"+spec.description,action,func():
			if profile.choose_weapon(id):
				open_menu("arsenal")
		,current or (not owned and profile.gold<int(spec.cost)),Color(spec.color))
	menu_heading("Gear • armor and charm")
	for id in Catalog.GEAR_ORDER:
		var gear: Dictionary = Catalog.GEAR[id]
		var current: bool = profile.equipment[gear.slot]==id
		var owned := profile.gear_owned.has(id)
		var action := "EQUIPPED" if current else ("EQUIP" if owned else "CRAFT  %dG" % gear.cost)
		menu_row(gear.name,"+%d HP  •  +%d power  •  %s" % [gear.hp,gear.power,gear.rarity],action,func():
			var prior := profile.max_hp()
			if profile.choose_gear(id):
				world.hp = clampf(world.hp+maxi(0,profile.max_hp()-prior),0,profile.max_hp())
				open_menu("arsenal")
		,current or (not owned and profile.gold<int(gear.cost)),Color(gear.color))

func build_runes() -> void:
	menu_heading("Rune mastery • shards increase potency")
	for id in Catalog.SKILL_ORDER:
		var spec: Dictionary = Catalog.SKILLS[id]
		var rank: int = profile.ranks[id]
		var cost := profile.upgrade_cost(id)
		var description := "%s\nPower %d  •  %.2fs cooldown  •  %d energy" % [spec.description,profile.skill_damage(id),profile.skill_cooldown(id),spec.energy]
		menu_row("%s   Rank %d/10" % [spec.name,rank],description,"MAX RANK" if rank>=10 else "ATTUNE  %d" % cost,func():
			if profile.upgrade_skill(id):
				open_menu("runes")
		,rank>=10 or profile.shards<cost,Color(spec.color))

func build_contracts() -> void:
	menu_heading("Field contracts • claim a reward once")
	for q in Catalog.CONTRACTS:
		var count: int = profile.counters[q.counter]
		var done: bool = profile.claimed.has(q.id)
		var eligible: bool = count>=int(q.goal)
		menu_row(q.name,"%s  (%d/%d)\nReward: %d gold + %d shards" % [q.description,mini(count,int(q.goal)),q.goal,q.gold,q.shards],
			"CLAIMED" if done else ("CLAIM" if eligible else "IN PROGRESS"),func():
			if profile.claim_contract(q.id):
				open_menu("contracts")
		,done or not eligible,GOLD if eligible else TEAL)

func build_travel() -> void:
	menu_heading("World gates • progress saved by region")
	for id in Catalog.ZONE_ORDER:
		var spec: Dictionary = Catalog.ZONES[id]
		var current: bool = profile.zone==id
		var locked := profile.level<int(spec.min_level)
		menu_row(spec.name,"%s\nWave %d  •  Level %d required" % [spec.subtitle,profile.unlocked_wave[id],spec.min_level],
			"CURRENT" if current else ("LV %d" % spec.min_level if locked else "TRAVEL"),func():
			if profile.choose_zone(id):
				world.start_zone()
				close_menu()
		,current or locked,Color(spec.accent).lightened(0.30))
	menu_heading("Rules")
	var note := label("Travel rebuilds the field at your last unlocked wave. Unfinished waves restart. Gold, gear, mastery and completed waves persist.",16,MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_box.add_child(note)

func open_defeat() -> void:
	save_now()
	open_menu("defeat")

func build_defeat() -> void:
	menu_heading("Your circuit was overwhelmed.")
	var info := label("Keep your earned gear, gold and mastery. Return to this field at the last unlocked wave with full health and energy.",19,MUTED)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_box.add_child(info)
	var retry := button("RETURN TO FIELD",21,TEAL)
	retry.custom_minimum_size.y = 68
	menu_box.add_child(retry)
	retry.pressed.connect(func():
		world.reset_after_defeat()
		active_menu = ""
		overlay.queue_free()
		overlay = null
		save_now()
	)
