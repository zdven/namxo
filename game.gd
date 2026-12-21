extends Node2D
var hp = 100
var gold = 0
var pos = Vector2(160,400)
var velocity = 0.0
var direction = 0
var enemies = [Vector2(450,400),Vector2(700,400)]
var status: Label
func _ready():
	status = Label.new()
	status.position = Vector2(24,20)
	add_child(status)
	for spec in [["Left",24,450],["Right",120,450],["Jump",650,450],["Attack",780,450]]:
		var b = Button.new()
		b.text = spec[0]
		b.position = Vector2(spec[1],spec[2])
		b.size = Vector2(90,64)
		add_child(b)
		b.button_down.connect(action.bind(spec[0]))
		b.button_up.connect(release.bind(spec[0]))
func action(key):
	match key:
		"Left": direction = -1
		"Right": direction = 1
		"Jump":
			if pos.y >= 400: velocity = -360
		"Attack":
			for i in range(enemies.size()-1,-1,-1):
				if pos.distance_to(enemies[i]) < 100:
					enemies.remove_at(i)
					gold += 10
func release(key):
	if key == "Left" and direction == -1: direction = 0
	if key == "Right" and direction == 1: direction = 0
func _process(dt):
	pos.x = clampf(pos.x + direction * 200 * dt,24,936)
	velocity += 900 * dt
	pos.y = minf(400,pos.y + velocity * dt)
	if pos.y == 400: velocity = 0
	status.text = "namxo   HP %d   Gold %d" % [hp,gold]
	queue_redraw()
func _draw():
	draw_rect(Rect2(0,0,960,540),Color("#141329"))
	draw_rect(Rect2(0,420,960,120),Color("#28253c"))
	draw_rect(Rect2(pos-Vector2(12,32),Vector2(24,32)),Color("#c8c5e7"))
	for e in enemies:
		draw_circle(e-Vector2(0,12),12,Color("#a44b79"))
