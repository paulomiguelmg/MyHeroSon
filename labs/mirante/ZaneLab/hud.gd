extends Control
var game
func _process(_dt):
	queue_redraw()
func _draw():
	if not game: return
	var f=ThemeDB.fallback_font
	var cyan=Color("9ffaff")
	draw_set_transform(Vector2.ZERO,0,Vector2(size.x/1280.,size.y/720.))
	draw_colored_polygon(PackedVector2Array([Vector2(26,36),Vector2(253,36),Vector2(232,76),Vector2(26,76)]),Color("091628db"))
	draw_circle(Vector2(47,54),24,Color("243351"))
	draw_arc(Vector2(47,54),22,0,TAU,48,Color("bedcf2"),2,true)
	draw_circle(Vector2(47,54),14,Color("ff1641"))
	draw_circle(Vector2(47,54),8,Color("fff4db"))
	draw_string(f,Vector2(81,52),"MIGUEL  /  BASE",0,-1,13,Color.WHITE)
	for j in range(12):
		draw_rect(Rect2(81+j*12,58,10,9),cyan if j<12.*(1.-game.dash_cd/.54) else Color("244569"))
	draw_string(f,Vector2(986,52),"RUA    /    01" if game.street else "MIRANTE    /    01",HORIZONTAL_ALIGNMENT_RIGHT,252,16,Color("daecff"))
	draw_string(f,Vector2(986,72),"ACERTOS    %02d" % game.hits,HORIZONTAL_ALIGNMENT_RIGHT,252,12,cyan)
	if game.street:
		for i in 6:
			draw_rect(Rect2(30+i*34,80,31,6), Color("fa3e5c") if i<game.health else Color("344567"))
		if game.complete:
			draw_rect(Rect2(474,37,332,42),Color("071226ee"))
			draw_string(f,Vector2(474,64),"RUA LIVRE    /    R   Reiniciar",HORIZONTAL_ALIGNMENT_CENTER,332,17,cyan)
	if game.combo.stage:
		var title=["","01    CORTE","02    ASCENSÃO","ESTOCADA" if game.combo.airborne else "03    REMATE"][game.combo.stage]
		draw_string(f,Vector2(32,116),title,0,-1,17,cyan)
		for i in 3:
			draw_rect(Rect2(33+i*39,124,34,4), Color.WHITE if i<game.combo.stage else Color("32567b"))
	if not game.close:
		draw_rect(Rect2(149,663,982,33),Color("071226e8"))
		var help="A D   Mover     Ctrl   Andar     Z   Pular     X   Dash     J   Canhão     K × 3   Combo     V   Câmera     R   Reiniciar     Tab   "
		draw_string(f,Vector2(149,685),help+("Mirante" if game.street else "Rua"),HORIZONTAL_ALIGNMENT_CENTER,982,15,Color("dfedff"))
