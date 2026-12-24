extends Control
# Small vector drawings in a common 48-unit canvas.
var kind := ""
var ink := Color("523126")
const DARK = Color("784426")
const GOLD = Color("ffbd43")
const CREAM = Color("fff4d6")
const LEAF = Color("358978")
const BRICK = Color("cd5938")

func _init(key: String, width: float, color := Color("523126")):
	kind = key
	ink = color
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * width
	size_flags_vertical = SIZE_SHRINK_CENTER
	size_flags_horizontal = SIZE_SHRINK_CENTER

func disk(x: float,y: float,r: float,c: Color):
	draw_circle(Vector2(x,y),r,c,true,-1,true)

func line(a: Vector2,b: Vector2,c: Color,w: float):
	draw_line(a,b,c,w,true)
	draw_circle(a,w*0.5,c,true,-1,true)
	draw_circle(b,w*0.5,c,true,-1,true)

func box(x:float,y:float,w:float,h:float,r:float,c:Color):
	var bg := StyleBoxFlat.new()
	bg.bg_color = c
	bg.set_corner_radius_all(int(r))
	draw_style_box(bg, Rect2(x,y,w,h))

func _draw():
	var f := size.x / 48.0
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE*f)
	match kind:
		"master_baker":
			for side in [-1,1]:
				draw_colored_polygon(PackedVector2Array([
					Vector2(24,24), Vector2(24+side*13,22), Vector2(24+side*19,46),
					Vector2(24+side*10,42), Vector2(24+side*5,48)
				]),BRICK)
			disk(24,21,19,DARK)
			disk(24,19,19,GOLD)
			disk(24,19,15,Color("184749"))
			var star := PackedVector2Array()
			for i in 10:
				star.append(Vector2(24,19)+Vector2.UP.rotated(i*PI/5)*(14 if i%2==0 else 7))
			draw_colored_polygon(star,Color("ffdb62"))
			draw_arc(Vector2(24,19),17,3.55,4.6,12,CREAM,2.4,true)
		"coin":
			disk(24,26,21,Color("ac5925"))
			disk(24,23,21,Color("ef8719"))
			disk(24,22,19,Color("ffdb5d"))
			disk(24,22,15,Color("e88c16"))
			disk(24,23.6,14,Color("ffb420"))
			var points := PackedVector2Array()
			for i in 10:
				points.append(Vector2(24,23)+Vector2.UP.rotated(i*PI/5)*(11.7 if i%2==0 else 6.3))
			draw_colored_polygon(points, Color("fff29f"))
			draw_arc(Vector2(24,22),18,3.52,4.6,12,CREAM,2.4,true)
		"sun":
			for i in 8:
				var dir := Vector2.UP.rotated(i*PI/4)
				line(Vector2(24,24)+dir*16, Vector2(24,24)+dir*21,Color("f39a28"),4.2)
			disk(24,25,12,Color("ea8320"))
			disk(24,23,12,Color("ffbf32"))
			draw_arc(Vector2(24,24),8,3.44,4.52,10,Color("ffeb89"),2.8,true)
		"pause":
			box(9,6,11,36,4,ink)
			box(28,6,11,36,4,ink)
		"close":
			line(Vector2(12,12),Vector2(36,36),ink,6)
			line(Vector2(12,36),Vector2(36,12),ink,6)
		"goal":
			draw_circle(Vector2(21,27),16,ink,false,4,true)
			draw_circle(Vector2(21,27),8,ink,false,3,true)
			line(Vector2(21,27),Vector2(39,9),ink,4)
			draw_colored_polygon(PackedVector2Array([Vector2(29,17),Vector2(30,9),Vector2(38,1),Vector2(38,10),Vector2(47,10),Vector2(39,18)]),ink)
		"loaf":
			draw_set_transform(Vector2(24,24)*f,-0.32,Vector2.ONE*f)
			box(-22,-12,44,28,13,DARK)
			box(-20,-11,40,24,11,Color("db7426"))
			box(-20,-11,40,20,10,GOLD)
			for x in [-10,0,10]:
				line(Vector2(x+1,-9),Vector2(x-2,-2), Color("d07727"),4)
				line(Vector2(x,-9),Vector2(x-3,-3), Color("fff0ad"),3)
		"simit":
			draw_circle(Vector2(24,25),14,DARK,false,14,true)
			draw_circle(Vector2(24,24),14,Color("e98b2e"),false,11,true)
			for i in 17:
				var p := Vector2.UP.rotated(i*TAU/17)
				line(Vector2(24,24)+p*12,Vector2(24,24)+p.rotated(0.12)*15,CREAM,2)
		"pogaca":
			draw_set_transform(Vector2(24,24)*f,-0.19,Vector2.ONE*f)
			box(-22,-15,44,34,16,DARK)
			box(-20,-13,40,30,14,Color("be5e20"))
			for i in 9:
				var a := (i-4) * 0.35
				disk(17*sin(a),12*cos(a)-1,4.1,Color("ffdc89"))
			box(-19,-14,38,25,12,Color("d97021"))
			box(-18,-14,36,22,11,Color("ffa52a"))
			draw_arc(Vector2(-7,-3),8,3.35,4.65,9,Color("ffeb9a"),2.7,true)
			for seed in [Vector3(-7,0,0.5),Vector3(-3,-7,-0.81),Vector3(1,3,1.18),Vector3(7,-4,0.35),Vector3(0,-2,-0.54)]:
				var p := Vector2(seed.x,seed.y)
				var r := Vector2.DOWN.rotated(seed.z)*1.25
				line(p-r,p+r,Color("39212b"),2.45)
		"bench":
			line(Vector2(5,33),Vector2(40,7),DARK,4)
			disk(16,22,9,CREAM)
			disk(26,21,11,Color("ffe5ab"))
			box(4,21,40,13,6,Color("205c51"))
			box(9,28,30,14,6,LEAF)
			box(2,19,44,6,3,Color("6dbbb0"))
		"oven":
			box(3,5,42,37,10,BRICK)
			box(8,13,32,28,10,Color("793725"))
			draw_colored_polygon(PackedVector2Array([Vector2(12,32),Vector2(16,22),Vector2(20,27),Vector2(25,14),Vector2(35,27),Vector2(33,37),Vector2(16,37)]),Color("ff9328"))
			disk(24,32,6,Color("ffdf66"))
			box(1,38,46,6,3,DARK)
		"store":
			box(6,12,36,30,5,DARK)
			box(8,14,32,25,4,Color("d79047"))
			box(3,7,42,10,3,Color("f4b562"))
			box(15,22,18,10,2,CREAM)
			box(20,25,8,3,1,DARK)
		"awning":
			box(5,10,38,8,4,DARK)
			for i in 5:
				var stripe := ink if i%2==0 else CREAM
				var x := 4 + i*8
				var top := 7 + i*6.8
				disk(x+4,32,4,stripe.darkened(0.24))
				box(x,25,8,8,1,stripe.darkened(0.13))
				draw_colored_polygon(PackedVector2Array([
					Vector2(top,13),Vector2(top+6.8,13),Vector2(x+8,27),Vector2(x,27)
				]),stripe)
		"shelf":
			for i in [0,1]:
				box(6+32*i,6,5,36,2,DARK)
				box(12,10+17*i,24,11,5,GOLD)
				box(3,18+17*i,42,6,2,Color("b66935"))
		"counter":
			box(10,13,28,23,6,LEAF)
			box(14,4,20,14,3,Color("215f57"))
			box(17,7,14,7,2,CREAM)
			for i in 3:
				disk(17+7*i,24,2.2,CREAM)
			box(4,30,40,13,3,Color("215f57"))
			box(19,33,10,3,1,GOLD)
		"check":
			line(Vector2(8,24),Vector2(20,36),ink,6)
			line(Vector2(20,36),Vector2(40,11),ink,6)
		"arrow":
			line(Vector2(6,15),Vector2(24,33),ink,8)
			line(Vector2(24,33),Vector2(42,15),ink,8)
