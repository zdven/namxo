extends Node2D
const ATLAS = preload("res://art/atlas.png")
const MOON = preload("res://art/moon.png")
const MOUNTAINS = preload("res://art/mountains.png")
const GRAVEYARD = preload("res://art/graveyard.png")
const TILES = preload("res://art/tiles.png")
const FRAMES = {
	"enemy-death-1": Rect2(830,2,44,52),
	"enemy-death-2": Rect2(784,2,44,52),
	"enemy-death-3": Rect2(692,2,44,52),
	"enemy-death-4": Rect2(738,2,44,52),
	"enemy-death-5": Rect2(646,2,44,52),
	"ghost-halo-1": Rect2(716,178,37,65),
	"ghost-halo-2": Rect2(794,178,37,65),
	"ghost-halo-3": Rect2(833,178,37,65),
	"ghost-halo-4": Rect2(755,178,37,65),
	"hell-gato-1": Rect2(296,56,96,53),
	"hell-gato-2": Rect2(198,56,96,53),
	"hell-gato-3": Rect2(100,56,96,53),
	"hell-gato-4": Rect2(2,56,96,53),
	"hero-attack-1": Rect2(496,56,100,59),
	"hero-attack-2": Rect2(614,117,100,59),
	"hero-attack-3": Rect2(512,117,100,59),
	"hero-attack-4": Rect2(716,117,100,59),
	"hero-attack-5": Rect2(410,117,100,59),
	"hero-crouch": Rect2(206,117,100,59),
	"hero-hurt": Rect2(104,117,100,59),
	"hero-idle-1": Rect2(308,117,100,59),
	"hero-idle-2": Rect2(104,178,100,59),
	"hero-idle-3": Rect2(614,178,100,59),
	"hero-idle-4": Rect2(512,178,100,59),
	"hero-jump-1": Rect2(2,178,100,59),
	"hero-jump-2": Rect2(206,178,100,59),
	"hero-jump-3": Rect2(410,178,100,59),
	"hero-jump-4": Rect2(308,178,100,59),
	"hero-run-1": Rect2(818,117,100,59),
	"hero-run-2": Rect2(802,56,100,59),
	"hero-run-3": Rect2(394,56,100,59),
	"hero-run-4": Rect2(2,117,100,59),
	"hero-run-5": Rect2(598,56,100,59),
	"hero-run-6": Rect2(700,56,100,59),
	"skeleton-clothed-1": Rect2(48,2,44,52),
	"skeleton-clothed-2": Rect2(186,2,44,52),
	"skeleton-clothed-3": Rect2(140,2,44,52),
	"skeleton-clothed-4": Rect2(232,2,44,52),
	"skeleton-clothed-5": Rect2(94,2,44,52),
	"skeleton-clothed-6": Rect2(2,2,44,52),
	"skeleton-clothed-7": Rect2(278,2,44,52),
	"skeleton-clothed-8": Rect2(370,2,44,52),
	"skeleton-rise-clothed-1": Rect2(508,2,44,52),
	"skeleton-rise-clothed-2": Rect2(462,2,44,52),
	"skeleton-rise-clothed-3": Rect2(554,2,44,52),
	"skeleton-rise-clothed-4": Rect2(416,2,44,52),
	"skeleton-rise-clothed-5": Rect2(324,2,44,52),
	"skeleton-rise-clothed-6": Rect2(600,2,44,52)
}
const GROUND = 420.0
const WORLD = 2880.0
const PLATFORMS = [Rect2(350,330,160,32),Rect2(570,265,128,32),Rect2(930,340,160,32),Rect2(1400,310,160,32),Rect2(1930,330,160,32)]
var screen = "menu"
var previous = "menu"
var ui: Control
var status: Label
var hpbar: ProgressBar
var mpbar: ProgressBar
var pos = Vector2(160,420)
var vel = Vector2.ZERO
var cam = 0.0
var facing = 1.0
var axis = 0.0
var stick = Vector2.ZERO
var finger = -1
var grounded = true
var hp = 100
var maxhp = 100
var mp = 50.0
var gold = 250
var xp = 0
var level = 1
var atk = 15
var defense = 10
var potions = 5
var shards = 0
var kills = 0
var upgraded = 0
var claimed = false
var sword = false
var player_name = "Traveler"
var enemies = []
var time = 0.0
var elapsed = 0.0
var attack = 0.0
var dash_time = 0.0
var hurt = 0.0
var message = ""
var notice = 0.0
var tab = 0
var fps = 60
var dialog = 0
func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var layer = CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.size = Vector2(960,540)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	load_save()
	open("menu")
func save():
	var c = ConfigFile.new()
	for k in ["gold","xp","level","maxhp","atk","defense","potions","shards","upgraded","claimed","sword","player_name","fps"]:
		c.set_value("save",k,get(k))
	c.save("user://namxo.cfg")
func load_save():
	var c = ConfigFile.new()
	if c.load("user://namxo.cfg") == OK:
		for k in c.get_section_keys("save"):
			set(k,c.get_value("save",k))
	hp = maxhp
	Engine.max_fps = fps
func start():
	pos = Vector2(160,420)
	vel = Vector2.ZERO
	cam = 0
	hp = maxhp
	mp = 50
	kills = 0
	elapsed = 0
	attack = 0
	dash_time = 0
	enemies.clear()
	for i in range(7):
		enemies.append({"x":600.0+i*300,"hp":35+i*5,"max":35+i*5,"dir":-1.0,"cool":0.0})
	open("game")
func box(color: Color, border: Color, radius: int = 8) -> StyleBoxFlat:
	var b = StyleBoxFlat.new()
	b.bg_color = color
	b.border_color = border
	b.set_border_width_all(1)
	b.set_corner_radius_all(radius)
	return b
func label_at(t: String,x: float,y: float,w: float,h: float,n: int = 20,p: Control = null) -> Label:
	var l = Label.new()
	l.text = t
	l.position = Vector2(x,y)
	l.size = Vector2(w,h)
	l.add_theme_font_size_override("font_size",n)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(p if p != null else ui).add_child(l)
	return l
func center(t: String,y: float,n: int,p: Control = null,w: float = 960):
	var l = label_at(t,0,y,w,60,n,p)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
func button(t: String,x: float,y: float,w: float,h: float,cb: Callable,p: Control = null,n: int = 18):
	var b = Button.new()
	b.text = t
	b.position = Vector2(x,y)
	b.size = Vector2(w,h)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",n)
	b.add_theme_stylebox_override("normal",box(Color("#292b46"),Color("#686d95")))
	b.add_theme_stylebox_override("hover",box(Color("#454a70"),Color("#a8b1ef")))
	b.add_theme_stylebox_override("pressed",box(Color("#606a9d"),Color("#b9c3ff")))
	b.pressed.connect(cb)
	(p if p != null else ui).add_child(b)
func panel(t: String,w: float = 640,h: float = 430) -> Panel:
	var p = Panel.new()
	p.position = Vector2((960-w)/2,(540-h)/2)
	p.size = Vector2(w,h)
	p.add_theme_stylebox_override("panel",box(Color("#151622"),Color("#8386a3"),10))
	ui.add_child(p)
	label_at(t,24,12,w-100,45,27,p)
	button("×",w-55,12,42,40,close,p,24)
	return p
func go(t: String):
	previous = screen
	open(t)
func close():
	open(previous)
func bar(x: float,y: float,w: float,h: float,c: Color) -> ProgressBar:
	var b = ProgressBar.new()
	b.position = Vector2(x,y)
	b.size = Vector2(w,h)
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background",box(Color("#101421"),Color("#7981a7"),3))
	b.add_theme_stylebox_override("fill",box(c,c,3))
	ui.add_child(b)
	return b
func open(t: String):
	for c in ui.get_children():
		ui.remove_child(c)
		c.queue_free()
	status = null
	finger = -1
	axis = 0
	stick = Vector2.ZERO
	screen = t
	match t:
		"menu":
			var logo = TextureRect.new()
			logo.texture = preload("res://art/boot.png")
			logo.position = Vector2(245,0)
			logo.size = Vector2(470,205)
			logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ui.add_child(logo)
			center("by xzsync",180,16)
			button("PLAY",365,220,230,43,start)
			button("SETTINGS",365,272,230,43,go.bind("settings"))
			button("SHOP",365,324,230,43,go.bind("shop"))
			button("QUIT",365,376,230,43,func(): get_tree().quit())
			label_at("namxo  •  v0.2.0",20,500,400,30,16)
			label_at("zaidev & reyy",765,500,180,30,16)
		"game":
			status = label_at("",82,7,660,40,18)
			hpbar = bar(82,49,220,13,Color("#c52c51"))
			mpbar = bar(82,67,220,10,Color("#328fe4"))
			button("Ⅱ",895,12,50,49,go.bind("pause"),null,25)
			for i in range(6):
				var names = ["BAG","HERO","QUEST","MAP","SHOP","ARIA"]
				var dest = ["inventory","character","quests","map","shop","dialog"]
				button(names[i],14+i*81,95,76,37,go.bind(dest[i]),null,14)
			button("POTION",861,236,86,49,potion,null,15)
			button("SLASH",807,349,90,73,strike.bind(false),null,18)
			button("SKILL",713,347,83,67,strike.bind(true),null,16)
			button("DASH",723,440,82,67,dash,null,17)
			button("JUMP",865,437,80,73,jump,null,17)
			update_hud()
		"pause":
			var p = panel("PAUSED",360,370)
			button("RESUME",65,77,230,50,close,p)
			button("SETTINGS",65,136,230,50,open.bind("settings"),p)
			button("MAIN MENU",65,195,230,50,open.bind("menu"),p)
			button("QUIT",65,254,230,50,func(): get_tree().quit(),p)
		"inventory":
			var p = panel("INVENTORY",640,430)
			for i in range(3):
				button(["ITEMS","EQUIPMENT","MATERIALS"][i],20+i*200,65,190,40,set_tab.bind(i),p,16)
			var items = ["Potion × "+str(potions),"Gold "+str(gold)] if tab == 0 else (["Traveler sword", "Rare sword" if sword else "Locked"] if tab == 1 else ["Magic shard × "+str(shards)])
			for i in range(15):
				var txt = str(items[i]) if i < items.size() else "—"
				button(txt,20+(i%5)*120,115+int(i/5)*84,112,75,potion if i == 0 and tab == 0 else tell.bind(txt),p,14)
			label_at("Capacity: "+str(items.size())+" / 50",24,382,300,35,18,p)
			button("SORT",490,382,125,37,set_tab.bind(0),p,15)
		"character":
			var p = panel("CHARACTER",620,430)
			var art = TextureRect.new()
			var tex = AtlasTexture.new()
			tex.atlas = ATLAS
			tex.region = FRAMES["hero-idle-1"]
			art.texture = tex
			art.position = Vector2(15,80)
			art.size = Vector2(250,220)
			art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			p.add_child(art)
			label_at("Name: "+player_name+"\nLevel: "+str(level)+"\nHP: "+str(hp)+"/"+str(maxhp)+"\nMP: "+str(int(mp))+"/50\nATK: "+str(atk)+"\nDEF: "+str(defense)+"\nEXP: "+str(xp)+"/100",280,80,310,240,21,p)
			label_at("SKILLS  /  Slash  •  Arcane  •  Dash",22,313,570,35,19,p)
			button("UPGRADE",24,365,270,44,open.bind("upgrade"),p)
			button("CHANGE NAME",312,365,280,44,open.bind("name"),p)
		"name":
			var p = panel("CHARACTER NAME",480,240)
			var e = LineEdit.new()
			e.text = player_name
			e.max_length = 18
			e.position = Vector2(25,80)
			e.size = Vector2(430,48)
			p.add_child(e)
			button("SAVE",25,152,430,45,save_name.bind(e),p)
		"quests":
			var p = panel("QUESTS",650,420)
			label_at("MAIN QUEST\nThe Lost Village\nDefeat seven shadows.  "+str(kills)+"/7\nReward: 500 gold",24,72,600,135,22,p)
			button("CLAIM",475,173,145,40,claim,p)
			label_at("SIDE QUEST\nStronger Together\nUpgrade your character.  "+str(mini(upgraded,1))+"/1",24,244,600,100,22,p)
			button("UPGRADE",460,350,160,44,open.bind("upgrade"),p)
		"map":
			var p = panel("MAP  /  Dark Forest",670,390)
			label_at("Moon Gate      Forgotten Ruins      Shadow Keep",26,77,620,40,20,p)
			for i in range(9):
				var q = Panel.new()
				q.position = Vector2(30+i*66,145+sin(i*1.2)*35)
				q.size = Vector2(65,65)
				q.add_theme_stylebox_override("panel",box(Color("#373e60"),Color("#737da6")))
				p.add_child(q)
			label_at("◆",30+pos.x/WORLD*570,145,35,40,30,p).add_theme_color_override("font_color",Color("#5de5ff"))
			label_at("◆ Player    ◇ Portal    ● Enemy",30,280,600,45,21,p)
		"shop":
			var p = panel("SHOP  /  "+str(gold)+" GOLD",640,410)
			for i in range(3):
				label_at(["Healing potion  +35 HP","Magic shard","Rare sword  +10 ATK"][i],24,83+i*96,380,55,22,p)
				button(["50 G","100 G","500 G"][i]+"  BUY",416,83+i*96,198,50,buy.bind(i),p)
		"upgrade":
			var p = panel("UPGRADE",640,410)
			for i in range(3):
				label_at(["Health  +50 HP","Attack  +5 ATK","Defence  +5 DEF"][i],24,83+i*96,350,55,22,p)
				button("500 G  UPGRADE",385,83+i*96,230,50,upgrade.bind(i),p,16)
		"settings":
			var p = panel("SETTINGS",580,320)
			label_at("FPS limit",25,80,230,50,23,p)
			button(str(fps)+" FPS",290,80,260,48,toggle_fps,p)
			button("APPLY",290,235,260,48,apply_settings,p)
		"dialog":
			var p = panel("ARIA",700,250)
			label_at(["Be careful out there...","The darkness is getting stronger.","Defeat the shadows and recover the magic shards."][dialog],26,80,650,70,23,p)
			button("NEXT  ›",495,175,180,48,next_dialog,p)
		"victory":
			var p = panel("VICTORY",520,350)
			center("You cleared the stage!",72,25,p,520)
			center("+500 GOLD  •  +100 EXP",140,24,p,520)
			center("Rare sword obtained",195,20,p,520)
			button("CONTINUE",130,273,260,48,open.bind("menu"),p)
		"dead":
			var p = panel("GAME OVER",460,330)
			center("You were defeated...",70,23,p,460)
			button("RETRY",105,155,250,48,start,p)
			button("MAIN MENU",105,215,250,48,open.bind("menu"),p)
	queue_redraw()
func set_tab(i: int):
	tab = i
	open("inventory")
func save_name(e: LineEdit):
	player_name = e.text.strip_edges()
	if player_name.is_empty():
		player_name = "Traveler"
	save()
	open("character")
func toggle_fps():
	fps = 30 if fps == 60 else 60
	Engine.max_fps = fps
	open("settings")
func apply_settings():
	save()
	close()
func next_dialog():
	dialog += 1
	if dialog > 2:
		dialog = 0
		close()
	else:
		open("dialog")
func tell(t: String):
	message = t
	notice = 2.5
func claim():
	if kills < 7 or claimed:
		tell("Quest incomplete or already claimed")
		return
	claimed = true
	gold += 500
	save()
	tell("Quest reward claimed")
func buy(i: int):
	var cost = [50,100,500][i]
	if gold < cost or (i == 2 and sword):
		tell("Not enough gold or already owned")
		return
	gold -= cost
	match i:
		0: potions += 1
		1: shards += 1
		2:
			sword = true
			atk += 10
	save()
	open("shop")
	tell("Purchase complete")
func upgrade(i: int):
	if gold < 500:
		tell("Not enough gold")
		return
	gold -= 500
	upgraded += 1
	match i:
		0:
			maxhp += 50
			hp = maxhp
		1: atk += 5
		2: defense += 5
	save()
	tell("Upgrade complete")
func potion():
	if potions > 0 and hp < maxhp:
		potions -= 1
		hp = mini(maxhp,hp+35)
		save()
		tell("+35 HP")
		if screen == "inventory":
			open("inventory")
	else:
		tell("No potion needed or available")
func update_hud():
	if is_instance_valid(status):
		status.text = "%s   Lv.%d   %d/%d HP    %d G    %02d:%02d" % [player_name,level,hp,maxhp,gold,int(elapsed/60),int(elapsed)%60]
		hpbar.max_value = maxhp
		hpbar.value = hp
		mpbar.max_value = 50
		mpbar.value = mp
func jump():
	if grounded and screen == "game":
		vel.y = -470
		grounded = false
func dash():
	if mp >= 8 and dash_time <= 0:
		mp -= 8
		dash_time = 0.2
		hurt = 0.25
func add_xp(n: int):
	xp += n
	while xp >= 100:
		xp -= 100
		level += 1
		atk += 2
		maxhp += 10
		hp = maxhp
func strike(power: bool):
	if screen != "game" or attack > 0 or (power and mp < 12):
		return
	if power:
		mp -= 12
	attack = 0.42
	for i in range(enemies.size()-1,-1,-1):
		var e = enemies[i]
		if absf(e.x-pos.x) < (175 if power else 100) and absf(GROUND-pos.y) < 65 and (e.x-pos.x)*facing > -30:
			e.hp -= atk+(20 if power else 0)
			e.x += facing*20
			if e.hp <= 0:
				enemies.remove_at(i)
				kills += 1
				gold += 60
				shards += 1
				add_xp(20)
				tell("+60 Gold  •  Magic shard")
	if enemies.is_empty():
		gold += 500
		add_xp(100)
		if not sword:
			sword = true
			atk += 10
		previous = "menu"
		open("victory")
	save()
func move_stick(p: Vector2):
	stick = (p-Vector2(110,440)).limit_length(55)
	axis = stick.x/55
func _input(e):
	if screen != "game":
		return
	if e is InputEventScreenTouch:
		if e.pressed and e.position.x < 220 and e.position.y > 310:
			finger = e.index
			move_stick(e.position)
			get_viewport().set_input_as_handled()
		elif not e.pressed and finger == e.index:
			finger = -1
			axis = 0
			stick = Vector2.ZERO
			get_viewport().set_input_as_handled()
		elif e.pressed and e.position.x > 710 and e.position.y > 345:
			if e.position.y > 432:
				if e.position.x > 850: jump()
				else: dash()
			elif e.position.x > 805: strike(false)
			else: strike(true)
			get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and e.index == finger:
		move_stick(e.position)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_SPACE: jump()
			KEY_J: strike(false)
			KEY_K: strike(true)
			KEY_SHIFT: dash()
			KEY_ESCAPE: go("pause")
func _physics_process(dt):
	time += dt
	notice = maxf(0,notice-dt)
	if screen == "game":
		elapsed += dt
		attack = maxf(0,attack-dt)
		dash_time = maxf(0,dash_time-dt)
		hurt = maxf(0,hurt-dt)
		mp = minf(50,mp+dt*3)
		var a = axis
		if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A): a = -1
		if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D): a = 1
		if absf(a)>0.12: facing = signf(a)
		vel.x = move_toward(vel.x,facing*650 if dash_time>0 else a*215,dt*1400)
		var old_y = pos.y
		vel.y += 1050*dt
		pos += vel*dt
		pos.x = clampf(pos.x,24,WORLD-24)
		grounded = false
		for p in PLATFORMS:
			if vel.y>=0 and old_y<=p.position.y and pos.y>=p.position.y and pos.x>=p.position.x and pos.x<=p.end.x:
				pos.y = p.position.y
				vel.y = 0
				grounded = true
		if pos.y>=GROUND:
			pos.y = GROUND
			vel.y = 0
			grounded = true
		cam = lerpf(cam,clampf(pos.x-390,0,WORLD-960),minf(1,dt*6))
		for e in enemies:
			e.cool = maxf(0,e.cool-dt)
			if absf(e.x-pos.x)<260:
				e.dir = signf(pos.x-e.x)
				e.x += e.dir*54*dt
			if absf(e.x-pos.x)<38 and absf(pos.y-GROUND)<40 and hurt<=0 and e.cool<=0:
				e.cool = 1.1
				hurt = 0.7
				hp = maxi(0,hp-maxi(3,17-defense))
				if hp == 0:
					previous = "menu"
					open("dead")
					break
		update_hud()
	queue_redraw()
func bg(tex: Texture2D,offset: float,y: float,h: float,tint: Color):
	var w = maxf(960,h*float(tex.get_width())/float(tex.get_height()))
	var x = -fposmod(offset,w)
	draw_texture_rect(tex,Rect2(x,y,w,h),false,tint)
	draw_texture_rect(tex,Rect2(x+w,y,w,h),false,tint)
func tile(id: int,p: Vector2):
	var i = id-1
	draw_texture_rect_region(TILES,Rect2(p,Vector2(32,32)),Rect2((i%28)*16,int(i/28)*16,16,16),Color("#bac3eb"))
func sprite(n: String,p: Vector2,d: float = 1,z: float = 1.7,c: Color = Color.WHITE):
	var src: Rect2 = FRAMES[n]
	var s = src.size*z
	draw_set_transform(p,0,Vector2(d,1))
	draw_texture_rect_region(ATLAS,Rect2(-s.x/2,-s.y,s.x,s.y),src,c)
	draw_set_transform(Vector2.ZERO)
func _draw():
	var xcam = 0.0 if screen == "menu" else cam
	draw_rect(Rect2(0,0,960,540),Color("#15152b"))
	bg(MOON,xcam*0.06,0,540,Color("#a4a2dc"))
	bg(MOUNTAINS,xcam*0.18,20,450,Color("#8d8fc5"))
	bg(GRAVEYARD,xcam*0.42,80,340,Color("#a0a0d3"))
	for i in range(48):
		var x = fposmod(i*137.0+time*(9+i%6),1000)-20
		var y = 100+fposmod(i*83.0+sin(time+i)*15,310)
		draw_circle(Vector2(x,y),1.4,Color(0.55,0.7,1,0.3+0.2*sin(time+i)))
	for i in range(90):
		var x = i*32-xcam
		if x < -32 or x > 960: continue
		tile(71+i%2,Vector2(x,GROUND))
		for j in range(1,4):
			tile(99+i%2,Vector2(x,GROUND+j*32))
	for p in PLATFORMS:
		for i in range(int(p.size.x/32)):
			tile(71+i%2,Vector2(p.position.x+i*32-xcam,p.position.y))
	if screen == "menu":
		sprite("hero-idle-"+str(1+int(time*5)%4),Vector2(795,420),-1,3.0)
		draw_rect(Rect2(0,0,960,540),Color(0.03,0.03,0.08,0.32))
	else:
		for e in enemies:
			var ep = Vector2(e.x-xcam,GROUND)
			sprite("skeleton-clothed-"+str(1+int(time*8)%8),ep,e.dir,1.6)
			draw_rect(Rect2(ep.x-18,ep.y-88,36,4),Color("#252033"))
			draw_rect(Rect2(ep.x-18,ep.y-88,36*float(e.hp)/float(e.max),4),Color("#d04e76"))
		var anim = "hero-idle-"+str(1+int(time*5)%4)
		if attack>0:
			anim = "hero-attack-"+str(clampi(1+int((0.42-attack)*12),1,5))
		elif not grounded:
			anim = "hero-jump-"+str(2 if vel.y<0 else 3)
		elif absf(vel.x)>15:
			anim = "hero-run-"+str(1+int(time*12)%6)
		var pp = pos-Vector2(xcam,0)
		if dash_time>0:
			for i in range(1,4):
				sprite(anim,pp-Vector2(facing*i*18,0),facing,1.8,Color(0.4,0.6,1,0.2))
		sprite(anim,pp,facing,1.8,Color(1,0.7,0.8,0.6) if hurt>0 and int(time*18)%2==0 else Color.WHITE)
		if screen == "game":
			draw_circle(Vector2(110,440),65,Color(0.05,0.06,0.13,0.6))
			draw_arc(Vector2(110,440),65,0,TAU,60,Color("#939ac6"),2,true)
			draw_circle(Vector2(110,440)+stick,25,Color("#8d95bd"))
			draw_rect(Rect2(760,85,180,98),Color(0.04,0.07,0.12,0.86))
			draw_rect(Rect2(760,85,180,98),Color("#71799d"),false,1)
			draw_line(Vector2(773,142),Vector2(925,142),Color("#647392"),3)
			for e in enemies:
				draw_circle(Vector2(773+e.x/WORLD*152,142),3,Color("#e06584"))
			draw_circle(Vector2(773+pos.x/WORLD*152,142),5,Color("#66e3ff"))
			sprite("hero-idle-1",Vector2(40,81),1,0.8)
		else:
			draw_rect(Rect2(0,0,960,540),Color(0.02,0.02,0.04,0.65))
	if notice>0:
		draw_rect(Rect2(290,190,380,32),Color(0.04,0.05,0.09,0.9))
		draw_string(ThemeDB.fallback_font,Vector2(300,212),message,HORIZONTAL_ALIGNMENT_CENTER,360,17,Color("#f5d996"))
