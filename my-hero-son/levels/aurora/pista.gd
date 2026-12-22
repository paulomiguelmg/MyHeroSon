extends RefCounted
## Perfil comum à pista firme e às lajes, inclusive aos pedaços em queda.
## As juntas e os montantes seguem a posição na estrada, sem reiniciar em cada peça.

static func draw_section(canvas: CanvasItem, x: int, length: int, left := 0, right := 0) -> void:
	var end := length - right
	for y in [-20,-12]:
		canvas.draw_rect(Rect2(left,y,end-left,5),Color("0c142b"))
		canvas.draw_rect(Rect2(left,y,end-left,1),Color("8498ad"))
		canvas.draw_rect(Rect2(left,y+1,end-left,2),Color("404d67"))
	for post in range(left - posmod(x + left,24), end,24):
		_strip(canvas,left,end,post,-19,4,19,Color("0c142a"))
		_strip(canvas,left,end,post,-18,1,14,Color("7f96a6"))
		if (x + post) % 48 == 0:
			_strip(canvas,left,end,post+6,-19,5,2,Color("ffb351"))
	canvas.draw_rect(Rect2(0,0,length,27),Color("080f22"))
	canvas.draw_rect(Rect2(0,1,length,2),Color("c3eeff"))
	canvas.draw_rect(Rect2(0,4,length,3),Color("495d7d"))
	canvas.draw_rect(Rect2(0,8,length,5),Color("2b374f"))
	canvas.draw_rect(Rect2(0,14,length,1),Color("657c99"))
	canvas.draw_rect(Rect2(0,16,length,6),Color("151e34"))
	canvas.draw_rect(Rect2(0,23,length,2),Color("3a4963"))
	for base in range(-posmod(x,16), length,16):
		var joint := base + 4
		_strip(canvas,0,length,joint,8,2,2,Color("131d32"))
		_strip(canvas,0,length,joint,17,2,5,Color("3a4963"))
		if (base+x) % 64 == 0:
			_strip(canvas,0,length,joint,4,2,21,Color("0c1429"))
			_strip(canvas,0,length,joint+2,4,1,11,Color("68809b"))
			_strip(canvas,0,length,joint+6,5,9,2,Color("ffb14b"))


static func _strip(canvas: CanvasItem, left: int, right: int, x: int, y: int, width: int, height: int, color: Color) -> void:
	var start := maxi(left,x)
	var end := mini(right,x+width)
	if end > start:
		canvas.draw_rect(Rect2(start,y,end-start,height),color)
