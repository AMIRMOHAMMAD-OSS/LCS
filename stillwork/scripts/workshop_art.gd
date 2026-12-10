extends Control
## An original workshop illustration. All drawing coordinates use a 760 × 310 canvas.

const CANVAS := Vector2(760, 310)
const WALL := Color("#202c40")
const INK := Color("#172536")
const DEEP := Color("#142131")
const SHADOW := Color("#303447")
const WOOD := Color("#6b4b45")
const COPPER := Color("#ca8459")
const BRASS := Color("#ecc18b")
const CREAM := Color("#ffe6b6")
const STEEL := Color("#7c9da1")

var _levels: Array = [0, 0, 0, 0, 0]
var _day := false
var _motion := true
var _clock := 0.0
var _angle := 0.0
var _flash := 0.0
var _frame_time := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func set_levels(levels: Array) -> void:
	if levels.size() < 5 or levels == _levels:
		return
	_levels = levels.duplicate()
	queue_redraw()


func set_day(day: bool) -> void:
	if _day != day:
		_day = day
		queue_redraw()


func set_motion(enabled: bool) -> void:
	_motion = enabled
	if not _motion:
		_flash = 0.0
	set_process(enabled)
	queue_redraw()


func pulse() -> void:
	if _motion:
		_flash = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_frame_time += delta
	if _frame_time < 1.0 / 20.0:
		return
	var step := minf(_frame_time, 0.25)
	_frame_time = 0.0
	_clock = fmod(_clock + step, 10000.0)
	_angle = fmod(_angle + step * (0.11 + 0.23 * mini(int(_levels[0]), 4) + 2.8 * _flash), TAU)
	_flash = maxf(0.0, _flash - step * 1.9)
	queue_redraw()


func _draw() -> void:
	if size.x <= 0 or size.y <= 0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), WALL)
	# Fit the middle of the illustration and crop only the architectural margins.
	var art_scale := minf(maxf(size.x / CANVAS.x, size.y / CANVAS.y), minf(size.x / 500.0, size.y / 236.0))
	var offset := (size - CANVAS * art_scale) * 0.5
	draw_set_transform(offset, 0, Vector2.ONE * art_scale)
	_draw_room()
	_draw_windows()
	_draw_rack()
	_draw_workbench()
	_draw_wheel()
	_draw_stations()
	_draw_lamp()
	_draw_motes()


func _polygon(points: Array, color: Color) -> void:
	var vertices := PackedVector2Array()
	for point in points:
		vertices.append(Vector2(point[0], point[1]))
	draw_colored_polygon(vertices, color)


func _stroke(x1: float, y1: float, x2: float, y2: float, color: Color, weight: float = 2.0) -> void:
	draw_line(Vector2(x1, y1), Vector2(x2, y2), color, weight, true)


func _rect(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _circle(x: float, y: float, radius: float, color: Color) -> void:
	draw_circle(Vector2(x, y), radius, color)


func _ring(x: float, y: float, radius: float, color: Color, line_width: float = 2.0) -> void:
	draw_arc(Vector2(x, y), radius, 0, TAU, 72, color, line_width, true)


func _star(x: float, y: float, radius: float, color: Color) -> void:
	_polygon([[x,y-radius], [x+radius*0.22,y-radius*0.22], [x+radius,y], [x+radius*0.22,y+radius*0.22], [x,y+radius], [x-radius*0.22,y+radius*0.22], [x-radius,y], [x-radius*0.22,y-radius*0.22]], color)


func _draw_room() -> void:
	_rect(-1800, -900, 4360, 1800, Color("#4e5556") if _day else WALL)
	_rect(-1800, -900, 4360, 914, INK)
	_rect(-1800, 14, 4360, 3, Color("#806554"))
	for i in range(-1, 14):
		var x := i * 69
		_stroke(x, 18, x, 249, Color("#252e3b") if _day else Color("#1b2638"), 1.2)
		_stroke(x + 3, 20, x + 3, 247, Color("#ffffff0b"), 1)
	_rect(39, 15, 14, 235, SHADOW)
	_rect(42, 15, 2, 235, Color("#65534c"))
	_polygon([[-100,12],[-69,12],[76,108],[73,121]], SHADOW)
	_stroke(-23,44,72,113, Color("#66544e"), 2)
	# A few exposed masonry joints in the right bay.
	for pos in [Vector2(546,125), Vector2(560,139), Vector2(716,184), Vector2(526,200), Vector2(82,171)]:
		_stroke(pos.x, pos.y, pos.x+22, pos.y, Color("#ffffff15"), 1.3)
		_stroke(pos.x+20, pos.y-6, pos.x+20, pos.y, Color("#ffffff13"), 1.2)


func _arch(x: float, y: float, w: float, bottom: float, color: Color) -> void:
	var r := w * 0.5
	var points := PackedVector2Array()
	for j in range(33):
		var theta := PI + PI * float(j) / 32.0
		points.append(Vector2(x+r+cos(theta)*r, y+r+sin(theta)*r))
	points.append(Vector2(x+w, bottom))
	points.append(Vector2(x, bottom))
	draw_colored_polygon(points, color)


func _draw_windows() -> void:
	var sky := Color("#80a6a4") if _day else Color("#48627a")
	_arch(99, 23, 231, 213, INK)
	_arch(103, 26, 223, 210, Color("#a17e61"))
	_arch(107, 30, 215, 206, Color("#594b4e"))
	_arch(112, 35, 205, 202, sky)
	# Narrow sky bands respect the curved reveal of the wooden window frame.
	for k in range(13):
		var yy := 40.0 + k * 6.0
		var half_width := sqrt(102.5 * 102.5 - (137.5 - yy) * (137.5 - yy))
		_rect(214.5-half_width, yy, half_width*2.0, 6.0, Color(0.15, 0.22, 0.36, (13-k)*0.012))
	# The celestial disc and distant peaks remain inside the arched opening.
	_circle(190, 92, 25, Color("#e7bf88") if _day else Color("#f6ddb1"))
	if not _day:
		_circle(180, 84, 2.8, Color("#d8c3a3"))
		_circle(199, 97, 4.5, Color("#e7cfa9"))
		_star(246, 71, 3.7, CREAM)
		_star(281, 101, 2.8, CREAM)
		_star(140, 103, 2.2, CREAM)
		_circle(224, 48, 1.3, CREAM)
		_circle(268, 88, 1.2, CREAM)
	_polygon([[112,156],[137,139],[158,145],[190,118],[222,145],[247,129],[277,148],[302,132],[317,143],[317,202],[112,202]], Color("#698487") if _day else Color("#657c8b"))
	_polygon([[112,177],[144,149],[164,164],[191,143],[222,170],[259,150],[283,158],[309,147],[317,152],[317,202],[112,202]], Color("#58716e") if _day else Color("#40586c"))
	_polygon([[112,181],[146,173],[175,179],[200,171],[238,185],[266,167],[293,174],[317,159],[317,202],[112,202]], Color("#394d55"))
	for i in range(26):
		var px := 114.0 + i * 7.8
		var h := 6.0 + fmod(i * 13.7, 14.0)
		var base_y := 195.0 - sin(float(i)*0.69)*2.8
		_polygon([[px,base_y],[px+3.2,base_y-h],[px+6.6,base_y]], Color("#344754"))
	_rect(112, 196, 205, 7, Color("#344754"))
	_rect(209, 35, 6, 169, INK)
	_rect(215, 37, 1.7, 166, Color("#b18968"))
	_rect(112, 135, 205, 5, INK)
	_rect(112, 140, 205, 1.5, Color("#b18968"))
	_rect(92, 206, 243, 8, WOOD)
	_rect(91, 205, 245, 2.3, COPPER)
	_rect(98, 214, 228, 3, INK)


func _draw_rack() -> void:
	# Overhead shelves, storage jars, hanging workshop tools.
	for tier in [80, 125]:
		_rect(511, tier, 197, 6, WOOD)
		_rect(508, tier-1, 201, 2.5, Color("#ba8868"))
		_polygon([[519,tier+6],[536,tier+6],[519,tier+17]], SHADOW)
		_polygon([[682,tier+6],[697,tier+6],[682,tier+17]], SHADOW)
	for i in range(3):
		var x := 525.0 + i * 16.0
		var h := 17.0 + (i % 2) * 5
		_rect(x, 79-h, 12, h, [Color("#687579"),Color("#866951"),Color("#52716f")][i])
		_rect(x+1, 76-h, 10, 4, BRASS)
		_stroke(x+2, 83-h, x+2, 75, Color("#decda638"), 1.7)
		_rect(x+2, 71, 8, 4, Color("#ad9980"))
	for i in range(5):
		var x := 644+i*8
		var hh := 18+(i*5)%11
		_polygon([[x,79],[x+5,79],[x+4,79-hh],[x-1,79-hh]], [WOOD, STEEL, COPPER][i%3])
		_stroke(x, 75, x+4, 75, BRASS, 1.2)
	for i in range(3):
		var xx := 519.0 + i * 16
		var height := 12.0 + i * 4
		_rect(xx, 123-height, 12, height, [Color("#976d5c"),Color("#9b8b73"), STEEL][i])
		_rect(xx-1, 122-height, 14, 2, BRASS)
		_rect(xx-1, 122, 14, 2, WOOD)
	_rect(660, 112, 27, 12, WOOD)
	_rect(657, 109, 32, 4, Color("#ac8062"))
	_rect(671, 114, 6, 3, BRASS)
	# Rosemary grows out of a small terracotta pot at the end of the shelf.
	_polygon([[591,65],[607,65],[604,79],[594,79]], WOOD)
	_rect(590,64,18,3, COPPER)
	_stroke(599,65,596,44, STEEL, 1.2)
	for i in range(5):
		var yy := 48.0+i*3.5
		var xx := 596.0+i*0.45
		_polygon([[xx,yy+3],[xx-5.6,yy-4],[xx-1.6,yy-1]],Color("#8da49a"))
		_polygon([[xx,yy+2],[xx+5.1,yy-5],[xx+4,yy-1]],Color("#799582"))
	_stroke(565, 146, 629, 146, Color("#8c7661"), 2.0)
	for i in range(3):
		var xx := 575.0 + i*21
		_circle(xx, 146, 2.4, BRASS)
		_stroke(xx,149,xx,166+i*3, STEEL, 1.8)
		_stroke(xx,167+i*3,xx,176+i*2, WOOD, 4.3)
	_stroke(610,163,625,163, STEEL, 3.4)


func _draw_workbench() -> void:
	_rect(-1800, 232, 4360, 900, DEEP)
	_polygon([[-100,243], [22,218], [732,218], [865,242], [865,254], [-100,254]], Color("#8c6450"))
	_rect(-1800,244,4360,3, BRASS)
	_rect(-1800,248,4360,11, WOOD)
	_rect(-1800,257,4360,3, Color("#ad7856"))
	_rect(65, 260, 642, 160, Color("#31313c"))
	for x in [62, 236, 470, 697]:
		_rect(x, 259, 9, 100, Color("#5e4b43"))
		_rect(x+1, 259, 2, 100, Color("#8b6750"))
	for x in [80, 253, 488]:
		_rect(x, 267, 155, 35, WOOD)
		_rect(x+2,269,151,31, Color("#494044"))
		_stroke(x+11, 294, x+144, 294, Color("#765b4e"), 1)
		_rect(x+63, 276, 30, 4, COPPER)
		_rect(x+64,276,28,1, CREAM)
	for i in range(13):
		var xx := 21 + (i * 79) % 724
		var yy := 220 + (i * 7) % 22
		_stroke(xx, yy, xx+8+(i*7)%19, yy, Color("#654b44"), 1)
	# A folded length of dyed cloth on the left.
	_polygon([[75,230],[134,221],[175,226],[125,238],[78,238]], Color("#536b71"))
	_polygon([[76,230],[124,234],[175,225],[175,229],[124,241],[75,236]], Color("#758b89"))
	for i in range(3):
		_stroke(91+i*5,231,95+i*5,236, Color("#c1ad8c"), 1.2)
	# Two skeins of wool rest beside the wheel before the first station opens.
	for i in range(2):
		var xx := 202.0+i*15.0
		var yy := 224.0+i*3.0
		_circle(xx,yy,7.5, Color("#ab917b") if i == 0 else Color("#8a7071"))
		for j in range(3):
			_stroke(xx-5+j*2, yy+4, xx+1+j*2, yy-4, Color("#e4caa9") if i == 0 else Color("#b39490"), 1.0)
	_stroke(219,232,231,234,Color("#a58a7b"),1)
	_stroke(231,234,240,231,Color("#a58a7b"),1)
	# An indigo apron hanging over the near corner breaks up the cabinet fronts.
	_polygon([[663,238],[676,229],[713,229],[703,241],[701,285],[695,288],[662,284]], Color("#4f6b72"))
	_polygon([[663,238],[703,241],[701,285],[695,288],[662,284]],Color("#49616c"))
	_stroke(675,233,702,234, Color("#91a09a"), 1.5)
	_stroke(664,275,700,278, Color("#acb0a0"), 1.8)
	_stroke(664,279,700,282, Color("#9aa49a"), 1)
	for i in range(6):
		_stroke(665+i*6,284,665+i*6,289+(i*2)%3,Color("#9aa49a"),1.4)


func _draw_wheel() -> void:
	# Turned hardwood legs, wheel, and spindle with a continuous drive band.
	_polygon([[278,230],[287,225],[324,180],[330,184],[298,234],[278,234]], SHADOW)
	_polygon([[357,183],[365,181],[399,229],[413,231],[413,235],[389,235]], WOOD)
	_stroke(364,186,393,230, COPPER, 2)
	_polygon([[402,226],[412,227],[429,172],[421,167]], WOOD)
	_stroke(411,225,425,176, COPPER, 2)
	var cx := 329.0
	var cy := 153.0
	var radius := 62.0
	_ring(cx+3,cy+2,radius, INK, 10)
	for i in range(12):
		var theta := _angle + TAU * float(i) / 12.0
		var dir := Vector2(cos(theta), sin(theta))
		var a := Vector2(cx,cy) + dir*10.0
		var b := Vector2(cx,cy) + dir*(radius-3.0)
		draw_line(a+Vector2(1.6,1.4), b+Vector2(1.6,1.4), WOOD, 3.6, true)
		draw_line(a,b,COPPER,2.4,true)
		draw_line(a+dir*16.0,a+dir*30.0, BRASS, 3,true)
	_ring(cx,cy,radius, Color("#764f45"), 9)
	_ring(cx-0.6,cy-0.8,radius+2.5, BRASS, 2.6)
	_ring(cx,cy,radius-3.1, COPPER, 1.7)
	_stroke(337, 91, 443, 125, Color("#e6c599"), 1.6)
	_stroke(369, 203, 445, 134, Color("#dfbc8b"), 1.4)
	_polygon([[321,231],[333,150],[340,150],[344,231]], WOOD)
	_stroke(325,224,336,158, COPPER, 2.5)
	_rect(313,229,40,5, Color("#84604f"))
	_rect(312,228,42,2, BRASS)
	_ring(cx,cy,10.5, INK, 3)
	_circle(cx,cy,9, COPPER)
	_circle(cx-1,cy-1,4.4, BRASS)
	_circle(cx-2,cy-2,1.8, CREAM)
	_polygon([[384,165],[454,165],[461,170],[458,176],[383,176],[379,171]], WOOD)
	_stroke(383,166,455,166, BRASS, 2)
	for x in [412, 448]:
		_stroke(x, 165, x, 131, COPPER, 4)
		_circle(x,131,4, BRASS)
	_stroke(402,130,462,130,BRASS,2.3)
	_rect(420,124,23,13, Color("#ba9179"))
	for i in range(6):
		_stroke(421+i*3.7,125,423+i*3.7,136, Color("#edd7b7"),1.5)
	_rect(418,121,3.4,19,COPPER)
	_rect(442,121,3.4,19,COPPER)
	if int(_levels[0]) > 0:
		_polygon([[309,235],[371,224],[377,227],[362,232],[310,239]], COPPER)
		_stroke(363,223,340,162, BRASS, 1.8)


func _draw_stations() -> void:
	if int(_levels[1]) > 0:
		for i in range(3):
			var xx := 480.0 + 10 * i
			var top := 205.0-(i*7)%13
			_rect(xx-3.8, top, 7.6, 227-top, CREAM)
			_rect(xx+1.1, top, 2.7, 227-top, Color("#cea57d"))
			_polygon([[xx-2,top-2],[xx,top-10],[xx+2.3,top-4],[xx+1,top-1]], BRASS)
		_rect(471,226,36,3,COPPER)
	if int(_levels[2]) > 0:
		_ring(558,211,7, STEEL, 2.8)
		_polygon([[539,212],[526,202],[530,213],[540,219]], STEEL)
		_circle(547,216,12, Color("#789692"))
		_rect(536,223,23,4, Color("#647e7e"))
		_rect(539,204,16,2.5, BRASS)
		_circle(547,202.5,2.4, BRASS)
		for i in range(2):
			var sx := 542.0 + i*7
			var lean := sin(_clock+i)*2 if _motion else 0.0
			_stroke(sx,198,sx+lean+2,194,Color("#ced8c98a"),1.2)
			_stroke(sx+lean+2,194,sx,190,Color("#ced8c958"),1)
	if int(_levels[3]) > 0:
		for i in range(3):
			var bx := 592+i*12
			_rect(bx,217,10,10,[COPPER, STEEL, BRASS][i])
			_ring(bx+5,222,2.4,INK,1)
		_polygon([[598,214],[604,205],[611,214]],COPPER)
	if int(_levels[4]) > 0:
		_circle(657,210,18, COPPER)
		_circle(657,210,15, Color("#708582"))
		_ring(657,210,12, BRASS, 1.3)
		_stroke(657,210,651,204,CREAM,2)
		_stroke(657,210,661,201,CREAM,1.7)
		_rect(640,226,34,3,WOOD)


func _draw_lamp() -> void:
	var lamp_x := 448.0
	var lamp_y := 63.0
	var strength := 0.63 if _day else 1.0
	for i in range(5,0,-1):
		_circle(lamp_x,lamp_y+9.0,9+i*9.3,Color(1,0.72,0.39,0.023*strength))
	_polygon([[432,72],[464,72],[490,181],[408,181]],Color(0.99,0.75,0.44,0.045*strength))
	_stroke(lamp_x,-55,lamp_x,43,INK,3.2)
	_stroke(lamp_x+1,-55,lamp_x+1,43,COPPER,1)
	_rect(lamp_x-4,39,8,9,WOOD)
	_polygon([[422,65],[433,58],[443,47],[453,47],[465,59],[474,65],[472,68],[424,68]],COPPER)
	_polygon([[422,65],[434,58],[443,47],[447,47],[438,59]], BRASS)
	_circle(lamp_x,68.7,5,CREAM)
	_rect(423,65.5,50,3.3, CREAM)


func _draw_motes() -> void:
	for i in range(12):
		var t := _clock * (0.1+i*0.004) if _motion else 0.0
		var xx := 310.0+fmod(i*81.3,183.0)+sin(t+i)*5.0
		var yy := 87.0+fmod(i*33.8,123.0)+sin(t*1.2+i*2.7)*4.0
		_circle(xx,yy,0.85 if i%3 else 1.3,Color("#ffe6b95f"))
	if _flash > 0.0 and _motion:
		var glow := BRASS
		glow.a = _flash
		for i in range(4):
			var t := -1.7+i*0.9
			var p := Vector2(329,153)+Vector2(cos(t),sin(t))*(67+(1.0-_flash)*9)
			_star(p.x,p.y,2.0+_flash*2.8,glow)
