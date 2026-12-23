extends SceneTree
## Run: godot --headless --path . --script res://tests/test_suite.gd
const Profile = preload("res://src/profile.gd")
const World = preload("res://src/combat_world.gd")
const Catalog = preload("res://src/catalog.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, title: String) -> void:
	checks += 1
	if condition:
		print("PASS: ",title)
	else:
		failures += 1
		push_error("FAIL: "+title)

func run() -> void:
	test_profile()
	await test_combat()
	await test_ui()
	print("RESULT: %d checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)

func test_profile() -> void:
	var p := Profile.new()
	check(p.level==1 and p.max_hp()==110,"new profile")
	check(not p.choose_zone("vault"),"locked region access")
	check(not p.choose_weapon("bow"),"weapon cannot be purchased without gold")
	check(not p.upgrade_skill("pulse"),"insufficient shards block upgrade")
	p.gold=500
	p.shards=40
	check(p.choose_weapon("bow") and p.gold==370,"weapon acquisition spends correct gold")
	check(p.choose_weapon("blade") and p.choose_weapon("bow") and p.gold==370,"owned weapon equips without repeat payment")
	check(p.choose_gear("amber") and p.max_hp()==144,"armor grants HP")
	var base := p.skill_damage("pulse")
	var before := p.shards
	check(p.upgrade_skill("pulse") and p.ranks.pulse==2 and p.shards==before-4 and p.skill_damage("pulse")>base,"rune attunement affects damage and balance")
	for i in range(10):
		p.defeat_enemy(3,15,false)
	check(p.level>=2 and p.counters.kills==10,"combat reward and multi-level XP")
	check(not p.claim_contract("first_light"),"claim blocked until contract complete")
	p.defeat_enemy(3,10,false)
	p.defeat_enemy(3,10,false)
	check(p.claim_contract("first_light"),"completed contract claim")
	check(not p.claim_contract("first_light"),"contract duplicate claim blocked")
	p.finish_wave(2)
	check(p.unlocked_wave.grove==3,"wave unlock tracks highest cleared wave")
	p.finish_wave(1)
	check(p.unlocked_wave.grove==3,"wave progress never rolls backward")
	p.add_xp(500)
	check(p.choose_zone("quarry"),"zone unlock at required level")
	p.save_path="user://rune_circuit_test_%d.json" % Time.get_ticks_usec()
	check(p.save(),"write save file")
	var restored := Profile.new()
	restored.save_path=p.save_path
	check(restored.load_profile(),"load valid profile")
	check(restored.serialize()==p.serialize(),"JSON round-trip all progression")
	p.gold+=1
	check(p.save() and restored.load_profile() and restored.gold==p.gold,"atomic replacement of existing save")
	var f := FileAccess.open(p.save_path,FileAccess.WRITE)
	f.store_string("{bad json")
	f.close()
	check(not restored.load_profile(),"malformed save rejected")
	DirAccess.remove_absolute(p.save_path)

func test_combat() -> void:
	var p := Profile.new()
	var w := World.new()
	w.configure(p)
	root.add_child(w)
	w.set_physics_process(false)
	check(w.foes.size()==5 and w.wave==1,"initial wave")
	w.auto_attack=false
	var target := w.player+Vector2(50,0)
	w.foes[0].pos=target
	var old_hp := float(w.foes[0].hp)
	check(w.cast("strike") and float(w.foes[0].hp)<old_hp,"basic strike damages in-range enemy")
	check(not w.cast("strike"),"cooldown enforces rate limit")
	w.cooldowns.strike=0
	for e in w.foes:
		e.pos=w.player+Vector2(500,0)
	check(not w.cast("strike"),"out-of-range strike rejected")
	w.foes[0].pos=w.player+Vector2(60,0)
	w.energy=0
	check(not w.cast("pulse"),"energy gate prevents casting")
	w.energy=100
	check(w.cast("pulse") and w.energy==88,"area rune spends energy")
	var old_position := w.player
	w.input_vector=Vector2.RIGHT
	check(w.cast("dash") and w.player.distance_to(old_position)>180 and w.grace>0,"dash movement and brief invulnerability")
	w.player=Vector2(1810,1100)
	w.facing=Vector2.RIGHT
	w.cooldowns.dash=0
	w.energy=100
	check(w.cast("dash") and w.player.x<=World.AREA.x-45,"dash cannot cross arena boundary")
	w.player=World.CENTER
	w.input_vector=Vector2.ZERO
	w.start_zone()
	w.auto_attack=false
	w.grace=0
	w.foes[0].pos=w.player+Vector2(15,0)
	w.foes[0].delay=0
	var hp_before := w.hp
	w.update_enemy(0,0.1)
	check(float(w.foes[0].windup)>0,"enemy attack has telegraph")
	w.update_enemy(0,0.6)
	check(w.hp<hp_before,"telegraphed enemy attack causes damage")
	w.foes.resize(1)
	w.foes[0].hp=1
	w.damage_enemy(0,100)
	check(w.foes.is_empty() and w.intermission>0 and p.unlocked_wave.grove==2,"last enemy triggers wave progression")
	w.intermission=0.01
	w._physics_process(0.02)
	check(w.wave==2 and not w.foes.is_empty(),"intermission spawns next wave")
	w.wave=4
	w.spawn_wave()
	check(w.foes[0].type=="boss","every fourth wave creates a boss")
	w.foes[0].hp=1
	w.damage_enemy(0,9999)
	check(p.counters.bosses==1,"boss reward recorded")
	w.hp=1
	w.grace=0
	w.foes[0].pos=w.player+Vector2(10,0)
	w.foes[0].windup=0.1
	w.update_enemy(0,0.2)
	check(w.defeated and not w.playing and w.hp==0,"player defeat halts combat")
	w.reset_after_defeat()
	check(w.playing and not w.defeated and w.hp==p.max_hp(),"defeat retry restores health")
	w.queue_free()
	await process_frame

func test_ui() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var app = scene.instantiate()
	app.profile.save_path = "user://rune_circuit_ui_test_%d.json" % Time.get_ticks_usec()
	root.add_child(app)
	await process_frame
	check(app.buttons.size()==4 and app.pad!=null,"mobile HUD and four rune controls constructed")
	check(app.ui.size.x>=1200 and app.ui.size.y>=680,"landscape logical viewport")
	# Exercise all menus on actual scene.
	for id in ["arsenal","runes","contracts","travel"]:
		app.open_menu(id)
		await process_frame
		check(app.active_menu==id and not app.world.playing and app.menu_box.get_child_count()>2,"menu "+id+" opens with content")
		app.close_menu()
		await process_frame
		check(app.active_menu.is_empty() and app.world.playing,"menu "+id+" resumes combat")
	var key := InputEventKey.new()
	key.physical_keycode=KEY_M
	key.pressed=true
	app._unhandled_key_input(key)
	check(app.active_menu=="travel","keyboard travel shortcut")
	app.close_menu()
	var ev := InputEventScreenTouch.new()
	ev.index=3
	ev.pressed=true
	ev.position=app.pad.get_global_rect().get_center()+Vector2(45,0)
	app.pad._input(ev)
	check(app.pad.finger==3 and app.pad.value.x>0.5,"virtual joystick captures touch ID")
	var cast_touch := InputEventScreenTouch.new()
	cast_touch.index=7
	cast_touch.pressed=true
	cast_touch.position=app.buttons.nova.get_global_rect().get_center()
	app.world.energy=100
	app._input(cast_touch)
	check(app.touch_casts.has(7) and app.world.energy<100 and app.pad.finger==3,"second touch casts while joystick remains active")
	cast_touch.pressed=false
	app._input(cast_touch)
	check(not app.touch_casts.has(7),"cast touch releases")
	ev.pressed=false
	app.pad._input(ev)
	check(app.pad.value==Vector2.ZERO,"joystick releases")
	app.open_defeat()
	await process_frame
	check(app.active_menu=="defeat","defeat overlay")
	app.save_now()
	DirAccess.remove_absolute(app.profile.save_path)
	app.queue_free()
	await process_frame
