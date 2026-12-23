extends Control
const World = preload("res://src/combat_world.gd")
var world: World

func _process(_dt: float) -> void:
	queue_redraw()

func _draw() -> void:
	if world == null:
		return
	var inset := Rect2(Vector2(5,5),size-Vector2(10,10))
	draw_rect(inset,Color("163039"))
	draw_rect(inset,Color("365b61"),false,1.5)
	var mid := inset.position+inset.size*0.5
	draw_circle(mid,14,Color("35585d"))
	draw_arc(mid,21,0,TAU,32,Color("618d90"),1,true)
	for enemy in world.foes:
		draw_circle(inset.position+Vector2(enemy.pos)/World.AREA*inset.size,3.8 if enemy.type=="boss" else 2.7,Color("f2ac78") if enemy.type=="boss" else Color("d68179"))
	draw_circle(inset.position+world.player/World.AREA*inset.size,4.5,Color("9df4d9"))
