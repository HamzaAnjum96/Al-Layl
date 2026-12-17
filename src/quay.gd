@tool
extends "res://src/ink.gd"
## Static scenery. No per-frame rebuild. Lighting that can be extinguished
## lives with its emitter in the interactive prop scene.
@export_group("Masonry")
@export var limestone := Color("686ecc"):
	set(value):
		limestone = value
		queue_redraw()
@export var shadow := Color("202053"):
	set(value):
		shadow = value
		queue_redraw()
@export var gate_light := Color("ffb953"):
	set(value):
		gate_light = value
		queue_redraw()
@export_group("Gantry")
@export var cable_origin := Vector2(1414,139):
	set(value):
		cable_origin = value
		queue_redraw()

func _ready() -> void:
	if Engine.is_editor_hint():return
	var cast := ShaderMaterial.new()
	cast.shader = preload("res://src/props/illumination.gdshader")
	material = cast

func set_power(market_power:float,gate_power:float) -> void:
	if material is ShaderMaterial:
		material.set_shader_parameter("market",market_power)
		material.set_shader_parameter("gate",gate_power)

func _draw() -> void:
	market()
	gate()
	deck()
	gantry()
	brackets()

# Horseshoe pointed arch. Use the same profile for recess, inlay, opening
# and shadow so all bands share the same pair of springing points.
func crown(cx:float,top:float,w:float,h:float,reverse:=false) -> PackedVector2Array:
	var points := PackedVector2Array()
	for sign_x in [-1,1]:
		var side := PackedVector2Array()
		for j in 33:
			var t := 1.-j/32.
			var q := Vector2(0,0).bezier_interpolate(V(.24,.19),V(.71,.58),V(.405,1.),t)
			side.append(V(cx+q.x*w*sign_x,top+q.y*h))
		if sign_x==1:
			side.reverse()
			side.remove_at(0)
		points.append_array(side)
	if reverse:points.reverse()
	return points

func opening(cx:float,top:float,w:float,h:float,floor_y:float,c:Variant,d:Variant) -> void:
	var contour := crown(cx,top,w,h)
	contour.append(V(cx+w*.405,floor_y))
	contour.append(V(cx-w*.405,floor_y))
	var colors := PackedColorArray()
	for v in contour:colors.append(paint(c).lerp(paint(d),(v.y-top)/(floor_y-top)))
	draw_polygon(contour,colors)

func market() -> void:
	# Smaller market stair beside the main arcade.
	g("5a60b2","2f366e",[810,640,810,413,1079,331,1086,636])
	g("373468","202050",[816,642,816,432,1047,365,1063,633])
	p("646cc8",[811,413,1057,338,824,543])
	for j in range(6):
		var x := 811.+j*42.
		var y := 416.-j*12.8
		p("525aaa",[x,y+4,x,y-24,x+23,y-31,x+23,y-4])
		p("313467",[x+23,y-31,x+34,y-26,x+34,y-6,x+23,y-4])
		l("94a2e3",[x,y-24,x+22,y-30],2.)
	l("9399e5",[811,418,1059,342],3.)
	l("27255a",[828,420,1059,350],5.)
	# The market arcade recedes into the shadows. Broken surfaces are
	# separate from these distant, inaccessible light sources.
	opening(924,400,178,113,621,"9496d2","4d448b")
	opening(927,406,174,107,621,"1c174d","292558")
	opening(936,424,157,91,621,"16163b","3d3065")
	for i in 3:
		var x := 894.+i*41.
		var y := 475.-i*8.
		arch("544270",x,y,35,154,"85556b")
		arch("171840",x,y+3,32,148,"342445")
		arch("ae4646",x+2,y+8,27,140,"ffb361")
		for k in 4:
			p("6f384d",[x-14,y+46+18*k,x-8,y+54+18*k,x-14,y+62+18*k])
	glow(V(930,525),149,"ff542b69",1.)
	glow(V(957,544),72,"ffae3b68")
	l("bf77636f",[839,479,846,446,902,413],1.9)
	p("211940",[845,611,1078,479,1086,637,838,641])
	for i in range(7):
		var x := 774.+i*41.
		var y := 631.-i*17.
		p("343264",[x,y+17,x,y-18,x+43,y-24,x+43,y+12])
		p("6162a2",[x,y-18,x+27,y-26,x+64,y-30,x+43,y-24])
		l("a8a2d6",[x,y-18,x+43,y-24],2.)
		p("211944",[x+42,y-24,x+42,y+6,x+18,y+12])
		if i>2:
			g("ff78492e","ffa74d9c",[x,y-18,x+43,y-24,x+39,y-19,x+5,y-16],0)
			p("87345150",[x+8,y-17,x+41,y-22,x+14,y-12])

func gate() -> void:
	# A pale moonlit plane turns the corner into a pool of deep blue.
	g(limestone,"2c306b",[1046,94,1582,3,1640,655,1046,641])
	p("343773",[1046,94,1082,101,1082,653,1046,640])
	p("827ed5",[1081,104,1471,28,1081,386])
	p("41438b",[1082,163,1488,68,1082,302])
	for i in 10:
		var x := 1046.+i*53.
		var y := 97.-i*9.
		p(limestone,[x,y+9,x,y-26,x+27,y-31,x+27,y-3,x+55,y-8,x+55,y+2])
		p("36366c",[x+27,y-31,x+38,y-26,x+38,y-4,x+27,y-2])
		l("a9b2ec",[x,y-26,x+26,y-31],2.4)
		l("8f90e0",[x+38,y-4,x+53,y-7],1.8)
	l("474785",[1048,119,1560,31],4.)
	l("9597e0",[1049,122,1560,34],1.4)
	l("949be4",[1046,69,1046,352],2.1)
	p(shadow,[1253,664,1638,190,1683,682])
	p("191943",[1404,641,1425,110,1646,-37,1693,679])
	p("32306a",[1473,610,1610,402,1616,668,1471,672])
	# The beam's cast shadow sweeps across the wall behind the sculpture.
	p("27205d94",[1047,213,1508,165,1508,211,1082,274,1047,241])
	p("211b5694",[1083,270,1375,496,1375,436,1144,251])
	# Carved blue stone, hand-set lapis and a warm inner arch.
	glow(V(1300,509),351,"fc4a282c",1.22)
	opening(1259,233,349,289,651,"acabef","454b8f")
	opening(1262,239,344,284,652,"232451","222154")
	opening(1262,267,306,258,656,"6760a2","44497e")
	opening(1263,274,302,253,654,"19193f","28204c")
	opening(1269,295,272,230,654,"7d3551","f38649")
	opening(1279,310,248,215,654,"bf4340",gate_light)
	var edge := crown(1262,255,323,267)
	draw_polyline(edge,Color("a08cbe"),2.2,true)
	var steps := 42
	var curve := Curve2D.new()
	for pt in edge:curve.add_point(pt)
	for j in steps:
		var s := (j+.5)*curve.get_baked_length()/steps
		var q := curve.sample_baked_with_rotation(s)
		draw_set_transform(q.origin,q.get_rotation())
		p("645c9c",[-7,0,0,-7,7,0,0,7])
		p("b7a6c3",[-4,0,0,-4,4,0,0,4])
		if j%3==1:dot("ffd191",0,0,2.5)
	draw_set_transform(Vector2.ZERO)
	for x in [1123,1401]:
		p("191740",[x-17,521,x+17,521,x+17,542,x+12,548,x+12,645,x-13,645,x-13,547,x-17,542])
		box("6a5594",x-17,521,34,5)
		box("c78373",x-13,530,26,2)
		box("635388",x-11,548,5,91)
		box("17163b",x-19,632,38,24)
		box("5f5183",x-19,629,38,6)
		var side := 1. if x<1300 else -1.
		g("d45f3c25","ffb439bd",[x+side*12,546,x+side*8,625,x+side*12,630])
		l("ee95657b",[x-side*9,631,x+side*17,631],2.)
	# Nested open doorway and a lattice that catches the backlight.
	p("ede7883a",[1179,650,1179,567,1368,421,1380,520,1380,651])
	p("ffba6059",[1180,544,1196,534,1372,393,1378,413,1179,576])
	opening(1309,447,147,109,653,"a6323c","cf5542")
	opening(1317,459,136,95,653,"fa7039","ffe58d")
	opening(1320,498,103,79,653,"ffb74e","fff4b0")
	for x in [1201,1232]:
		arch("8f3543",x,489-(x-1201)*.56,22,132)
		arch("fca648",x+2,495-(x-1201)*.56,18,97,"fff4a0")
		for i in 4:
			var y:float = 529.+17*i-(x-1201)*.56
			p("bb4538",[x-8,y,x-1,y+6,x-8,y+15])
			p("bb4538",[x+11,y,x+5,y+6,x+11,y+15])
	p("80314a",[1179,654,1179,612,1191,612,1191,585,1198,579,1206,586,1204,608,1213,606,1213,592,1227,592,1227,618,1240,618,1240,649])
	p("c95c41",[1255,651,1255,626,1276,626,1276,605,1288,605,1288,613,1303,613,1303,651])
	p("ac4748",[1350,649,1350,616,1365,616,1365,574,1384,574,1384,649])
	g("ffe0735d","ffbc4c04",[1353,505,1322,476,1184,645,1204,646])
	g("ffcf6f70","ffba3703",[1384,548,1351,536,1260,650,1282,650])
	glow(V(1302,569),211,"ff902fab",1.31)
	glow(V(1324,622),113,"ffce65a2")
	glow(V(1305,645),180,"ffe279a3",.43)
	oriel()

func oriel() -> void:
	# An upper gallery in silhouette, separated from the three target panes.
	p("131338",[1381,-41,1624,-54,1661,218,1384,228])
	for j in 3:
		var x := 1429.+j*90.
		var y := 7.-j*7.
		arch("7e394e",x,y,79,122,"cd6553")
		arch("ca4640",x+5,y+6,67,108,"ffbb5c")
		p("93374a",[x-29,y+97,x+35,y+33,x+36,y+49,x-30,y+118])
		p("ff933f",[x-27,y+64,x+8,y+18,x+18,y+27,x-27,y+88])
		for i in 4:
			dot("ffdc6e",x-21+i*16,y+116,2.4)
	glow(V(1528,92),245,"fb4a223f",.68)
	glow(V(1468,72),110,"ff9d3338",1.24)
	p("0e1034",[1363,123,1635,102,1635,188,1364,207])
	l("9c5a68",[1361,117,1635,96],4.2)
	for i in 10:
		var x := 1387.+i*25.
		var y := 143.-i*2.
		star("d15d4e",x,y,12.)
		star("ffad56",x,y+22,12.)
	l("373265",[1361,197,1636,178],17.)
	l("141337",[1358,210,1633,191],12.)
	for x in [1391,1486,1579]:
		p("0f1033",[x,211,x+53,207,x+48,221,x+27,231,x+22,276,x+8,277,x+8,237])
		p("292458",[x+4,211,x+21,211,x+16,224,x+15,273,x+8,275])
	# Wall shadow below the balcony.
	p("100e318f",[1473,217,1618,203,1632,251,1473,425])
	p("111134",[1497,291,1598,282,1598,464,1497,476])
	p("5a447d",[1496,291,1505,291,1505,472,1496,474])
	p("100f2f",[1504,297,1597,288,1597,461,1504,472])
	for i in range(3):
		for yy in range(3):
			for xx in range(2):
				star("25204e",1515.+i*28.+xx*12.,420.+14*yy-3*i,6.3)
	l("5d4782",[1492,296,1605,284],17.)
	l("9d80af",[1490,290,1605,278],2.)
	l("2a1c49",[1494,476,1615,463],18.)
	l("836497",[1490,470,1612,457],3.)
	p("161339",[1498,484,1595,471,1498,578])

func deck() -> void:
	# Low waterline and negative space below the leading edge of the pier.
	g("202052","0e0e2d",[-80,842,1690,714,1690,1020,-80,1020])
	for i in 6:
		var x := 30.+i*299.
		var y := 854.-x*.057
		arch("101337",x,y,236.,208.)
		p("111133",[x-143,y-43,x-107,y-50,x-106,930,x-143,930])
		p("32306b",[x-152,y-45,x-143,y-43,x-143,915,x-153,921])
	l("0d1033",[-44,839,1680,747],11.)
	l("252863",[-38,845,1663,754],3.)
	g("343777","16163f",[-25,810,1675,700,1675,734,-25,830])
	# Moonlit blue limestone. Pale glints follow the flagstone joints.
	g("7578c9","363874",[-40,629,1080,614,1134,653,1401,653,1650,624,1650,732,-39,816])
	g("898fe0","4e59b0",[-16,632,1028,614,1083,641,34,720])
	p("9ba5e3",[-40,648,682,626,943,639,-40,667])
	p("6d73c5",[-22,703,659,655,973,640,425,693])
	p("9493d3",[149,708,588,663,430,690,259,704])
	l("b4beff",[-17,631,774,619],3.)
	p("39376f",[507,672,972,630,1122,644,1014,666])
	p("262152",[971,631,1048,616,1150,652,828,721])
	p("232147",[1364,648,1661,582,1661,723,1063,750])
	# The arch projects a hot, tapering wedge across the path. The long
	# shadow from a released crate is drawn by the hoist above this plane.
	g("ffce62","ff683a50",[1158,651,1371,647,1098,741,371,786])
	g("ffdb69","ff663b7d",[1198,649,1360,649,1038,732,508,756])
	g("ffef91","ff9a4950",[1257,649,1348,649,1041,709,898,714])
	p("ffc26e99",[899,751,1316,664,1080,739])
	p("42214e6b",[1028,703,1218,651,1242,651])
	glow(V(1040,701),415,"ff693455",.15)
	glow(V(1269,654),274,"ff9a339e",.25)
	glow(V(1323,651),126,"ffd16a90",.35)
	p("ffc77f79",[1135,661,1023,694,802,724,970,688])
	p("ffa66b61",[1109,713,1146,701,1149,705,1087,722,832,747])
	p("da8c646d",[971,711,810,746,720,747])
	g("ff893866","ffb9446c",[794,707,1047,662,1150,652,894,700],0)
	p("ffbb6391",[760,734,888,702,1076,673,926,706])
	l("ffc272",[1147,652,1374,649],3.)
	for i in range(9):
		var x := -81.+i*225.
		var y := 812.-x*.051
		var end := lerpf(x,931.,.285)
		l("211b4d46",[x,y,end,651.-x*.007],1.6)
		l("b2a6f131",[x+3,y,end+3,651.-x*.007],1.5)
	l("30275866",[-9,726,1608,685],2.)
	l("decef64d",[13,728,1084,701],1.6)
	for start in [Vector2(279,730),V(534,702),V(835,745),V(1140,706),V(695,659),V(1100,685),V(82,749)]:
		draw_set_transform(start,-.04)
		p("cad8ff69",[0,0,101,0,48,3,10,5])
		p("ebd7f15c",[14,7,24,6,41,7,17,9])
		draw_set_transform(Vector2.ZERO)
	# Steps down to the near pier. A bold, uninterrupted bevel keeps the
	# silhouettes of feet readable against the stone.
	p("32306d",[-20,792,399,779,1008,740,1649,708,1663,747,1013,757,309,806,-15,815])
	p("5461a8",[-20,794,657,758,1094,734,1431,723,1184,750,417,794,-20,812])
	p("31306b",[1524,710,1662,699,1663,740,1419,737,1314,731])
	l("868cdb",[6,809,457,786,1062,751,1585,732],2.)
	l("cd827b",[717,770,1138,747],2.)
	for x in [730,1424]:
		var y:float = 899.-x*.072
		p("101033",[x-40,y,x+36,y-5,x+44,948,x-42,962])
		p("282450",[x-40,y,x-12,y+8,x+2,949,x-42,962])
		p("4d477c",[x-40,y,x-19,y-12,x+26,y-12,x+36,y-5,x-8,y+6])
		for j in 3:l("56304e",[x-43,y+16+8*j,x+37,y+25+8*j],6.)
		l("121134",[x,y+35,x+99,y+69,x+186,y+77],12.)

func gantry() -> void:
	draw_set_transform(cable_origin-V(1414,139))
	# Oak gantry, cool rim and a warm bounce from the arch.
	p("0c0d26",[1413,671,1415,137,1468,132,1465,666])
	p("332354",[1414,668,1414,138,1434,144,1433,669])
	p("b45d53",[1413,638,1415,181,1419,575])
	p("130f2b",[1409,432,1091,191,1141,187,1442,363])
	p("39224b",[1107,194,1133,193,1426,393,1425,415])
	l("955166",[1114,209,1413,428],2.)
	p("10102a",[876,167,1513,142,1513,186,876,205])
	p("29224d",[876,167,1512,142,1500,169,882,193])
	p("8685c4",[876,166,1515,142,888,170])
	l("92536c",[1101,199,1511,186],2.3)
	for x in [892,956,1080,1196,1401,1467]:
		var y:float = 164.-(x-900)*.039
		p("151432",[x,y-6,x+18,y-7,x+19,y+40,x-1,y+44])
		l("655579",[x,y-5,x+17,y-6],2.)
		dot("574567",x+9,y+12,3.1)
		dot("0f102f",x+10,y+11,2.6)
	for i in 5:
		l("774057",[1409,459+i*8,1471,468+i*8],6.4)
		l("b06759",[1410,458+i*8,1431,461+i*8],2.3)
	box("100f2d",1395,625,93,45)
	p("332452",[1395,625,1439,622,1439,670,1395,670])
	l("905566",[1395,625,1438,622],2.)
	draw_set_transform(Vector2.ZERO)

func brackets() -> void:
	p("0e102d",[-24,684,-10,152,23,157,49,681])
	p("302049",[12,214,91,208,16,325])
	p("11112f",[0,191,171,205,171,225,0,216])
	l("6d5c94",[16,191,173,204],3.)
	p("a35757",[30,305,35,533,26,332])
	for x in [1084,1525]:
		var y:float = 354 if x<1200 else 510
		p("181034",[x,y,x-76,y-6,x-76,y+6,x-45,y+8,x,y+57])
		box("362044",x-9,y-12,18,82)
		l("864457",[x-72,y+5,x-45,y+7,x-10,y+45],2.3)
