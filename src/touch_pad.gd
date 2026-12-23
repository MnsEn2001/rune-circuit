extends Control
## Dedicated touch ID keeps aiming/casting independent from movement.
var value := Vector2.ZERO
var finger := -1
var mouse_held := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process_input(true)

func center() -> Vector2:
	return size*0.5

func update_vector(global_point: Vector2) -> void:
	var local_point := get_global_transform_with_canvas().affine_inverse()*global_point
	value = ((local_point-center())/57.0).limit_length()
	queue_redraw()

func release() -> void:
	finger = -1
	mouse_held = false
	value = Vector2.ZERO
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		release()
		return
	if event is InputEventScreenTouch:
		if event.pressed and finger == -1 and get_global_rect().has_point(event.position):
			finger = event.index
			update_vector(event.position)
		elif not event.pressed and event.index == finger:
			release()
	elif event is InputEventScreenDrag and event.index == finger:
		update_vector(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and finger == -1:
		if event.pressed and get_global_rect().has_point(event.position):
			mouse_held = true
			update_vector(event.position)
		elif not event.pressed:
			release()
	elif event is InputEventMouseMotion and mouse_held and finger == -1:
		update_vector(event.position)

func _draw() -> void:
	var c := center()
	draw_circle(c,76,Color("142a32bd"))
	draw_arc(c,76,0,TAU,60,Color("638b8a"),2,true)
	draw_arc(c,53,0,TAU,48,Color("456460"),1,true)
	for i in range(4):
		var ang := i*PI/2
		var tip := c+Vector2.from_angle(ang)*70
		draw_line(tip,tip-Vector2.from_angle(ang)*10,Color("88ada9"),3,true)
	var k := c+value*47
	draw_circle(k,29,Color("375761"))
	draw_circle(k,24,Color("699b97"))
	draw_arc(k,28,0,TAU,40,Color("b7e3d8"),2,true)
	var f := ThemeDB.fallback_font
	draw_string(f,c+Vector2(-23,100),"MOVE",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("b1c5c5"))
