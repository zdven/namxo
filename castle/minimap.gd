extends Control

var game: Node

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(116,76)

func _draw() -> void:
	if not is_instance_valid(game) or not is_instance_valid(game.player):
		return
	var box := Rect2(Vector2.ZERO,Vector2(size.x,size.y))
	draw_rect(box,Color("#12172df4"))
	draw_rect(box,Color("#9a9dc4a8"),false,1.4)
	var rooms := [Rect2(12,24,89,39),Rect2(39,8,36,18)] if game.scene_name=="castle" else [Rect2(23,9,66,55)]
	for r: Rect2 in rooms:
		draw_rect(r,Color("#546085b1"))
		draw_rect(r,Color("#777eaf"),false,1.1)
	var p: Vector3 = game.player.position
	draw_circle(Vector2(clampf(57+p.x*4.54,13,100),clampf(40+p.z*2.43,12,62)),4.1,Color("#92eafe"))
	for e: Dictionary in game.foes:
		if e["hp"] > 0:
			var q: Vector3 = e["node"].position
			draw_circle(Vector2(clampf(57+q.x*4.54,13,100),clampf(40+q.z*2.43,12,62)),2.5,Color("#f0778d"))
