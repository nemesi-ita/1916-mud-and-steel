extends Control
# Segni sullo schermo che si possono spegnere: salute, colpi contati a mano, mirino del cannone
var ui
var ft:Font
var ha:=0.0 # quanto si vede la salute
var hs:=100.0 # vita mostrata, scende con un attimo di ritardo
var ca:=0.0
func _process(dt:float)->void:
	var g=ui.g
	if g==null or g.pl==null: return
	var p:Player=g.pl
	hs=move_toward(hs,clampf(p.hp,0,100),dt*(45.0 if hs>p.hp else 60.0))
	var need:bool=p.hitT<4.5 or p.band>0 or p.cura>0 or absf(hs-clampf(p.hp,0,100))>.5
	var on:bool=p.alive and p.dy==null and ui.salute!=2 and (ui.salute==1 or need)
	ha=move_toward(ha,1.0 if on else 0.0,dt*(5.0 if on else 1.6))
	ca=move_toward(ca,1.0 if p.alive and p.chk>.0 else 0.0,dt*7.0)
	queue_redraw()
func _draw()->void:
	var g=ui.g
	if g==null or g.pl==null: return
	var p:Player=g.pl
	var s:=size
	if ha>.01: _salute(p,s)
	if ca>.01: _colpi(p,s)
	if p.alive and p.seat!=null and not p.seat is Tank: _cannone(p,s)
func _ombra(pos:Vector2,t:String,n:int,c:Color,al:=HORIZONTAL_ALIGNMENT_LEFT,w:=-1.0)->void:
	draw_string_outline(ft,pos,t,al,w,n,5,Color(0,0,0,.75*c.a))
	draw_string(ft,pos,t,al,w,n,c)
func _voci(p:Player)->PackedStringArray:
	var t:=PackedStringArray()
	if p.band>0 or p.cura>0: t.append("ti medicano" if p.bfree else "ti fasci la ferita")
	else:
		if p.bleed>0 and p.hp<60: t.append("perdi sangue")
		if p.arm_>0: t.append(["","braccio ferito","braccio spezzato"][p.arm_])
		if p.leg_>0: t.append(["","gamba ferita","gamba spezzata"][p.leg_])
	return t
# figura con le ferite e barra
func _salute(p:Player,s:Vector2)->void:
	var o:=Vector2(34,s.y-150)
	var a:=ha
	var ok:=Color(.80,.76,.66,.85*a)
	var f1:=Color(.86,.52,.20,.95*a)
	var f2:=Color(.80,.10,.06,.98*a)
	var pul:=.75+.25*sin(p.g.t*6.0)
	var arm:Color=[ok,f1,f2][p.arm_]
	var leg:Color=[ok,f1,f2][p.leg_]
	var tor:=ok.lerp(f2,smoothstep(80.0,20.0,p.hp))
	if p.arm_>0: arm.a*=pul
	if p.leg_>0: leg.a*=pul
	var bg:=Color(0,0,0,.40*a)
	draw_rect(Rect2(o-Vector2(10,10),Vector2(74+maxf(190.0,ft.get_string_size(", ".join(_voci(p)),HORIZONTAL_ALIGNMENT_LEFT,-1,15).x),92)),bg)
	var c:=o+Vector2(24,0)
	draw_circle(c+Vector2(0,8),6.5,ok if p.shock<.35 else f1)
	draw_line(c+Vector2(0,18),c+Vector2(0,42),tor,13)
	for e in [-1.0,1.0]:
		draw_line(c+Vector2(e*10,20),c+Vector2(e*15,33),arm if e>0 else ok,5)
		draw_line(c+Vector2(e*15,33),c+Vector2(e*13,46),arm if e>0 else ok,4.5)
		draw_line(c+Vector2(e*4,44),c+Vector2(e*6,58),leg if e>0 else ok,6)
		draw_line(c+Vector2(e*6,58),c+Vector2(e*6,72),leg if e>0 else ok,5)
	var b:=Rect2(o+Vector2(58,14),Vector2(176,11))
	draw_rect(b,Color(.10,.09,.08,.85*a))
	var hp:=clampf(p.hp,0,100)
	var col:=Color(.74,.70,.58,a).lerp(Color(.72,.10,.06,a),smoothstep(70.0,20.0,hp))
	draw_rect(Rect2(b.position,Vector2(b.size.x*hs/100.0,b.size.y)),Color(.75,.12,.08,.65*a))
	draw_rect(Rect2(b.position,Vector2(b.size.x*hp/100.0,b.size.y)),col)
	draw_rect(b,Color(0,0,0,.8*a),false,1.5)
	var t:=_voci(p)
	_ombra(o+Vector2(58,46),", ".join(t) if not t.is_empty() else "%d su 100"%roundi(hp),15,Color(.91,.88,.80,a))
	_ombra(o+Vector2(58,66),"fasce %d"%p.fasce,14,Color(.68,.64,.55,a))
func _colpi(p:Player,s:Vector2)->void:
	var c:=Vector2(s.x*.5,s.y*.70)
	var col:=Color(.93,.90,.82,ca)
	if p.wpn=="knife" or p.W.id=="flame":
		_ombra(c-Vector2(200,0),"%.0f secondi di getto"%p.fuel if p.W.id=="flame" else "coltello in mano",20,col,HORIZONTAL_ALIGNMENT_CENTER,400)
		return
	var m:int=p.W.mag
	draw_rect(Rect2(c-Vector2(190,34),Vector2(380,74)),Color(0,0,0,.42*ca))
	# le cartucce una per una, piene e vuote
	var n:=mini(m,50)
	var w:=clampf(300.0/n,5.0,16.0)
	for i in n:
		var q:=c+Vector2((i-(n-1)*.5)*w,0)
		var on:bool=i<p.mag
		draw_line(q,q-Vector2(0,17),Color(.78,.60,.26,ca) if on else Color(.30,.27,.22,.55*ca),w*.55)
		if on: draw_line(q-Vector2(0,17),q-Vector2(0,23),Color(.62,.45,.34,ca),w*.32)
	_ombra(c+Vector2(-200,28),"%d nel serbatoio, %d di riserva"%[p.mag,p.pool],19,col,HORIZONTAL_ALIGNMENT_CENTER,400)
# punto di mira fra pollice e indice, e dove la granata tocchera' terra
# collimatore del pezzo: punta e tacche della distanza, piu' un punto dove cade davvero il colpo
func _cannone(p:Player,s:Vector2)->void:
	var c:Dictionary=p.seat
	var g:Game=p.g
	var k:=Color(.04,.035,.03,.9)
	var m:=s*.5
	if p.szoom:
		var R:=s.y*.40
		draw_arc(m,R,0,TAU,90,Color(.02,.02,.018,.95),5,true)
		for e in [Vector2(-1,0),Vector2(1,0),Vector2(0,1)]: draw_line(m+e*R,m+e*13,k,2.0,true)
		for i in range(1,6):
			draw_line(m+Vector2(-9.0+i,i*R*.12),m+Vector2(9.0-i,i*R*.12),k,1.6,true)
	# il punto segue la canna, non lo sguardo
	var o:Vector3=c.arm.global_transform*Vector3(0,0,c.L)
	var d:Vector3=c.arm.global_basis.z.normalized()
	var t:=g.w.ground_ray(o,d,390)
	var q:Vector3=o+d*(t if t>0 else 390.0)
	if not g.cam.is_position_behind(q):
		var u:=g.cam.unproject_position(q)
		draw_circle(u,4.4,Color(0,0,0,.7))
		draw_circle(u,2.7,Color(.96,.80,.36,.95))
