extends Node2D
## Original combat simulation and procedural vector world. Coordinates are world-local.
signal notice(message: String)
signal wave_completed(wave: int)
signal player_down
signal level_up(level: int)
const Catalog = preload("res://src/catalog.gd")
const Profile = preload("res://src/profile.gd")
const AREA := Vector2(1860,1200)
const VIEW := Vector2(1280,720)
const CENTER := Vector2(930,600)
var profile: Profile
var rng := RandomNumberGenerator.new()
var player := CENTER
var facing := Vector2.RIGHT
var camera := CENTER
var hp := 110.0
var energy := 100.0
var wave := 1
var foes: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var scenery: Array[Dictionary] = []
var cooldowns: Dictionary = {"strike":0.0,"pulse":0.0,"dash":0.0,"nova":0.0}
var input_vector := Vector2.ZERO
var auto_attack := true
var playing := true
var defeated := false
var intermission := 0.0
var time := 0.0
var grace := 0.0
var font: Font = ThemeDB.fallback_font
var last_weapon: String = "blade"

func configure(value: Profile) -> void:
	profile = value
	rng.randomize()
	start_zone()

func start_zone() -> void:
	wave = int(profile.unlocked_wave[profile.zone])
	player = CENTER
	camera = player
	hp = profile.max_hp()
	energy = 100.0
	playing = true
	defeated = false
	grace = 1.5
	intermission = 0.0
	for key in cooldowns:
		cooldowns[key] = 0.0
	effects.clear()
	build_scenery()
	spawn_wave()
	queue_redraw()

func reset_after_defeat() -> void:
	start_zone()

func build_scenery() -> void:
	scenery.clear()
	var local_rng := RandomNumberGenerator.new()
	local_rng.seed = 90101 + Catalog.ZONE_ORDER.find(profile.zone)*987
	for i in range(185):
		var pos := Vector2(local_rng.randf_range(65,AREA.x-65),local_rng.randf_range(65,AREA.y-65))
		if pos.distance_to(CENTER) < 145:
			continue
		var kind := local_rng.randi_range(0,4)
		scenery.append({"pos":pos,"kind":kind,"size":local_rng.randf_range(0.65,1.3),"angle":local_rng.randf_range(-0.45,0.45)})
		
func spawn_wave() -> void:
	foes.clear()
	var zone: Dictionary = Catalog.ZONES[profile.zone]
	var boss_wave := wave % 4 == 0
	var count := mini(4 + wave,14)
	if boss_wave:
		count = 4 + mini(wave/4,6)
	for i in range(count):
		var type: String = str(zone.enemy)
		if i == 0 and boss_wave:
			type = "boss"
		var info: Dictionary = Catalog.ENEMIES[type]
		var angle := TAU * float(i)/float(count) + rng.randf_range(-0.16,0.16)
		var pos := player + Vector2.from_angle(angle)*rng.randf_range(340.0,485.0)
		pos = pos.clamp(Vector2(60,60),AREA-Vector2(60,60))
		var scale_wave := 1.0 + (wave-1)*0.10
		var max_health := float(info.hp)*float(zone.mult)*scale_wave
		foes.append({"type":type,"pos":pos,"hp":max_health,"max_hp":max_health,
			"delay":rng.randf_range(0.25,1.0),"windup":0.0,"attack_origin":pos,
			"attack_player":player,"hit":0.0,"phase":rng.randf_range(0,TAU),"facing":Vector2.LEFT})
	grace = 1.0
	notice.emit("HERALD WAVE" if boss_wave else "Wave %s • %s intruders" % [wave,foes.size()])

func _physics_process(delta: float) -> void:
	if profile == null:
		return
	delta = minf(delta,0.033)
	queue_redraw()
	if not playing or defeated:
		return
	time += delta
	grace = maxf(0.0,grace-delta)
	energy = minf(100.0,energy+16.0*delta)
	for id in cooldowns:
		cooldowns[id] = maxf(0.0,float(cooldowns[id])-delta)
	if input_vector.length_squared() > 0.001:
		facing = input_vector.normalized()
		player += facing * float(Catalog.WEAPONS[profile.weapon].speed) * delta
	player = player.clamp(Vector2(45,45),AREA-Vector2(45,45))
	camera = camera.lerp(player,1.0-exp(-8.0*delta))
	for i in range(effects.size()-1,-1,-1):
		effects[i].life -= delta
		if float(effects[i].life) <= 0:
			effects.remove_at(i)
	for i in range(foes.size()):
		update_enemy(i,delta)
	if auto_attack and not defeated and float(cooldowns.strike) <= 0 and nearest_enemy(float(Catalog.WEAPONS[profile.weapon].reach)) != -1:
		cast("strike")
	if defeated:
		return
	if foes.is_empty():
		if intermission <= 0:
			return
		intermission -= delta
		if intermission <= 0:
			wave += 1
			spawn_wave()

func update_enemy(i: int, dt: float) -> void:
	var e: Dictionary = foes[i]
	var spec: Dictionary = Catalog.ENEMIES[e.type]
	var pos: Vector2 = e.pos
	var offset := player-pos
	var dist := offset.length()
	var boss: bool = e.type == "boss"
	var rad := 105.0 if boss else 47.0
	e.hit = maxf(0.0,float(e.hit)-dt)
	e.delay = maxf(0.0,float(e.delay)-dt)
	if dist > 1:
		e.facing = offset.normalized()
	if float(e.windup) > 0:
		e.windup = maxf(0.0,float(e.windup)-dt)
		if float(e.windup) <= 0:
			var center: Vector2 = e.attack_player if boss else pos
			if not defeated and player.distance_to(center) <= rad and grace <= 0:
				var scale: float = float(Catalog.ZONES[profile.zone].mult)*(1.0+0.06*(wave-1))
				hp = maxf(0,hp-float(spec.damage)*scale)
				grace = 0.26
				add_fx("text",player,22.0,Color("ff8b8b"),0.6,"−%d" % int(float(spec.damage)*scale))
				if hp <= 0:
					defeated = true
					playing = false
					player_down.emit()
			add_fx("ring",center,rad,Color("ff857c"),0.28)
			e.delay = 1.8 if boss else 1.2
	elif dist <= (245.0 if boss else rad-4.0) and float(e.delay)<=0:
		e.windup = 0.95 if boss else 0.46
		e.attack_player = player
	elif dist > 35.0:
		var move := offset.normalized()*float(spec.speed)
		# Local separation prevents the swarm becoming an unreadable stack.
		for j in range(foes.size()):
			if i == j:
				continue
			var diff: Vector2 = pos - Vector2(foes[j].pos)
			var d := diff.length()
			if d > 0.01 and d < 52.0:
				move += diff.normalized() * (52.0-d)*2.5
		e.pos = (pos+move*dt).clamp(Vector2(36,36),AREA-Vector2(36,36))
	foes[i] = e

func nearest_enemy(max_range: float = INF) -> int:
	var found := -1
	var distance := max_range
	for i in range(foes.size()):
		var d := player.distance_to(Vector2(foes[i].pos))
		if d < distance:
			found = i
			distance = d
	return found

func cast(id: String) -> bool:
	if not playing or defeated or not Catalog.SKILLS.has(id) or intermission > 0:
		return false
	var skill: Dictionary = Catalog.SKILLS[id]
	if float(cooldowns[id]) > 0 or energy < float(skill.energy):
		return false
	var color := Color(skill.color)
	var damage := profile.skill_damage(id)
	var hit_any := false
	match id:
		"strike":
			var reach := float(Catalog.WEAPONS[profile.weapon].reach)
			var i := nearest_enemy(reach)
			if i == -1:
				return false
			var target: Vector2 = foes[i].pos
			facing = (target-player).normalized()
			color = Color(Catalog.WEAPONS[profile.weapon].color)
			add_fx("beam",player,0,color,0.22,"",target)
			if profile.weapon == "blade":
				hit_area(target,62.0,damage)
			elif profile.weapon == "staff":
				hit_area(target,85.0,damage*0.88)
			else:
				damage_enemy(i,damage)
			hit_any = true
		"pulse":
			var i := nearest_enemy(430.0)
			var target: Vector2 = player+facing*105.0 if i == -1 else Vector2(foes[i].pos)
			add_fx("ring",target,135.0,color,0.65)
			add_fx("beam",player,0,color,0.28,"",target)
			hit_area(target,135.0,damage)
			hit_any = true
		"dash":
			var direction := input_vector.normalized() if input_vector.length_squared()>0.001 else facing
			var old := player
			player = (player+direction*205.0).clamp(Vector2(45,45),AREA-Vector2(45,45))
			grace = 0.55
			add_fx("beam",old,0,color,0.48,"",player)
			add_fx("ring",player,80.0,color,0.42)
			for i in range(foes.size()-1,-1,-1):
				var nearest := Geometry2D.get_closest_point_to_segment(Vector2(foes[i].pos),old,player)
				if Vector2(foes[i].pos).distance_to(nearest)<83.0:
					damage_enemy(i,damage)
			hit_any = true
		"nova":
			add_fx("ring",player,275.0,color,1.10)
			add_fx("ring",player,190.0,color,0.85)
			hit_area(player,275.0,damage)
			hit_any = true
	if hit_any:
		energy -= float(skill.energy)
		cooldowns[id] = profile.skill_cooldown(id)
	return hit_any

func hit_area(center: Vector2,radius: float,amount: float) -> void:
	for i in range(foes.size()-1,-1,-1):
		if Vector2(foes[i].pos).distance_to(center) <= radius:
			damage_enemy(i,amount)

func damage_enemy(i: int,amount: float) -> void:
	if i < 0 or i >= foes.size():
		return
	var e: Dictionary = foes[i]
	e.hp -= amount
	e.hit = 0.18
	var pos: Vector2 = e.pos
	add_fx("text",pos,18.0,Color("ffe8bc"),0.65,"%d" % int(amount))
	if float(e.hp) <= 0:
		var spec: Dictionary = Catalog.ENEMIES[e.type]
		var gained := int(float(spec.reward)*float(Catalog.ZONES[profile.zone].gold))
		var levels := profile.defeat_enemy(gained,int(spec.xp),e.type=="boss")
		foes.remove_at(i)
		add_fx("ring",pos,64.0,Color("ffcf80"),0.5)
		add_fx("text",pos+Vector2(0,22),14.0,Color("f4c772"),0.85,"+%d gold" % gained)
		if levels > 0:
			hp = profile.max_hp()
			energy = 100.0
			level_up.emit(profile.level)
		if foes.is_empty():
			profile.finish_wave(wave)
			hp = minf(profile.max_hp(),hp+profile.max_hp()*0.30)
			intermission = 2.8
			wave_completed.emit(wave)
			notice.emit("Circuit cleared • rewards secured")
	else:
		foes[i] = e

func add_fx(kind: String,pos: Vector2,radius: float,color: Color,life: float,message: String="",target: Vector2=Vector2.ZERO) -> void:
	effects.append({"kind":kind,"pos":pos,"radius":radius,"color":color,"life":life,"max_life":life,"message":message,"target":target})

func to_screen(pos: Vector2) -> Vector2:
	return pos-camera+Vector2(640,348)

func draw_oval(at: Vector2, size: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(26):
		var a := TAU*i/26.0
		pts.append(at+Vector2(cos(a)*size.x,sin(a)*size.y))
	draw_colored_polygon(pts,color)

func diamond(at: Vector2, size: Vector2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at+Vector2(0,-size.y),at+Vector2(size.x,0),at+Vector2(0,size.y),at+Vector2(-size.x,0)]),col)

func draw_world() -> void:
	var zone: Dictionary = Catalog.ZONES[profile.zone]
	var bg := Color(zone.color)
	var accent := Color(zone.accent)
	draw_rect(Rect2(Vector2.ZERO,VIEW),bg.darkened(0.58))
	var origin := to_screen(Vector2.ZERO)
	var area_rect := Rect2(origin,AREA)
	draw_rect(area_rect,bg)
	draw_rect(area_rect,accent, false,5.0)
	# Worn paving, engraved circuit lines and a distinct circular central sigil.
	var tile := 76
	for x in range(0,int(AREA.x),tile):
		for y in range(0,int(AREA.y),tile):
			var p := origin+Vector2(x,y)
			if p.x < -tile or p.y < -tile or p.x > VIEW.x or p.y > VIEW.y:
				continue
			var shade := bg.lightened(0.035 if ((x/tile+y/tile)%2)==0 else -0.02)
			draw_rect(Rect2(p,Vector2(tile-1,tile-1)),shade)
			if (x*7+y*13)%5 == 0:
				draw_line(p+Vector2(9,24),p+Vector2(31,20),accent.darkened(0.48),1.0,true)
	var center := to_screen(CENTER)
	draw_circle(center,145.0,bg.lightened(0.08))
	for i in range(3):
		draw_arc(center,106.0+i*18.0,0,TAU,96,Color(accent,0.42),2.5,true)
	for i in range(8):
		var v := Vector2.from_angle(i*TAU/8)
		draw_line(center+v*65,center+v*155,Color(accent,0.52),2.0,true)
		diamond(center+v*165,Vector2(10,6),accent)
	diamond(center,Vector2(34,45),Color(accent,0.48))
	for feature in scenery:
		var p := to_screen(feature.pos)
		if p.x < -75 or p.x>VIEW.x+75 or p.y<-75 or p.y>VIEW.y+75:
			continue
		var s: float = feature.size
		match int(feature.kind):
			0,1:
				if profile.zone == "grove":
					draw_oval(p,Vector2(35,13)*s,Color(0.02,0.05,0.06,0.34))
					draw_rect(Rect2(p+Vector2(-4,-29)*s,Vector2(8,33)*s),Color("5b4b3b"))
					for k in range(3):
						var q := p+Vector2(0,-21-14*k)*s
						draw_colored_polygon(PackedVector2Array([q+Vector2(0,-29)*s,q+Vector2(-33+5*k,16)*s,q+Vector2(33-5*k,16)*s]),accent.darkened(0.44-0.08*k))
					draw_line(p+Vector2(0,-70)*s,p+Vector2(-21,-23)*s,accent.lightened(0.13),2.0)
				else:
					draw_oval(p,Vector2(32,12)*s,Color(0.03,0.03,0.05,0.5))
					draw_colored_polygon(PackedVector2Array([p+Vector2(-27,0)*s,p+Vector2(-12,-40)*s,p+Vector2(9,-63)*s,p+Vector2(22,-20)*s,p+Vector2(26,0)*s]),accent.darkened(0.35))
					draw_colored_polygon(PackedVector2Array([p+Vector2(9,-63)*s,p+Vector2(-1,-20)*s,p+Vector2(-27,0)*s,p+Vector2(-12,-40)*s]),accent.lightened(0.16))
			2:
				draw_oval(p,Vector2(19,8)*s,Color(0.01,0.03,0.04,0.30))
				diamond(p-Vector2(0,6)*s,Vector2(18,11)*s,accent.darkened(0.52))
				draw_line(p+Vector2(-10,-7)*s,p+Vector2(0,-16)*s,accent.darkened(0.15),1.8,true)
			3:
				for k in range(4):
					draw_line(p+Vector2(k*4-8,2)*s,p+Vector2(k*8-13,-10-4*(k%2))*s,accent.darkened(0.18),2.0,true)
			4:
				var twinkle := 0.64+0.22*sin(time*1.7+float(feature.pos.x))
				draw_circle(p,3.5*s,Color(accent,twinkle))
				draw_circle(p,12*s,Color(accent,0.08))
	# Boundary seals
	for x in range(1,10):
		for y in [24.0,AREA.y-24.0]:
			diamond(to_screen(Vector2(AREA.x*x/10,y)),Vector2(8,8),accent)

func draw_enemy(e: Dictionary) -> void:
	var pos := to_screen(e.pos)
	var spec: Dictionary = Catalog.ENEMIES[e.type]
	var rad: float = spec.radius
	var color := Color(spec.color)
	var dark := color.darkened(0.62)
	var boss: bool = e.type == "boss"
	var bob := sin(time*5+float(e.phase))*3.0
	draw_oval(pos+Vector2(0,13),Vector2(rad*1.10,rad*0.48),Color(0.01,0.025,0.035,0.55))
	if float(e.windup)>0:
		var origin := to_screen(e.attack_player) if boss else pos
		var radius := 105.0 if boss else 47.0
		draw_circle(origin,radius,Color(1.0,0.24,0.18,0.15))
		draw_arc(origin,radius,0,TAU,52,Color("f38a7f"),2.5,true)
		draw_arc(origin,radius-5,0,TAU*(1.0-float(e.windup)/(0.95 if boss else 0.46)),48,Color("ffc1a1"),3.0,true)
	var at := pos+Vector2(0,bob-8)
	match str(e.type):
		"mote":
			for sign_dir in [-1,1]:
				var side: float = float(sign_dir)
				draw_colored_polygon(PackedVector2Array([at,at+Vector2(side*30,-22),at+Vector2(side*33,5),at+Vector2(side*13,13)]),dark)
				draw_line(at,at+Vector2(side*23,-13),color,3,true)
			diamond(at,Vector2(17,26),color.darkened(0.12))
			diamond(at+Vector2(0,-8),Vector2(8,10),Color("c4ffed"))
		"crawler":
			for side in [-1,1]:
				for k in range(3):
					var start := at+Vector2(side*11,k*9-8)
					var end := at+Vector2(side*(31+4*k),k*12-9)
					draw_polyline(PackedVector2Array([start,end+Vector2(0,-5),end+Vector2(4,8)]),dark,5.0,true)
			draw_oval(at,Vector2(rad,15),dark)
			diamond(at+Vector2(0,-8),Vector2(19,17),color)
			draw_circle(at+Vector2(0,7),5,Color("fff2b1"))
		"wisp":
			draw_circle(at,29,Color(color,0.13))
			draw_arc(at,25.0,time,TAU+time,36,color,3.0,true)
			draw_colored_polygon(PackedVector2Array([at+Vector2(-18,6),at+Vector2(0,-30),at+Vector2(18,6),at+Vector2(0,23)]),dark)
			diamond(at,Vector2(13,21),color)
			draw_circle(at+Vector2(0,-5),5,Color("f3e6ff"))
		"boss":
			for k in range(6):
				var v := Vector2.from_angle(k*TAU/6+time*0.24)
				diamond(at+v*47,Vector2(10,20),dark)
			draw_circle(at,rad*0.88,dark)
			diamond(at,Vector2(37,48),Color("4b4a60"))
			diamond(at,Vector2(26,38),color.darkened(0.43))
			diamond(at+Vector2(0,-7),Vector2(12,21),Color("ffe6a3"))
			draw_arc(at,rad,0,TAU,48,color,3,true)
	if float(e.hit)>0:
		draw_circle(at,rad*0.7,Color(1,1,1,0.20))
	var bar_size := 74.0 if boss else 44.0
	var bar := Rect2(pos+Vector2(-bar_size/2,-rad-27),Vector2(bar_size,5))
	draw_rect(bar,Color("172022"))
	draw_rect(Rect2(bar.position,Vector2(bar.size.x*float(e.hp)/float(e.max_hp),5)),color)
	if boss:
		draw_string(font,pos+Vector2(-65,-rad-34),"OBSIDIAN HERALD",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("ffe6a3"))

func draw_player() -> void:
	var p := to_screen(player)
	var weapon: Dictionary = Catalog.WEAPONS[profile.weapon]
	var c := Color(weapon.color)
	var body := p+Vector2(0,-15)
	var run := sin(time*13)*5.0 if input_vector.length_squared()>0.001 else 0.0
	draw_oval(p+Vector2(0,10),Vector2(27,10),Color(0.01,0.02,0.03,0.60))
	draw_arc(p,28,0,TAU,36,Color(c,0.55),2,true)
	if grace>0:
		draw_arc(p,33,time*3,time*3+PI,25,Color("9ad8ff"),2.5,true)
	# Original small armored wanderer, naturally proportioned.
	draw_line(body+Vector2(-6,16),p+Vector2(-9,12+run),Color("253341"),8,true)
	draw_line(body+Vector2(6,16),p+Vector2(9,12-run),Color("253341"),8,true)
	draw_colored_polygon(PackedVector2Array([body+Vector2(-11,-5),body+Vector2(11,-5),body+Vector2(15,20),body+Vector2(0,13),body+Vector2(-16,20)]),Color("31495c"))
	draw_line(body+Vector2(-8,3),body+Vector2(-14,9),Color("b3ccc9"),7,true)
	draw_line(body+Vector2(8,3),body+Vector2(14,8),Color("8fa7ac"),7,true)
	diamond(body+Vector2(0,3),Vector2(9,12),c.darkened(0.16))
	draw_circle(body+Vector2(0,-12),8,Color("e3b69d"))
	draw_arc(body+Vector2(0,-13),9,PI,TAU,20,Color("22333f"),5,true)
	draw_line(body+Vector2(-8,-11),body+Vector2(8,-11),Color("617f91"),2,true)
	var hand := p+facing*17+Vector2(0,-14)
	var end := hand+facing*37.0
	match profile.weapon:
		"blade":
			draw_line(hand-facing*10.0,end,Color("584739"),6,true)
			var n := facing.orthogonal()*11.0
			draw_colored_polygon(PackedVector2Array([end+n,end+facing*19,end-n,end-facing*12]),c)
		"bow":
			draw_arc(hand,22.0,facing.angle()-1.0,facing.angle()+1.0,20,c,4.0,true)
			draw_line(hand+Vector2.from_angle(facing.angle()-1)*22,hand+Vector2.from_angle(facing.angle()+1)*22,Color("e9f3e4"),1.5)
		"staff":
			draw_line(hand-facing*20,end,Color("6b7593"),5,true)
			diamond(end,Vector2(10,17),c)
	draw_line(p+facing*30,p+facing*43,Color(c,0.75),2.5,true)

func draw_fx() -> void:
	for fx in effects:
		var alpha := float(fx.life)/float(fx.max_life)
		var p := to_screen(fx.pos)
		var c: Color = fx.color
		c.a = alpha
		match str(fx.kind):
			"ring":
				var r := float(fx.radius)*(0.30+0.70*(1-alpha))
				draw_circle(p,r,Color(c,alpha*0.10))
				draw_arc(p,r,0,TAU,64,c,3.0+3.0*alpha,true)
				for k in range(8):
					var point := p+Vector2.from_angle(TAU*k/8+time)*r
					diamond(point,Vector2(3,7)*alpha,c)
			"beam":
				var target := to_screen(fx.target)
				draw_line(p,target,Color(c,alpha*0.23),20*alpha,true)
				draw_line(p,target,c,5.0*alpha,true)
			"text":
				var at := p+Vector2(-20,-34-45.0*(1.0-alpha))
				draw_string(font,at+Vector2(1,1),fx.message,HORIZONTAL_ALIGNMENT_LEFT,-1,int(fx.radius),Color(0,0,0,alpha*0.75))
				draw_string(font,at,fx.message,HORIZONTAL_ALIGNMENT_LEFT,-1,int(fx.radius),c)

func _draw() -> void:
	if profile == null:
		return
	draw_world()
	# Sort original actor silhouettes by depth.
	var actors: Array[Dictionary] = [{"player":true,"y":player.y}]
	for e in foes:
		actors.append({"player":false,"y":Vector2(e.pos).y,"enemy":e})
	actors.sort_custom(func(a,b): return float(a.y)<float(b.y))
	for actor in actors:
		if actor.player:
			draw_player()
		else:
			draw_enemy(actor.enemy)
	draw_fx()
