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
		"menu":
			# Bound recipe book, page edges and a woven bookmark.
			box(5,4,37,40,6,DARK)
			box(7,33,34,8,4,CREAM)
			box(5,3,37,33,5,BRICK)
			box(9,3,33,30,4,Color("f0794d"))
			box(11,3,3,31,1,Color("b84931"))
			line(Vector2(17,6),Vector2(37,6),Color("ffb279"),2)
			box(17,14,21,13,6,DARK)
			box(17,13,21,11,5,GOLD)
			for x in [22,27,32]:
				line(Vector2(x,14),Vector2(x-1,17),CREAM,2)
			draw_colored_polygon(PackedVector2Array([Vector2(27,35),Vector2(35,35),Vector2(35,46),Vector2(31,43),Vector2(27,46)]),LEAF)
		"district":
			box(6,6,36,40,6,DARK)
			box(6,5,36,38,6,Color("d08b44"))
			box(10,9,28,31,3,CREAM)
			box(15,5,18,8,3,Color("155954"))
			disk(24,6,5,LEAF)
			box(15,5,18,6,3,LEAF)
			disk(24,6,2,CREAM)
			for y in [19,31]:
				line(Vector2(14,y),Vector2(17,y+3),LEAF,3)
				line(Vector2(17,y+3),Vector2(21,y-3),LEAF,3)
				line(Vector2(26,y),Vector2(34,y),Color("bb7640"),3)
		"business":
			box(5,10,38,34,5,DARK)
			box(7,12,34,29,3,Color("ffc278"))
			box(10,18,14,22,2,Color("245555"))
			box(12,21,10,11,2,LEAF)
			disk(20,34,1.5,GOLD)
			box(27,18,12,15,2,Color("245555"))
			box(28,21,10,10,2,Color("65bfb1"))
			line(Vector2(30,28),Vector2(35,23),CREAM,2)
			box(25,32,16,4,2,BRICK)
			for i in 5:
				var stripe := Color("e45d3e") if i%2==0 else CREAM
				var x := 4+i*8
				var top := 7+i*6.8
				disk(x+4,17,4,stripe.darkened(0.2))
				draw_colored_polygon(PackedVector2Array([Vector2(top,5),Vector2(top+6.8,5),Vector2(x+8,17),Vector2(x,17)]),stripe)
			box(6,3,36,4,2,BRICK)
		"team","hire_cashier","hire_assistant":
			var apron := Color("3276ac") if kind=="hire_assistant" else (BRICK if kind=="hire_cashier" else LEAF)
			box(7,34,34,12,6,apron.darkened(0.2))
			box(9,33,30,10,5,apron)
			box(16,32,16,9,4,CREAM)
			disk(24,23,16,Color("613222"))
			for x in [9,39]: disk(x,26,4,Color("df8651"))
			box(11,14,26,23,11,Color("e28a51"))
			box(11,14,26,21,10,Color("ffc689"))
			for x in [18,30]:
				disk(x,24,2,ink)
				disk(x+(x-24)*0.5,28,2,Color("f39068"))
			draw_arc(Vector2(24,27),3.5,0.18,2.96,12,DARK,1.8,true)
			box(10,10,28,9,3,apron.darkened(0.25))
			for x in [14,24,34]: disk(x,9 if x==24 else 12,8,CREAM if kind=="team" else apron)
			box(9,13,30,4,2,Color("edded1") if kind=="team" else apron.lightened(0.3))
		"market":
			draw_arc(Vector2(24,15),10,PI,TAU,20,DARK,5,true)
			draw_arc(Vector2(24,14),10,PI,TAU,20,Color("d88a40"),2,true)
			box(5,14,38,31,7,Color("ad5825"))
			box(5,13,38,29,6,Color("e78227"))
			box(5,13,33,27,6,GOLD)
			line(Vector2(9,16),Vector2(34,16),Color("ffea95"),2)
			for x in [14,34]: disk(x,18,2,DARK)
			var star := PackedVector2Array()
			for i in 10: star.append(Vector2(22,29)+Vector2.UP.rotated(i*PI/5)*(10 if i%2==0 else 5))
			draw_colored_polygon(star,CREAM)
		"shoes":
			box(4,26,40,15,6,DARK)
			box(4,24,40,14,6,Color("f3c187"))
			box(4,21,40,14,6,BRICK)
			box(4,9,22,23,6,BRICK)
			box(4,8,19,6,3,LEAF)
			box(30,23,13,8,4,Color("f2975c"))
			for y in [17,23]: line(Vector2(19,y),Vector2(25,y-2),CREAM,3)
		"mixer":
			box(5,9,12,33,5,BRICK)
			box(3,37,40,7,3,DARK)
			box(3,36,40,5,2,BRICK)
			box(26,13,5,17,2,DARK)
			box(4,4,37,14,6,BRICK)
			box(6,4,35,10,5,Color("f48b58"))
			disk(12,11,4,CREAM)
			box(19,24,22,12,6,LEAF)
			box(17,23,26,5,2,Color("79cdc0"))
		"mill":
			draw_colored_polygon(PackedVector2Array([Vector2(14,15),Vector2(34,15),Vector2(40,44),Vector2(8,44)]),Color("e8a551"))
			box(19,32,10,12,3,DARK)
			disk(24,17,12,BRICK)
			for i in 4:
				var v := Vector2.UP.rotated(PI/4+i*PI/2)
				line(Vector2(24,19)+v*5,Vector2(24,19)+v*21,DARK,6)
				line(Vector2(24,18)+v*6,Vector2(24,18)+v*21,CREAM,4)
			disk(24,18,5,DARK)
			disk(24,17,4,GOLD)
		"wrapping":
			# A waxed paper parcel with a baker's twine bow.
			box(5,17,38,27,5,DARK)
			box(6,16,36,25,4,Color("ec9f4d"))
			box(3,13,42,11,4,DARK)
			box(3,12,42,9,4,Color("ffca76"))
			box(20,13,8,28,1,BRICK)
			line(Vector2(23,15),Vector2(23,39),Color("f67b55"),2)
			for x in [16,32]:
				draw_circle(Vector2(x,9),5,BRICK,false,4,true)
				line(Vector2(x,14),Vector2(24,13),BRICK,3)
			disk(24,12,4,Color("9c372c"))
			disk(24,11,3,GOLD)
		"tray_cart":
			for x in [15,37]:
				disk(x,40,5,Color("1d4750"))
				disk(x,40,2,CREAM)
			line(Vector2(4,8),Vector2(10,8),DARK,4)
			box(8,6,4,30,2,LEAF)
			box(38,17,4,19,2,LEAF)
			for y in [17,32]:
				for x in [17,26,35]:
					box(x-5,y-7,10,9,4,BRICK)
					box(x-5,y-8,10,7,3,GOLD)
					line(Vector2(x,y-7),Vector2(x-1,y-5),CREAM,2)
				box(7,y,37,5,2,Color("17544e"))
				box(7,y,37,3,1,Color("56b49b"))
		"remove_banners":
			box(2,8,44,34,6,Color("184749"))
			box(4,9,40,28,4,Color("7ec6b0"))
			box(6,11,36,16,3,CREAM)
			box(9,14,20,4,2,GOLD)
			box(9,20,30,3,1,Color("dfb77e"))
			box(6,30,36,5,2,LEAF)
			draw_circle(Vector2(24,24),19,BRICK,false,4,true)
			line(Vector2(11,11),Vector2(37,37),BRICK,4)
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
