class_name Player extends Node3D
# Il giocatore: movimento con inerzia, scivolata, tuffo, sporgersi; armi in prima persona
var g:Game
var w:World
var W:Dictionary
var cls:="fante"
var arm:="shotgun"
var next=null
var x:=0.0
var y:=0.0
var z:=0.0
var hp:=100.0
var yaw:=PI
var pitch:=0.0
var crouch:=0.0
var prone:=0.0
var wc:=false
var wp:=false
var lean:=0.0
var slide:=0.0
var stay:=false # giu' finche' non si ripreme la corsa
var ads:=0.0
var mag:=0
var pool:=0
var nades_:=3
var fuel:=0.0
var burn:=0.0
var fa:=0.0
var fl2:=0.0
var team:=0
var alive:=true
var shock:=0.0
var supp:=0.0
var dirt:=0.0
var lens:=0.0
var shake:=0.0
var stam:=1.0
var bleed:=0.0
var hitT:=99.0
var push:=Vector3.ZERO
var vel:=Vector2.ZERO
var vy:=0.0
var mv:=0.0
var bob:=0.0
var stepd:=0.0
var cd:=0.0
var cyc:=0.0
var rel:=0.0
var relT:=1.0
var stabT:=0.0
var sd:=false
var sl:=0.0
var alt:=false
var thr:=0.0
var cook:=0.0
var gone:=false
var held:=false
var band:=0.0
var mant:=0.0
var m0:Vector3
var m1:Vector3
var turn:=0.0
var tm=null
var mg=null
var wpn:="gun"
var draw:=0.0
var kick:=0.0
var id:={}
var deadT:=0.0
var dead_shown:=false
var fall:=Vector2.ZERO
var body=null
var key:={}
var clickq:=false
var prompt=null
var brt:=0.0
var hb:=0.0
var wt:=0.0
var land:=0.0
var dyaw:=0.0
var dpit:=0.0
var lag:=Vector2.ZERO
var rn:=0.0
var hid:=0.0
var recoil:=Vector2.ZERO
var dryT:=0.0
var b1:=false
var vm:Node3D
var gun:Node3D
var gunm:Node3D
var pump:Node3D
var hr:Node3D
var hl:Node3D
var kn:Node3D
var hk:Node3D
var gn:Node3D
var mhR:Node3D
var mhL:Node3D
var mhF:Node3D # mano che mira con le dita prima del lancio
var mfa:=0.0
var sleeve:Color
static var hmesh:={}
static func rnd(a:float,b:float)->float:
	return a+randf()*(b-a)
func setup(game:Game,c:String,a:String)->void:
	g=game
	w=g.w
	cls=c
	arm=a
	W=Cls.weapon(g.sc,cls,arm)
	sleeve=Color(g.sc.att.sleeve).srgb_to_linear()
	vm=Node3D.new()
	g.cam.add_child(vm)
	_view()
	spawn(true)
func eye()->Vector3:
	var e:=y+lerpf(lerpf(1.66,1.02,crouch),.34,prone)-slide*.35
	# sotto le travi si abbassa la testa: la visuale non attraversa mai il soffitto
	if low<1e8: e=maxf(y+.30,minf(e,low-.14))
	return Vector3(x,e,z)
var rm:=0 # ricovero in cui ci si trova (+ camera, - scala)
var low:=1e9 # quota del soffitto sopra la testa
func who()->Dictionary:
	var n:Array=Game.NAMES[g.sc.att.names]
	return {"n":n[0].pick_random()+" "+n[1].pick_random(),"a":randi_range(18,33),"c":n[2].pick_random(),"m":n[3].pick_random(),"t":""}
# ogni uomo comincia da zero: niente granata in mano, tasti o azioni ereditati dal caduto
func clean()->void:
	if sheet!=null:
		_map(false)
	if seat!=null:
		leave_seat(true)
	turnc=null
	key={}
	clickq=false
	gr=null
	chg=0
	use0=0
	chk0=0
	chk=0
	cura=0
	curm=null
	imp=null
	if guarda: _guarda(false)
	if peri!=null: _peri_off()
	cut=0
	thr=0
	held=false
	gone=false
	cook=0
	stabT=0
	sd=false
	sl=0
	slide=0
	stay=false
	band=0
	vel=Vector2.ZERO
	push=Vector3.ZERO
	recoil=Vector2.ZERO
	cyc=0
	kick=0
	lean=0
	draw=0
	ads=0
	shake=0
	hid=0
	fa=0
	gate=.7
var arm_:=0 # 0 sano, 1 ferito, 2 spezzato
var leg_:=0
var bende:=6 # del medico, per i compagni
var bfree:=false # medicazione dell'infermeria: non consuma fasce
var fasce:=3 # per le proprie ferite: ognuna rimette a posto tutto, anche un arto spezzato
var lw:=0.0 # quanto traballa il corpo (gamba) e il fucile (braccio)
var aw:=0.0
var swy:=Vector2.ZERO # di quanto il fucile ferito devia dal punto mirato
var tend:=0.0
var mask:=false
var maskT:=0.0 # quanto la maschera copre la visuale
var maskW:=0.0 # tempo che manca per metterla o toglierla
var sheet:Cmd.Sheet=null # carta aperta del comandante
var seat=null # cannone (dizionario) o carro (Tank) che sta usando
var szoom:=false
var sfire:=0.0
var turnc=null
var mgaim:=false
var hotm:=0.0 # canna calda: quanto fuma la volata
var carry=null # mitragliatrice portata a spalla
var give:=0.0 # mani alzate
var gave:=false
var pick:=0.0
var gasc:=0.0 # gas nell'aria attorno al viso
var smell:=0.0
var gasd:=0.0 # gas respirato
var cgh:=0.0
var dy=null # stato di chi e' in fin di vita
var gate:=0.0 # secondi in cui le armi non rispondono
# --- carica alla baionetta: si corre urlando, la lama entra, e se serve parte il colpo
var chg:=0.0 # secondi di carica rimasti
var chcd:=0.0 # fiato da riprendere prima della prossima
var chv:=0.0 # quanto il fucile e' gia' spianato
var imp=null # nemico infilzato {"s","t","shot"}
var peri=null # osservatorio in uso
const Pezzo:=preload("res://src/pezzo.gd")
var bt:Pezzo=null # batteria, se la classe e' artigliere
var oss:Pezzo=null # batteria guardata dal comandante
var guarda:=false
var sgu:=Vector2.ZERO # dove guardava prima di passare alla batteria
func _guarda(on:bool)->void:
	if on==guarda or on and (oss==null or not alive or dy!=null): return
	guarda=on
	key={}
	clickq=false
	vel=Vector2.ZERO
	if on:
		if sheet!=null: _map(false)
		if mg!=null: _leave()
		sgu=Vector2(yaw,pitch)
		oss.visto=-1
		g.ui.optic(null)
		if peri!=null: w.lente(0)
	else:
		if oss!=null and oss.seg!=null: oss._seg_end()
		yaw=sgu.x
		pitch=sgu.y
		g.cam.position=eye()
		if peri!=null: w.lente(7.0)
func spawn(first:=false)->void:
	clean()
	if next!=null:
		cls=next[0]
		arm=next[1]
		next=null
		W=Cls.weapon(g.sc,cls,arm)
		_view()
	# si rientra nella linea amica, nel punto piu' lontano dai nemici
	var hk2:=g.home()
	var bestd:=-1.0
	var bx:=0.0
	for q in 10:
		var cx:=rnd(-16,16) if first or hk2==1 else rnd(-34,34)
		for i in 60:
			if w.steep(cx,hk2,.7) or g.mgs.any(func(m):return m.k==hk2 and absf(m.x-cx)<2.0):
				cx+=.3
		var md:=99.0
		for s in g.sol:
			if s.team==1:
				md=minf(md,Vector2(s.x-cx,s.z-w.tc(cx,hk2)).length())
		if md>bestd:
			bestd=md
			bx=cx
		if first:
			break
	x=bx
	z=w.tc(x,hk2)+.1
	y=w.h(x,z)
	if cls=="comandante":
		for q in w.hq:
			if q.tm==0 and not q.r.get("gone",false) and not g.sol.any(func(s):return s.team==1 and Vector2(s.x-q.x,s.z-q.z).length()<16):
				x=q.x
				z=q.z+q.s*1.9
				y=w.h(x,z)
	if oss!=null and cls!="comandante":
		oss.close()
		oss=null
		g.spe=null
	if cls=="artigliere":
		if bt==null:
			bt=Pezzo.new()
			g.add_child(bt)
			bt.setup(g,g.cm.batt[0],self)
		bt.sit=true
		bt.b.man=self
		var q:Vector3=bt.at(0,-2.5)
		x=q.x
		z=q.z
		y=q.y
	elif bt!=null:
		bt.close()
		bt=null
	if cls=="comandante":
		if oss==null:
			oss=Pezzo.new()
			g.add_child(oss)
			oss.setup(g,g.cm.batt[0],self,true)
			g.spe=oss
	mg=null
	if carry!=null: _place(false)
	wpn="gun"
	sl=0
	turn=0
	wc=false
	wp=false
	hp=100
	vy=0
	yaw=PI if bt==null else bt.yaw0()
	pitch=.05
	mag=W.mag
	pool=W.pool
	fuel=W.fuel
	rotta=false
	burn=0
	nades_=Cls.C[cls].nades
	alive=true
	arm_=0
	leg_=0
	bende=6
	fasce=3
	lw=0
	aw=0
	tend=0
	dy=null
	mask=false
	maskT=0
	maskW=0
	gasd=0
	shock=0
	supp=0
	lens=0
	dirt=.1
	bleed=0
	rel=0
	cd=0
	mant=0
	stam=1
	crouch=0
	prone=0
	_head(true)
	body=null
	dead_shown=false
	id=who()
	_blood(0.0)
	g.ui.who(id,first)
	g.snd.master(.9,.5)
# scorciatoia dello sviluppatore: si passa subito a un altro uomo, quello di prima lo continua il gioco
func cambia(c:String,a:String)->void:
	if not alive or dy!=null or g.over>0:
		g.ui.sub("Adesso non puoi cambiare: aspetta il prossimo uomo")
		return
	if mg!=null: _leave()
	if carry!=null: _place(false)
	clean()
	var da:=Vector3(x,y,z)
	if bt==null:
		var s:=g._mk(0,x,z,yaw)
		s.y=y
		s.rm=w.sotto(x,z,y)
		s.hp=clampf(hp,40,100)
		s.brave=.75
		s.nade=mini(nades_,3)
		s.mask=mask
		match cls:
			"medico": g.fer.medic(s)
			"comandante": g.cm.officer(s)
			"fiamme": g._flamer(s)
			"assalto": g._give(s,W.mdl)
		if g.stage=="att":
			if w.in_trench(x,z)>0 and g.todo(s)<8: s.st="storm"
			elif g.out(self): s.st="adv"
			else: g._start(s,maxf(0,g.t-g.zero)+rnd(.5,3))
		else:
			s.st="hold"
			g._slot(s,g.tgt)
	# il corpo in cui si entra: un compagno di quella specialita', il piu' vicino
	var q:Sol=null
	var bd:=1e9
	if c!="artigliere":
		for s in g.sol:
			if s.team!=0 or s.hp<=0 or s.down>0 or s.burn>0 or s.mg!=null or s.cn!=null or s.has_meta("job") or s.has_meta("inf") or s.st in ["climb","evac","resa","pris","fuga"]: continue
			if s.med!=(c=="medico") or s.cmd!=(c=="comandante") or s.fl!=(c=="fiamme"): continue
			var d:=s.pos().distance_to(da)
			if d>1.0 and d<bd:
				bd=d
				q=s
	next=[c,a]
	spawn()
	if q!=null:
		x=q.x
		z=q.z
		y=w.gy(x,z,q.y+.3)
		rm=q.rm
		yaw=q.yaw
		g.sol.erase(q)
		q.morto=true
		q.hp=-999
		q.b.queue_free()
	g.ui.hint("Sei un altro uomo: %s. Quello di prima continua da solo."%Cls.C[c].n.to_lower(),5)
func set_class(c:String,a:String)->void:
	next=[c,a]
# --- armi in mano
static func hand(n:String,E:Vector3,N:Vector3,off:Vector3,sleeve:Color)->Node3D:
	if not hmesh.has(n):
		var src:ArrayMesh=SBody.M(n)
		var a:=src.surface_get_arrays(0)
		var P:PackedVector3Array=a[0]
		var C:PackedColorArray=a[Mesh.ARRAY_COLOR]
		var c0:PackedByteArray=a[Mesh.ARRAY_CUSTOM0]
		var i:Dictionary=SBody.info.fp[n]
		var el:=Vector3(i.elbow[0],i.elbow[1],i.elbow[2]).normalized()
		for k in P.size():
			if c0[k*4+1]==0:
				C[k]=Color(sleeve.r,sleeve.g,sleeve.b,0)
				var t:=P[k].dot(el)
				if t>.12:
					P[k]+=el*(t-.12)*1.5
		a[0]=P
		a[Mesh.ARRAY_COLOR]=C
		a=_manica(a,-1.0 if n.ends_with("m1") else 1.0,sleeve,false)
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		hmesh[n]=m
	var I:Dictionary=SBody.info.fp[n]
	var f:=func(e:Vector3,p:Vector3)->Basis:
		p=p.normalized()
		var d:=(e-p*p.dot(e)).normalized()
		return Basis(d,p,d.cross(p))
	var bs:Basis=f.call(E,N)*(f.call(Vector3(I.elbow[0],I.elbow[1],I.elbow[2]),Vector3(I.pn[0],I.pn[1],I.pn[2])) as Basis).transposed()
	var o:=Node3D.new()
	var mi:=MeshInstance3D.new()
	mi.mesh=hmesh[n]
	mi.material_override=SBody.mats.mani
	mi.transform=Transform3D(bs,off)
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("st",Vector4(.35,.16,0,0))
	mi.name="H"
	o.add_child(mi)
	return o
# manica intera: polsino con l'orlo, avambraccio con le pieghe, gomito e braccio che esce di scena dietro la spalla.
# Prende il posto di quella cucita sul modello, che finiva a meta' avambraccio con un bordo strappato in vista
static func _manica(a:Array,sg:float,sleeve:Color,piega:=true)->Array:
	var P:PackedVector3Array=a[0]
	var c0:PackedByteArray=a[Mesh.ARRAY_CUSTOM0]
	var c1:PackedFloat32Array=a[Mesh.ARRAY_CUSTOM1]
	var I:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	# asse dell'avambraccio: dalla mano al centro della manica
	var cs:=Vector3.ZERO
	var n:=0
	var hm:=Vector3.ZERO
	var nh:=0
	var i0:=-1
	for k in P.size():
		if c0[k*4+1]==0:
			cs+=P[k]
			n+=1
			if i0<0: i0=k
		else:
			hm+=P[k]
			nh+=1
	if n==0: return a
	cs/=n
	hm/=nh
	var ax:=(cs-hm).normalized()
	# sul fucile la direzione dell'avambraccio destro e' quella con cui la mano e' stata modellata
	var ds:=piega and sg<0
	if ds: ax=Vector3(.50,-.66,.56).normalized()
	# asse vero: retta fra il centro dell'imbocco e il centro del fondo della manica
	var t0:=1e9
	var t1:=-1e9
	for k in P.size():
		if c0[k*4+1]==0:
			t0=minf(t0,P[k].dot(ax))
			t1=maxf(t1,P[k].dot(ax))
	var A:=Vector3.ZERO
	var na:=0
	var B:=Vector3.ZERO
	var nb:=0
	for k in P.size():
		if c0[k*4+1]==0:
			var t:=(P[k].dot(ax)-t0)/(t1-t0)
			if t<.16:
				A+=P[k]
				na+=1
			elif t>.34 and t<.62:
				B+=P[k]
				nb+=1
	A/=maxi(1,na)
	B/=maxi(1,nb)
	if not ds: ax=(B-A).normalized()
	# l'orlo copre il polso
	A+=ax*(t0-A.dot(ax)-(-.016 if sg>0 else .012))
	# centrato sul polso vero, non sulla manica di prima
	var pc:=Vector3.ZERO
	var np:=0
	for k in P.size():
		if c0[k*4+1]!=0 and absf((P[k]-A).dot(ax))<.016:
			pc+=P[k]
			np+=1
	if ds: A=Vector3(.023,.020,.086)
	elif np>5:
		pc/=np
		A=pc-ax*(pc-A).dot(ax)
		if not ds: ax=(B+ax*.05-A).normalized()
	var wr:=0.0
	for k in P.size():
		if c0[k*4+1]!=0 and absf((P[k]-A).dot(ax))<.012: wr=maxf(wr,((P[k]-A)-ax*(P[k]-A).dot(ax)).length())
	wr=.042 if ds else clampf(wr+.007,.034,.050)
	# il polso: si tengono solo i vertici della mano
	var V:=PackedVector3Array()
	var N:=PackedVector3Array()
	var T:=PackedFloat32Array()
	var U:=PackedVector2Array()
	var C:=PackedColorArray()
	var K:=PackedByteArray()
	var E:=PackedFloat32Array()
	var mp:=PackedInt32Array()
	mp.resize(P.size())
	mp.fill(-1)
	var an:PackedVector3Array=a[1]
	var at:PackedFloat32Array=a[2]
	var ac:PackedColorArray=a[Mesh.ARRAY_COLOR]
	var au:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	for k in P.size():
		if c0[k*4+1]==0: continue
		mp[k]=V.size()
		V.append(P[k])
		N.append(an[k])
		for q in 4: T.append(at[k*4+q])
		U.append(au[k])
		C.append(ac[k])
		for q in 4: K.append(c0[k*4+q])
		for q in 4: E.append(c1[k*4+q])
	var J:=PackedInt32Array()
	for t in range(0,I.size(),3):
		if mp[I[t]]>=0 and mp[I[t+1]]>=0 and mp[I[t+2]]>=0:
			for q in 3: J.append(mp[I[t+q]])
	# linea del braccio: polsino, avambraccio, gomito in basso, poi verso la spalla
	var up:=Vector3.UP
	var el:=A+ax*.255
	var sh:=el+((ax*.45+Vector3(-sg*.10,.10,.92)).normalized() if piega else ax)*.34
	var uc:=Vector2.ZERO
	for k in P.size(): if c0[k*4+1]==0: uc+=au[k]
	uc/=n
	var path:=func(t:float)->Vector3:
		# t 0..1 avambraccio, 1..2 braccio; il gomito e' una curva, non uno spigolo
		var p1:=A.lerp(el,t) if t<1.0 else el.lerp(sh,t-1.0)
		if t>.72 and t<1.28:
			var k:=(t-.72)/.56
			var a1:=A.lerp(el,.72)
			var b1:=el.lerp(sh,.28)
			p1=a1.lerp(el,k).lerp(el.lerp(b1,k),k)
		return p1-Vector3(0,.012,0)*sin(clampf(t,0,1)*PI)
	var nz:=FastNoiseLite.new()
	nz.seed=7
	nz.frequency=1.0
	const S:=28
	var rings:=[]
	# orlo ripiegato all'interno, spessore vero della stoffa
	for e in [[.05,wr-.006],[.012,wr-.003],[.0,wr],[.010,wr+.0035],[.075,wr+.0045],[.082,wr+.0015]]: rings.append(e)
	for i in 58: rings.append([.09+i*1.90/57.0,-1.0])
	var b0:=V.size()
	var u:=(up-ax*up.dot(ax)).normalized()
	for ri in rings.size():
		var t:float=rings[ri][0]
		var p:Vector3=path.call(t)
		var d:=((path.call(t+.02) as Vector3)-(path.call(maxf(0,t-.02)) as Vector3)).normalized()
		u=(u-d*u.dot(d)).normalized()
		var v:=d.cross(u)
		for j in S+1:
			var an2:=float(j%S)/S*TAU
			var o:=u*cos(an2)+v*sin(an2)
			var r:float=rings[ri][1]
			if r<0:
				# larga al polso, piu' ampia al gomito, con pieghe di traverso che si addensano dove il braccio si piega
				r=wr+.002+.007*smoothstep(.0,.35,t)+.007*smoothstep(.5,1.1,t)+.008*smoothstep(1.1,2.0,t)
				var bu:=.35+1.0*smoothstep(.38,.0,absf(t-1.0))+.7*smoothstep(.22,.04,t)
				var w1:=nz.get_noise_3d(o.x*1.3,o.y*1.3,t*9.0+o.z*1.3)
				var w2:=1.0-absf(nz.get_noise_3d(o.x*.9+5.0,o.y*.9+t*2.0,t*15.0)*2.0)
				r+=(w1*.0085+maxf(0,w2-.30)*.0105)*bu
				# la stoffa pende sotto
				r+=.006*maxf(0,-o.y)*smoothstep(.08,.4,t)
			V.append(p+o*r)
			N.append(o)
			U.append(uc)
			T.append_array([v.x,v.y,v.z,1.0])
			C.append(Color(sleeve.r*1.55,sleeve.g*1.55,sleeve.b*1.55,0))
			K.append_array([c0[i0*4],0,c0[i0*4+2],0])
			# posizione a riposo sul corpo: serve alla trama della lana, alle pieghe e al fango dello shader
			var bq:=p+o*r
			E.append_array([bq.x-sg*.30,1.42+bq.y,bq.z,3.0])
	for ri in rings.size()-1:
		for j in S:
			var q:=b0+ri*(S+1)+j
			J.append_array([q,q+1,q+S+1,q+1,q+S+2,q+S+1])
	# normali dalla superficie vera, cosi' le pieghe prendono luce
	var NN:=PackedVector3Array()
	NN.resize(V.size())
	for t in range(0,J.size(),3):
		if J[t]<b0: continue
		var fn:=(V[J[t+2]]-V[J[t]]).cross(V[J[t+1]]-V[J[t]])
		for q in 3: NN[J[t+q]]+=fn
	for ri in rings.size():
		var q0:=b0+ri*(S+1)
		var s0:=NN[q0]+NN[q0+S]
		NN[q0]=s0
		NN[q0+S]=s0
	for k in range(b0,V.size()):
		var m:=NN[k].normalized()
		N[k]=m if m.dot(N[k])>0 or k<b0+3*(S+1) else -m
	var out:=[]
	out.resize(Mesh.ARRAY_MAX)
	out[0]=V
	out[1]=N
	out[2]=T
	out[Mesh.ARRAY_COLOR]=C
	out[Mesh.ARRAY_TEX_UV]=U
	out[Mesh.ARRAY_CUSTOM0]=K
	out[Mesh.ARRAY_CUSTOM1]=E
	out[Mesh.ARRAY_INDEX]=J
	return out
# presa sull'arma: mani modellate direttamente attorno a calcio e astina
static func grip(n:String,off:Vector3,sleeve:Color)->Node3D:
	if not hmesh.has(n):
		var a:=SBody.M(n).surface_get_arrays(0)
		var C:PackedColorArray=a[Mesh.ARRAY_COLOR]
		var c0:PackedByteArray=a[Mesh.ARRAY_CUSTOM0]
		for k in C.size():
			if c0[k*4+1]==0:
				C[k]=Color(sleeve.r,sleeve.g,sleeve.b,0)
		a[Mesh.ARRAY_COLOR]=C
		a=_manica(a,1.0 if n=="gripL" else -1.0,sleeve)
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		hmesh[n]=m
	var o:=Node3D.new()
	var mi:=MeshInstance3D.new()
	mi.mesh=hmesh[n]
	mi.material_override=SBody.mats.mani
	mi.position=off
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("st",Vector4(.35,.16,0,0))
	mi.name="H"
	o.add_child(mi)
	return o
func _view()->void:
	for c in vm.get_children():
		c.queue_free()
	hmesh.clear()
	gun=Node3D.new()
	vm.add_child(gun)
	gunm=Game.weapon_node(W.mdl)
	gun.add_child(gunm)
	for m in gunm.find_children("*","GeometryInstance3D",true,false)+([gunm] if gunm is GeometryInstance3D else []):
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end=0
	pump=null
	for m in gunm.find_children("*Guarda_low*","",true,false):
		pump=m
	hr=grip("gripR",Vector3(0,W.ry,0),sleeve)
	if W.id=="pistol":
		hr=hand("fkm1",Vector3(.20,-.34,.92),Vector3(-1,.06,-.16),Vector3(.004,.004,.012),sleeve)
	vm.add_child(hr)
	hl=grip("gripL",Vector3.ZERO,sleeve)
	gun.add_child(hl)
	hl.position=Vector3(0,W.ly,W.lh)
	hl.visible=W.id!="pistol"
	hk=hand("fkm1",Vector3(.26,-.42,.87),Vector3(-1,.22,-.05),Vector3.ZERO,sleeve)
	kn=Node3D.new()
	vm.add_child(kn)
	kn.add_child(hk)
	var km:=MeshInstance3D.new()
	km.mesh=SBody.M("knife_"+("de" if g.sc.att.kit.begins_with("de") else g.sc.att.kit))
	kn.add_child(km)
	km.name="K"
	kn.visible=false
	gn=Node3D.new()
	vm.add_child(gn)
	gn.add_child(World.scn(("stick_grenade" if g.sc.att.nade=="stick" else "f1")).instantiate())
	gn.scale=Vector3.ONE*.85
	gn.visible=false
	mhR=hand("fkm1",Vector3(.22,-.40,.88),Vector3(-1,.05,-.32),Vector3.ZERO,sleeve)
	mhL=hand("fk1",Vector3(-.22,-.40,.88),Vector3(1,.05,-.32),Vector3.ZERO,sleeve)
	mhF=hand("fp1",Vector3(-.62,-.62,.48),Vector3(.62,.10,-.78),Vector3.ZERO,sleeve)
	vm.add_child(mhF)
	mhF.visible=false
	for q in [mhR,mhL]:
		vm.add_child(q)
		q.visible=false
var vb:=0.0
func _blood(a:float)->void:
	vb=clampf(a,0,.6)
	for q in vm.find_children("H","MeshInstance3D",true,false):
		q.set_instance_shader_parameter("st",Vector4(.35,.16,vb,0))
	if gunm:
		for q in gunm.find_children("*","MeshInstance3D",true,false):
			q.set_instance_shader_parameter("blood",vb*.9)
	for q in vm.find_children("K","MeshInstance3D",true,false):
		q.set_instance_shader_parameter("blood",vb*1.4)
# --- comandi
func input(e:String)->void:
	if g.over:
		return
	if dy!=null:
		_choice(e)
		return
	if not alive:
		if dead_shown and deadT>4.6 and e=="jump":
			_respawn()
		return
	if gate>0 and not e in ["crouch","prone"]:
		return
	if gr!=null:
		if e in ["fire","melee","knife"]:
			gr.m+=.095 if wpn!="knife" else .12
			shake=maxf(shake,.35)
			if randf()<.4:
				g.snd.play("grunt",null,.5)
		return
	if imp!=null:
		if e=="fire": imp.shot=true
		return
	if e=="pezzo":
		if cls!="comandante": g.ui.sub("Solo il comandante può seguire il tiro dalla batteria")
		else: _guarda(not guarda)
		return
	if guarda:
		if e in ["jump","use"] and oss.seg!=null: oss._seg_end()
		return
	if peri!=null:
		_peri_in(e)
		return
	if bt!=null and sheet==null and (bt.sit or e in ["use","map"]):
		bt.input(e)
		return
	if sheet!=null:
		match e:
			"fire":
				g.cm.ask(sheet.c.x,sheet.c.y)
			"knife","reload":
				g.cm.sel=(g.cm.sel+1)%3
				if bt!=null: bt.b.k=g.cm.sel
				sheet.queue_redraw()
			"map","aim","use":
				_map(false)
		return
	if e in ["map","spot"]:
		if cls!="comandante":
			g.ui.sub("Serve il comandante, oppure il telefono dell’osservatorio dietro la seconda linea")
		elif e=="map":
			_map(true)
		else:
			_spot()
		return
	if seat!=null:
		_seat_in(e)
		return
	if mg!=null:
		if e in ["use","jump"]:
			_leave()
		elif e=="reload":
			_belt()
		elif e=="aim":
			mgaim=not mgaim
		elif e=="crouch":
			_unbolt()
		return
	if mg!=null or turn>0:
		return
	if carry!=null and not e in ["use","crouch","prone","jump","mask"]:
		return
	match e:
		"mask":
			if maskW<=0 and thr<=0 and rel<=0 and band<=0:
				maskW=1.5 if not mask else .8
				gate=maskW
				g.snd.play("slide",null,.35,1.5)
		"use":
			# con un'arma a terra vicino si decide al rilascio: tocco breve = rifornimento o altro, pressione lunga = raccoglie
			if carry==null and _gun_near()!=null and g.um.near_pl()==null: use0=.001
			else: _act()
		"reload":
			if key.get("reload",false): chk0=.001
			elif wpn=="knife": _swap("gun")
			else: _reload()
		"melee":
			if wpn=="knife":
				_slash()
			elif not _charge():
				_stab()
		"knife":
			_swap("gun" if wpn=="knife" else "knife")
		"nade":
			var vic=_granata_vicina()
			if vic!=null and thr<=0:
				_afferra(vic)
				return
			if rel>0:
				rel=0
				g.snd.play("click",null,.4,1.3)
			if thr<=0 and nades_>0:
				thr=.001
				held=true
				cook=0
				gone=false
				_presa(null)
				g.snd.play("click",null,.6)
		"crouch":
			wc=not wc
			wp=false
		"prone":
			if not wp and mv>.75 and key.get("run",false):
				vel*=1.35
				vy=1.5
				stay=true
				y+=.05
				g.snd.play("slide",null,.7)
				g.snd.play("grunt",null,.3)
			wp=not wp
			wc=false
		"jump":
			_mantle()
		"heal":
			if (hp<100 or arm_>0 or leg_>0) and band<=0:
				if fasce<=0:
					g.ui.sub("Fasce finite: raggiungi l’infermeria")
				else:
					band=2.6
					g.ui.sub("Ti fasci la ferita")
# tasto della ricarica rilasciato: se la pressione era breve si ricarica, altrimenti si stava solo contando
func input_up(e:String)->void:
	if e=="use":
		var br:=use0>0 and use0<.35
		use0=0.0
		if br and alive and dy==null and gr==null and imp==null and gate<=0 and mg==null and seat==null and peri==null: _act()
		return
	if e!="reload": return
	var short_:=chk0>0 and chk0<.28
	chk0=0.0
	chk=0.0
	if not short_ or not alive or dy!=null or gr!=null or imp!=null: return
	if wpn=="knife": _swap("gun")
	else: _reload()
var use0:=0.0 # da quanto e' premuto il tasto Usa accanto a un'arma
var chk0:=0.0 # da quanto e' premuto
var chk:=0.0 # sta contando i colpi
var chv2:=0.0
var cura:=0.0 # un medico lo sta curando
var curm=null
# una granata nemica ai propri piedi si puo' ributtare; se arriva in volo a portata di mano si prende al volo
var rotta:=false # il lanciafiamme e' scoppiato: non lo raccoglie piu' nessuno
var presa=null # granata non sua che ha in mano: {type,dif}
var miccia:=4.4
func _granata_vicina():
	var b=null
	var bd:=1e9
	var f:=Vector3(sin(yaw),0,cos(yaw))
	for n in g.nades:
		if n.own==self and n.t<.6: continue
		var d:=Vector2(n.p.x-x,n.p.z-z).length()
		var pie:bool=d<1.35 and absf(n.p.y-y)<.55
		var q:Vector3=n.p-Vector3(x,y+1.25,z)
		var volo:bool=n.p.y-y>.55 and q.length()<1.75 and (q.dot(f)>.05 or q.length()<.7)
		if (pie or volo) and d<bd:
			bd=d
			b=n
	return b
func _presa(n)->void:
	presa=n
	miccia=4.4
	var tp:String=g.sc.att.nade if n==null else n.type
	if gn.get_meta("tp",g.sc.att.nade)!=tp:
		for c in gn.get_children(): c.queue_free()
		gn.add_child(World.scn("stick_grenade" if tp=="stick" else "f1").instantiate())
		gn.set_meta("tp",tp)
func _afferra(n:Dictionary)->void:
	var volo:bool=n.p.y-y>.55
	g.nades.erase(n)
	n.n.queue_free()
	if rel>0: rel=0
	_presa({"type":n.type,"dif":n.dif})
	# la miccia continua a bruciare: resta il tempo che le restava
	miccia=maxf(.05,n.f)+.4
	cook=0
	thr=.10
	held=true
	gone=false
	g.snd.play("grunt",null,.5)
	g.snd.play("click",null,.6)
	g.ui.sub("Presa al volo!" if volo else "L’hai raccolta: lanciala!",true)
# parte solo di corsa, con la baionetta in canna e un po' di fiato
func _charge()->bool:
	if not W.get("bay",false) or chg>0 or chcd>0 or stam<.30 or mv<.55 or not key.get("run",false) or not key.get("fwd",false) or prone>.4 or thr>0 or rel>0 and W.one<=0 or mant>0 or band>0 or leg_>0 or arm_>1 or mask: return false
	chg=3.6
	rel=0
	wc=false
	wp=false
	g.snd.play("warcry" if randf()<.5 else "yell",null,1.0,rnd(.95,1.05))
	g.ui.sub("Carica!",true)
	# chi vi vede arrivare urlando perde un istante, e i compagni vicini si buttano con voi
	for s in g.sol:
		var d:=Vector2(s.x-x,s.z-z).length()
		if s.team==1 and d<16 and randf()<.5: s.cd=maxf(s.cd,rnd(.5,1.1))
		elif s.team==0 and d<9 and s.st in ["adv","storm"] and randf()<.6 and s.brave<.9: s.brave=.9
	return true
func _charge_step(dt:float)->void:
	chcd=maxf(0,chcd-dt)
	chv=move_toward(chv,1.0 if chg>0 or imp!=null else 0.0,dt*5.0)
	if chg<=0: return
	chg-=dt
	stam=maxf(0,stam-dt*.20)
	shake=maxf(shake,.10)
	var b:=_front(1.75,.80)
	if b!=null and b.down<=0 and not b.st in ["climb"]:
		_impale(b)
		return
	# si ferma contro un ostacolo, sul filo spinato o se si molla la corsa
	if chg<3.1 and vel.length()<1.7 or not key.get("fwd",false) or w.wire_at(x,z)!=null or chg<=0:
		chg=0
		chcd=5.0
		stam=minf(stam,.22)
		g.snd.play("breath",null,.7,1.1)
func _impale(b:Sol)->void:
	chg=0
	chcd=6.0
	stam=minf(stam,.35)
	imp={"s":b,"t":0.0,"shot":false,"yaw":yaw}
	if b.mg!=null:
		b.mg.gun=null
		b.mg=null
	if b.cn!=null:
		b.cn.gun=null
		b.cn=null
	vel*=.35
	shake=1.0
	recoil+=Vector2(0,.05)
	var f:=Vector3(sin(yaw),0,cos(yaw))
	var p:Vector3=b.b.bone(SBody.CHEST).origin
	b.b.wound(SBody.CHEST,p-f*.12+Vector3(0,.05,0),.2)
	g.fx.blood(p,-f*.3+Vector3(0,.2,0),2.2)
	g.fx.blood(p+f*.2,f,1.8)
	g.snd.play("flesh",null,1.1)
	g.snd.play("scream",p,1.0,rnd(.95,1.1),9)
	_blood(vb+.30)
	lens=minf(.8,lens+.2)
# il nemico resta sulla lama: spinto indietro, le mani sulla canna
func hold_imp(s:Sol,dt:float)->void:
	var f:=Vector3(sin(yaw),0,cos(yaw))
	var u:=minf(1,imp.t/.25)
	var d:float=lerpf(1.35,1.02,u)
	s.x=lerpf(s.x,x+f.x*d,minf(1,dt*18))
	s.z=lerpf(s.z,z+f.z*d,minf(1,dt*18))
	s.y=lerpf(s.y,maxf(w.gy(s.x,s.z,s.y+.3),y-.2),minf(1,dt*12))
	s.yaw=yaw+PI
	s.want=s.yaw
	s.b.position=s.pos()
	s.b.rotation=Vector3(-.12*u,s.yaw,.05*sin(g.t*11))
	s.b.play("port",.12,.4)
	s.pose_="port"
	s.b.ap.advance(dt)
	var sk:=s.b.sk
	Game.Umano.rot(sk,SBody.SPINE,.34*u,0,.05)
	Game.Umano.rot(sk,SBody.HEAD,.30*u,.15*sin(g.t*5))
	sk.force_update_all_bone_transforms()
	var I:=sk.global_transform.affine_inverse()
	var q:=g.cam.global_position+f*.80-Vector3(0,.36,0)
	Game.Umano.limb(sk,SBody.UPL,SBody.LOL,SBody.HAL,I*(q+Vector3(.03,0,0)),Vector3(1,-.6,0))
	Game.Umano.limb(sk,SBody.UPR,SBody.LOR,SBody.HAR,I*(q-Vector3(.03,.05,0)),Vector3(-1,-.6,0))
	if s.b.gun: s.b.gun.visible=false
	s.b.face(1,0)
func _imp_step(dt:float)->void:
	var s:Sol=imp.s
	imp.t+=dt
	chcd=6.0
	chv=1.0
	y=lerpf(y,w.gy(x,z,y+.25),minf(1,dt*12))
	yaw=lerp_angle(yaw,imp.yaw,minf(1,dt*6))
	pitch=lerpf(pitch,-.10,minf(1,dt*5))
	var f:=Vector3(sin(yaw),0,cos(yaw))
	prompt="%s per sparare"%Keys.key("fire") if mag>0 and cyc<=0 and not imp.shot else null
	if s.hp<=0:
		imp=null
		prompt=null
		return
	# si spinge ancora un passo
	if imp.t<.35:
		_axis(0,f.x*dt*1.8)
		_axis(1,f.z*dt*1.8)
	if imp.shot and imp.t>.22 and mag>0 and cyc<=0:
		if not g.ui.ammo: mag-=1
		cyc=W.cd
		b1=false
		kick=1.0
		recoil+=Vector2(rnd(-.02,.02),.09)
		var p:Vector3=s.b.bone(SBody.CHEST).origin
		g.fx.muzzle(p-f*.30,f,1.2,true)
		g.snd.play(Snd.GUN.get(W.mdl,"smle"),null,1.0)
		s.b.rotation=Vector3(0,s.yaw,0)
		s.b.wound(SBody.CHEST,p+f*.12,.24)
		g.fx.blood(p+f*.15,f+Vector3(0,.15,0),4.0)
		g.fx.gore(p+f*.15,12,5)
		g._chunk(p,2,f*3)
		w.stain(s.x+f.x,s.z+f.z,1.0,0,.9)
		s.st="hold" if s.st=="resa" else s.st
		g.kill(s,f*2.0+Vector3(0,.3,0),0.0,SBody.GUTS if randf()<.35 else 0,1,f*30)
		_blood(vb+.25)
		lens=minf(.9,lens+.35)
		shake=1.2
	elif imp.t>.95:
		# stivale sul petto e lama fuori
		s.b.rotation=Vector3(0,s.yaw,0)
		var p:Vector3=s.b.bone(SBody.CHEST).origin
		g.fx.blood(p,-f*.6+Vector3(0,.3,0),2.6)
		g.snd.play("flesh",null,.9,.85)
		g.snd.play("grunt",null,.6)
		w.stain(s.x,s.z,.9,0,.85)
		_felled(s,f*1.6)
		stabT=0
		shake=.6
	else: return
	imp=null
	prompt=null
	cd=maxf(cd,.35)
func _respawn()->void:
	spawn()
	for i in 6:
		if g.sol.filter(func(s):return s.team==0).size()+g.queue<g.Q.att+4:
			g.queue+=1
	g.ui.alive()
func _swap(n:String)->void:
	if wpn==n or thr>0 or stabT>0 or sl>0 or mant>0 or band>0:
		return
	wpn=n
	rel=0
	draw=1
	g.snd.play("metal" if n=="knife" else "click",null,.25,1.9)
func _slash()->void:
	if sl>0 or thr>0 or mant>0 or band>0:
		return
	rel=0
	sl=.44
	sd=false
	alt=not alt
	g.snd.play("breath",null,.4,1.9)
func _stab()->void:
	if stabT>0 or thr>0 or mant>0:
		return
	rel=0
	stabT=.62
	sd=false
	rel=0
	g.snd.play("grunt",null,.4)
func _reload()->void:
	if W.id=="flame" or rel>0 or mag>=W.mag or pool<=0 or thr>0:
		return
	rel=W.one if W.one>0 else (W.rel if W.rel>0 else (1.0+(W.mag-mag)*.62 if W.gun=="lebel" else (3.6 if W.gun=="smle" and mag==0 else 2.7)))
	relT=rel
	g.snd.play("bolt",null,.6)
func _front(rng:float,cone:float)->Sol:
	var f:=Vector2(sin(yaw),cos(yaw))
	var b:Sol=null
	var bd:=rng
	for s in g.sol:
		if s.team==1:
			var d:=Vector2(s.x-x,s.z-z)
			var l:=d.length()
			if l<bd and d.dot(f)/maxf(l,.01)>cone and absf(s.y-y)<1.95 and not g.divisi(self,s):
				bd=l
				b=s
	return b
# parte del corpo su cui cade lo sguardo: 2 testa, 1 torace, 0 ventre, 3/5 braccia, 7/10 gambe
func _aimreg(b:Sol)->int:
	var o:=eye()
	var d:=-g.cam.global_basis.z
	var R:=1
	var bs:=1e9
	var up:=Vector3(0,.10,0)
	for e in [[SBody.HEAD,SBody.HEAD,.13,2],[SBody.CHEST,SBody.CHEST,.22,1],[SBody.SPINE,SBody.HIPS,.19,0],[SBody.UPL,SBody.LOL,.10,3],[SBody.UPR,SBody.LOR,.10,5],[SBody.THL,SBody.SHL,.14,7],[SBody.THR,SBody.SHR,.14,10],[SBody.SHL,SBody.FTL,.12,7],[SBody.SHR,SBody.FTR,.12,10]]:
		var p:Vector3=(b.b.bone(e[0]).origin+b.b.bone(e[1]).origin)*.5+(up if e[3]==2 else Vector3.ZERO)
		if e[3]==1: p+=Vector3(0,.16,0)
		var t:=maxf(.1,(p-o).dot(d))
		var q:float=(o+d*t).distance_to(p)/float(e[2])
		if q<bs: bs=q;R=e[3]
	return R
func _cut()->void:
	var f:=Vector3(sin(yaw),0,cos(yaw))
	var b:=_front(1.95,.62)
	if b: _blade(b,f,_aimreg(b),false);return
	_poke(f,1.7)
# la lama: in testa uccide, altrove ferisce. Il coltello vuole piu' colpi, la baionetta decide lo scontro
func _blade(b:Sol,f:Vector3,rg:int,bay:bool)->void:
	var bo:int=SBody.RBONE[rg]
	var p:Vector3=b.b.bone(bo).origin-f*(.07 if rg==2 else .12)+Vector3(0,.04,0)
	b.b.wound(bo,p,.13 if rg==2 else .16)
	g.fx.blood(p,-f*.4+Vector3(0,.3,0),2.4 if rg==2 or bay else 1.5)
	g.snd.play("flesh",null,1)
	w.stain(b.x,b.z,.6,0,.8)
	_blood(vb+(.28 if bay else .18))
	lens=minf(.8,lens+(.28 if bay else .16))
	shake=maxf(shake,.35)
	if b.st in ["resa","pris"]: b.set_meta("fuc",true)
	if rg==2:
		g.snd.play("gurg",p,1)
		var r=g.kill(b,f*.6,0.0,0,2,f*9)
		if r: g._spurt(r,SBody.NECK,rnd(5,9))
		return
	if bay and rg<2:
		# trafitto al torace: a terra in fin di vita, tocca a te decidere
		_felled(b,f)
		return
	b.hp-=rnd(38,55) if bay else rnd(20,33)
	if b.hp<=0:
		if rg<2: _felled(b,f)
		else: g.kill(b,f*.4,rnd(6,18),0,rg,f*10)
		return
	g.stagger(b,f)
	if rg>=7:
		b.limp=true
		if bay or randf()<.5:
			b.set_meta("gin",rnd(5,9))
			b.hd=1.0
			if g.fx.near(p,6): g.ui.sub("Colpito alla gamba: è in ginocchio, ma non molla")
	elif rg>2:
		b.acc_+=.5
		if bay and randf()<.45 and not b.nogun and not b.med:
			g.drop_gun(b,f*1.2+Vector3(0,1,0))
			b.nogun=true
func _felled(b:Sol,f:Vector3)->void:
	b.set_meta("pl",true) # l'agonia scelta qui non viene accorciata
	var r=g.kill(b,f*.5,rnd(16,38),0,1,f*14)
	if r:
		r.erase("end")
		r.judged=true
		r.cough=rnd(.8,2.0)
		g._spurt(r,SBody.CHEST,rnd(3,6))
		fin=r
		finT=9.0
		if g.ui.hintT<0: g.ui.hint("È in fin di vita. Un altro colpo per finirlo, oppure lascialo lì.",4)
var fin=null # nemico a terra in fin di vita
var finT:=0.0
# il nemico ti colpisce: poco danno al corpo, la testa non perdona
func stab(s:Sol,chg2:=false)->void:
	if not alive or g.over: return
	var from:=s.pos()
	# chi sta affondando a sua volta puo' deviare la lama
	if (stabT>.15 or sl>.12 or chg>0) and randf()<.40:
		g.snd.play("clang",null,.6,1.5)
		g.fx.add("spark",eye()+Vector3(sin(yaw),-.2,cos(yaw))*.8,FX.rv(3),.006,.003,.25,Color(1,.7,.35))
		shake=maxf(shake,.5)
		recoil+=Vector2(rnd(-.06,.06),.03)
		s.cd=rnd(.5,1.0)
		return
	if g.ui.god: lens=minf(1,lens+.12);shake=maxf(shake,.4);return
	g.snd.play("flesh",null,1.0)
	g.snd.play("hurt",null,.7)
	lens=minf(1,lens+.28)
	shake=maxf(shake,.9)
	hitT=0
	bleed=minf(1,bleed+.18)
	_blood(vb+.2)
	recoil+=Vector2(rnd(-.08,.08),rnd(.02,.06))
	var u:=Vector2(x-s.x,z-s.z).normalized()
	vel+=u*1.6
	var tx:=randf()
	if tx<.06:
		hp=0
		g.ui.sub("La lama ti prende alla gola",true)
		_die(from,false)
		return
	hp-=rnd(20,34) if chg2 else rnd(11,21)
	if tx<.28:
		arm_=maxi(arm_,1)
		g.ui.sub("Ferito al braccio")
	elif tx<.46:
		leg_=maxi(leg_,1)
		g.ui.sub("Ferito alla gamba")
	else: g.ui.sub("Baionettata al fianco" if not s.nogun and not s.gt in Game.Umano.PST else "Coltellata al fianco")
	if hp<=0: _down(from,false,1,0)
func _poke(f:Vector3,rng:float)->void:
	for r in g.rag:
		var c:Vector3=r.b.bone(SBody.CHEST).origin
		var d:=c-Vector3(x,c.y,z)
		if d.length()<rng and d.dot(f)>0:
			g.fx.blood(c,Vector3(0,.5,0),1)
			g.snd.play("flesh",null,.9)
			_blood(vb+.12)
			if r.agony>0:
				r.agony=0
				r.crawl=null
				g.snd.play("gurg",c,.8)
			g._wake(r)
			r.b.shove(SBody.CHEST,f*14)
			return
	g.snd.play("breath",null,.25,1.7)
func _thrust()->void:
	var f:=Vector3(sin(yaw),0,cos(yaw))
	var b:=_front(2.55 if W.bay else 1.8,.72)
	if not b:
		_poke(f,2)
		return
	var p:Vector3=b.b.bone(SBody.CHEST).origin
	if not W.bay:
		var v:=f*1.1+Vector3(0,.15,0)
		g.snd.play("bone",null,1)
		if randf()<.5:
			var hp2:Vector3=b.b.bone(SBody.HEAD).origin
			g.fx.blood(hp2,f+Vector3(0,.2,0),1.8)
			g._helmet_off(b,f*3+Vector3(0,2,0))
			g.kill(b,v,rnd(4,14) if randf()<.5 else 0.0,0,2,f*14)
		else:
			g.knock(b,v,rnd(1.8,3.4))
		shake=.4
		return
	g.snd.play("scream",p,.9)
	_blade(b,f,_aimreg(b),true)
# --- mitragliatrici
func _near_mg():
	var b=null
	var bd:=1.9
	for m in g.mgs:
		if m==carry: continue
		var d:=minf(Vector2(m.x-x,m.z-z).length(),Vector2(m.gx-x,m.gz-z).length())
		if d<bd and absf(y-w.h(m.x,m.z))<1.2:
			bd=d
			b=m
	return b
func _mgst(m)->String:
	return "no" if m.team==1 and m.gun!=null else ("prendi" if m.team==1 and not m.flip else "ok")
func _use()->void:
	var m=_near_mg()
	if m==null or thr>0 or mant>0 or band>0:
		return
	var s:=_mgst(m)
	if s=="no":
		g.ui.sub("C’è ancora il servente")
		return
	if s=="prendi":
		turn=1.5
		tm=m
		g.ui.sub("Stacchi l’arma dal suo affusto")
		g.snd.play("bolt",null,.7,.7)
		return
	_mount(m)
func _mount(m)->void:
	if m.gun!=null:
		var q:Sol=m.gun
		q.mg=null
		m.gun=null
		q.st="wait"
		q.wait=maxf(0,g.t-g.zero)+rnd(1.5,5)
		q.lane=q.x+rnd(-9,9)
		q.run=true
		q.away=true
		var bd:=1e9
		for l in w.ladders:
			if absf(l[0]-m.x)>4 and absf(l[0]-q.x)<bd:
				bd=absf(l[0]-q.x)
				q.lad=l
	mg=m
	mgaim=false
	x=m.x
	z=m.z
	wc=false
	wp=false
	rel=0
	sl=0
	stabT=0
	yaw=m.dir+clampf(Game.ang(yaw-m.dir),-.9,.9)
	pitch=0
	vel=Vector2.ZERO
	m.jam=0
	g.snd.play("bolt",null,.8,.8)
	if g.ui.hintT<0: g.ui.hint("%s per caricarla in spalla e portarla altrove"%Keys.key("crouch"),4)
	for q in [mhR,mhL]:
		q.reparent(m.arm,false)
		q.visible=true
	var gp:Array={"mg08":[Vector3(.045,.03,.44),Vector3(-.045,.03,.44)],"vickers":[Vector3(.045,.0,.44),Vector3(-.045,.0,.44)],"hotchkiss":[Vector3(0,-.10,.41),Vector3(-.04,-.04,.30)]}[m.type]
	mhR.position=gp[0]
	mhL.position=gp[1]
# --- la mitragliatrice si porta a spalla e si piazza dove il terreno e' in piano: anche quelle prese al nemico
var vmg:Node3D=null # il pezzo visto dagli occhi di chi lo porta
var dove=null # punto buono davanti a se': [posizione, distanza]
func _mani(m)->void:
	if vmg!=null and is_instance_valid(vmg): vmg.queue_free()
	vmg=null
	dove=null
	carry=m
	if m==null: return
	vmg=Node3D.new()
	g.cam.add_child(vmg)
	var a:Node3D=m.arm.duplicate()
	vmg.add_child(a)
	a.transform=Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
	for q in a.find_children("*","GeometryInstance3D",true,false):
		q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.transparency=0.0
		if q.get_parent()!=a and q.name=="H": q.visible=false
	vmg.position=Vector3(.30,-.36,-.42)
	vmg.rotation=Vector3(.16,-.10,.10)
func _unbolt()->void:
	var m=mg
	_leave()
	_solleva(m)
func _solleva(m)->void:
	if m==null or not m in g.mgs: return
	m.gun=null
	m.team=0
	m.flip=true
	m.rl=0
	_mani(m)
	_velo(m,.55)
	m.n.visible=false
	g.snd.play("metal",null,.5,.8)
	g.ui.sub("Hai caricato la mitragliatrice in spalla")
	g.ui.hint("Cerca un punto in piano: dove l’arma si può piazzare ne vedi la sagoma. %s per piazzarla."%Keys.key("use"),7)
# sagoma trasparente mentre si cerca il posto
static func _velo(m,k:float)->void:
	for q in m.n.find_children("*","GeometryInstance3D",true,false):
		q.transparency=k
		q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if k>0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
# superficie piana davanti a se': il fondo di una buca, il campo o il parapetto, purche' la canna abbia la via libera
func _piazza():
	if w.roofed(x,z) and w.cei(x,z,y)<1e8: return null
	var f:=Vector2(sin(yaw),cos(yaw))
	# prima piu' avanti, dove la sagoma si vede; attaccata ai piedi solo se non c'e' altro
	for d:float in [1.25,1.40,1.55,1.10,1.70,.95,1.85,2.0,.80]:
		var px:=x+f.x*d
		var pz:=z+f.y*d
		var h0:=w.h(px,pz)
		if h0-y<-.75 or h0-y>1.50 or w.roofed(px,pz) or w.solid(px,pz,h0,.6) or w.acqua(px,pz)>-1e8: continue
		var lo:=h0
		var hi:=h0
		for i in 8:
			var q:=w.h(px+cos(i*TAU/8)*.36,pz+sin(i*TAU/8)*.36)
			lo=minf(lo,q)
			hi=maxf(hi,q)
		if hi-lo>.20: continue
		# la volata non deve finire contro la terra
		if w.h(px+f.x*.9,pz+f.y*.9)>h0+.36 or w.h(px+f.x*1.6,pz+f.y*1.6)>h0+.55: continue
		if g.mgs.any(func(m):return m!=carry and Vector2(m.gx-px,m.gz-pz).length()<1.0): continue
		return [Vector3(px,h0,pz),d]
	return null
var dvT:=0.0
func _porta(dt:float)->void:
	var m=carry
	if not m in g.mgs:
		_mani(null)
		return
	dvT-=dt
	if dvT<=0:
		dvT=.08
		dove=_piazza()
	m.n.visible=dove!=null
	if dove!=null:
		m.n.position=dove[0]-Vector3(0,.06,0)
		m.n.rotation.y=yaw+PI
		m.arm.rotation=Vector3.ZERO
	# finche' la si porta, l'arma e' dov'e' lui
	m.x=x
	m.z=z
	m.gx=x
	m.gz=z
	if vmg!=null: vmg.position=Vector3(.30+sin(bob)*.012,-.36-absf(cos(bob))*.020*minf(1,mv*2),-.42)
# piazzata=false: chi la portava e' caduto, l'arma resta dov'e'
func _place(piazzata:=true)->void:
	var m=carry
	var q=dove
	if piazzata:
		q=_piazza()
		if q==null:
			g.ui.sub("Qui il terreno non è in piano")
			return
	else:
		var f0:=Vector2(sin(yaw),cos(yaw))
		q=[Vector3(x+f0.x*.5,w.h(x+f0.x*.5,z+f0.y*.5),z+f0.y*.5),.5]
	_mani(null)
	_velo(m,0.0)
	var f:=Vector2(sin(yaw),cos(yaw))
	var P:Vector3=q[0]
	m.gx=P.x
	m.gz=P.z
	var b:float=minf(q[1],.95)
	m.x=P.x-f.x*b
	m.z=P.z-f.y*b
	m.dir=yaw
	m.yaw=yaw
	m.pit=0
	m.flip=true
	m.bk=false
	m.team=0
	# la linea a cui appartiene decide chi, fra i compagni, puo' andarci
	m.k=0
	for k in w.tr:
		if k!=-4 and absf(w.tc(P.x,k)-P.z)<3.2: m.k=k
	m.n.position=P-Vector3(0,.06,0)
	m.n.rotation=Vector3(0,yaw+PI,0)
	m.y=P.y-.06+m.H
	m.n.visible=true
	g.aim_mg(m)
	g.snd.play("thud",null,.8,.8)
	if piazzata: g.ui.sub("Mitragliatrice in postazione")
func _leave()->void:
	mg=null
	g.snd.play("click",null,.5)
	for q in [mhR,mhL]:
		q.reparent(vm,false)
		q.visible=false
func _belt()->void:
	var m=mg
	if m.rl>0 or m.ammo>=m.cap or m.belts<=0:
		return
	m.rl=2.1 if m.type=="hotchkiss" else 4.6
	m.rl0=m.rl
	g.snd.play("bolt",null,.8,.75)
func _mg_step(dt:float)->void:
	var m=mg
	var hot:bool=m.type=="hotchkiss"
	x=m.x
	z=m.z
	y=lerpf(y,w.h(x,z),minf(1,dt*10))
	if w.h(m.gx,m.gz)<m.y-1.1:
		_leave()
		return
	yaw=m.dir+clampf(Game.ang(yaw-m.dir),-.95,.95)
	pitch=clampf(pitch,-.36,.34)
	m.yaw=yaw
	m.pit=pitch
	ads=lerpf(ads,1.0 if mgaim else 0.0,minf(1,dt*9))
	m.t-=dt
	m.heat=maxf(0,m.heat-dt*(.075 if hot else .05))
	kick=maxf(0,kick-dt*9)
	if m.jam>0:
		m.jam-=dt
		if m.jam<=0:
			g.snd.play("bolt",null,.8)
	if m.rl>0:
		var a:=int(m.rl/.7)
		m.rl-=dt
		if int(m.rl/.7)!=a:
			g.snd.play("bolt" if randf()<.5 else "click",null,.6,.8)
		if m.rl<=0:
			m.rl=0
			m.belts-=1
			m.ammo=m.cap
			g.snd.play("rack",null,.8,.8)
	elif key.get("fire",false) and m.jam<=0 and m.t<=0:
		if m.ammo<=0:
			if m.belts>0:
				_belt()
		else:
			m.t=.128
			if not g.ui.ammo:
				m.ammo-=1
			m.heat+=.0105 if hot else .0052
			kick=1
			g.burst(m,self,yaw+rnd(-.004,.004),pitch+rnd(-.003,.004),.0055+m.heat*.006)
			yaw+=rnd(-.0035,.0035)
			pitch+=rnd(-.0022,.0034)
			shake=maxf(shake,.2)
			if m.heat>1:
				m.jam=3.2 if hot else 2.4
				m.heat=.82
				g.ui.sub("Canna rovente: arma inceppata" if hot else "L’acqua bolle: arma inceppata")
				g.snd.play("click",null,.8)
	if m.heat>.45 and randf()<dt*m.heat*16:
		g.fx.add("smoke",Vector3(m.gx+sin(yaw)*rnd(.2,.7),m.y+.08,m.gz+cos(yaw)*rnd(.2,.7)),Vector3(0,.7,0),.05,.55,1.4,Color(.75,.75,.74),.25)
	g.aim_mg(m)
# --- balistica del giocatore
func _shot()->void:
	if wpn=="knife":
		_slash()
		return
	if W.id=="flame" or carry!=null:
		return
	if rel>0 and W.one>0 and mag>0:
		rel=0
	if cd>0 or rel>0 or thr>0 or stabT>0 or mant>0:
		return
	if mag<=0:
		cd=.35
		g.snd.play("click",null,.7)
		_reload()
		return
	if not g.ui.ammo:
		mag-=1
	cd=maxf(-.03,cd)+W.cd if W.auto else W.cd
	cyc=cd if W.cyc else 0.0
	b1=false
	kick=W.kick
	hotm=minf(1.0,hotm+(.16 if W.auto else .55))
	var e:=eye()+_lean()
	var dir:=(-g.cam.global_basis.z+g.cam.global_basis.y*swy.y-g.cam.global_basis.x*swy.x).normalized()
	var s:=lerpf(W.sp,W.spA,ads)*(1+mv*1.2)*(1-.35*maxf(crouch,prone))
	g.snd.play(Snd.GUN.get(W.mdl,"smle"),null,.95 if W.auto else 1.2)
	var mz:=gun.to_global(Vector3(0,.018,W.mz))
	g.fx.muzzle(mz,dir,.85,true)
	if W.id=="shotgun":
		_pellets(e,dir,s)
	else:
		g.fire(e,(dir+Vector3(rnd(-s,s),rnd(-s,s),rnd(-s,s))).normalized(),self,0,W.get("pw",.7 if W.id=="smg" else 1.0))
	if W.auto:
		g._casing(gun.to_global(Vector3(.03,.05,-.05)),yaw)
	recoil+=Vector2(rnd(-.008,.008)*(.8 if W.auto else 1.0),.024*(.36 if W.auto else W.kick))
	shake=maxf(shake,.12 if W.auto else .20*W.kick)
	supp=minf(1,supp+.02)
func _pellets(o:Vector3,dir:Vector3,spr:float)->void:
	var M:={}
	for i in 9:
		var d:=(dir+Vector3(randf()+randf()-1,randf()+randf()-1,randf()+randf()-1)*spr).normalized()
		var b=g.ray(o,d,62,self)
		if b==null:
			continue
		var p:Vector3=o+d*b.t
		if b.has("fuel"):
			g.blow_tank(b.fuel,self)
			continue
		if b.has("dep"):
			g._hurt_depot(b.dep,.03)
			continue
		if b.has("g"):
			if i%2:
				g.fx.impact(p,w.normal(p.x,p.z),.8)
		if b.has("g"):
			continue
		var k=b.s if b.has("s") else b.r
		var kk=k.b.get_instance_id()
		if not M.has(kk):
			M[kk]=[k,b.has("r"),[]]
		M[kk][2].append([p,b.bone,d,b.t])
	for kk in M:
		var e=M[kk][0]
		var L:Array=M[kk][2]
		var n:=L.size()
		var t:float=L[0][3]
		var p0:Vector3=L[0][0]
		for q in L:
			e.b.wound(g._bone_of(q[1]),q[0],rnd(.05,.09))
			g.fx.blood(q[0],q[2]+Vector3(0,.1,0),1.1 if n>4 else .7)
			g._wall_blood(q[0],q[2])
		g.snd.play("flesh",p0,1,1,8)
		if M[kk][1]:
			g._wake(e)
			e.b.shove(SBody.CHEST,dir*n*2.4)
			var nt:=L.filter(func(q):return q[1]==2).size()
			if nt>0:
				var hc:=g.fer.capo(e.b,p0,dir,3 if nt>3 and t<6 else 1)
				if hc:
					if hc&1<<13: g._helmet_off(e,dir*1.6+Vector3(0,1.6,0))
					e.b.maim(hc)
			if e.agony>0:
				e.agony=.3
			if n>4 and t<4 and randf()<.6:
				var h:=g._limb_mask(1)&~int(e.b.hide)
				for l in SBody.CHILD:
					if h>>l&1 and l!=2 and not g._parent_hidden(h,l):
						g._gib(e.b,l,dir*3)
				e.b.maim(h)
				g.fx.gore(p0,7,4)
				g._chunk(p0,2,dir*3)
			continue
		var v:Vector3=dir*(.25+n*.09)+Vector3(e.dx,0,e.dz)*float(e.sp)*.85
		var head:=L.any(func(q):return q[1]==2)
		var h:=0
		if t<5.5 and n>=5:
			if not head and randf()<.55:
				h|=SBody.GUTS
			if randf()<.4:
				h|=g._limb_mask(1)
			g.fx.gore(p0,12,5)
			g.fx.blood(p0,dir+Vector3(0,.2,0),3)
			g._chunk(p0,4,dir*4)
			g.snd.play("gore",p0,1.1,1,8)
		if head: h|=g.fer.capo(e.b,p0,dir,3 if t<6 and L.filter(func(q):return q[1]==2).size()>3 else 1)
		if e.fl and randf()<.12*n:
			g.blow_tank(e,self)
			continue
		if h or n>=3 or head or randf()<.45:
			g.kill(e,v,0.0 if h or n>5 else (rnd(8,34) if randf()<.5 else 0.0),h,2 if head else 1,dir*n*3.4)
		else:
			e.hp-=20*n
			e.limp=true
			g.knock(e,v*.7+Vector3(0,.15,0),rnd(.9,2.2))
func _flame(dt:float)->void:
	var on:bool=carry==null and gate<=0 and key.get("fire",false) and wpn=="gun" and fuel>0 and thr<=0 and mant<=0 and stabT<=0 and band<=0 and turn<=0
	g.snd.lv("flame",.75 if on else 0.0)
	dryT-=dt
	if not on:
		if key.get("fire",false) and fuel<=0 and wpn=="gun" and dryT<0:
			dryT=3
			g.ui.sub("Serbatoio vuoto")
			g.snd.play("click",null,.6)
	if not on:
		return
	if not g.ui.ammo:
		fuel=maxf(0,fuel-dt)
	var d:=(-g.cam.global_basis.z+g.cam.global_basis.y*.035).normalized()
	g.fire_.jet(gun.to_global(Vector3(0,.0,W.mz)),d,self,dt)
	kick=maxf(kick,.10+randf()*.08)
	shake=maxf(shake,.10)
func hurt(d:float,from:Vector3,ex:=false,rg:=-1,pw:=1.0)->void:
	if not alive or g.over:
		return
	if guarda: _guarda(false)
	if g.ui.god:
		lens=minf(1,lens+.12)
		shake=maxf(shake,.4)
		return
	# la corazza protegge finche' regge
	if seat is Tank and not seat.dead:
		shake=maxf(shake,.5)
		return
	lens=minf(1,lens+.3)
	shake=maxf(shake,.8)
	bleed=minf(1,bleed+d/130)
	hitT=0
	var dr:=Vector2(x-from.x,z-from.z).normalized()
	recoil+=Vector2(dr.dot(Vector2(cos(yaw),-sin(yaw)))*.09,rnd(.02,.07))
	if cls=="fiamme" and not ex and rg in [0,1] and burn<=0 and dr.dot(Vector2(sin(yaw),cos(yaw)))>0 and randf()<.35:
		g.fire_.burst(Vector3(x-sin(yaw)*.4,y+1.2,z-cos(yaw)*.4),null)
		rotta=true
		fuel=0
		g.ui.sub("Il serbatoio ha preso fuoco")
	g.snd.play("flesh",null,.9)
	if d>=300 or rg==2 or burn>0 and rg<0 and hp<=d:
		if rg==2:
			g.snd.play("bone",null,1)
		_die(from,ex)
		return
	if rg<0 and ex:
		rg=[1,1,0,0,2 if d>70 else 1,3,5,7,8,10,11].pick_random()
	if rg==0 or rg==1:
		if randf()<.34 or d<30:
			hp-=rnd(22,38)
			g.ui.sub("Preso di striscio")
		else:
			hp=0
			_down(from,ex,rg,SBody.GUTS if rg==0 and randf()<.45*pw else 0)
			return
	elif rg>2:
		var dm:=pw*rnd(.45,1.45)
		var leg:=rg>=7
		if dm>1.36:
			var h:=0
			for c in SBody.CHILD[rg]:
				h|=1<<c
			hp=0
			_down(from,ex,rg,h)
			return
		if dm>.92:
			g.snd.play("bone",null,1)
			hp-=rnd(24,36)
			if leg:
				leg_=2
				g.ui.sub("Gamba spezzata! Ti reggi a malapena",true)
			else:
				arm_=2
				g.ui.sub("Braccio spezzato! Il fucile non sta fermo",true)
		else:
			hp-=rnd(14,24)
			if leg:
				leg_=maxi(leg_,1)
				g.ui.sub("Colpito alla gamba")
			else:
				arm_=maxi(arm_,1)
				g.ui.sub("Colpito al braccio")
	else:
		hp-=d
	if hp>0:
		g.snd.play("hurt",null,.7)
		return
	_down(from,ex,1,0)
# morte sul colpo
func _die(from:Vector3,ex:bool)->void:
	var h:=0
	if ex and randf()<.65:
		h=g._limb_mask(1+randi()%2)&~(1<<2|1<<13)
	if ex and randf()<.3:
		h|=SBody.GUTS
	_fallen(from,ex,h,0)
	_final("Ucciso")
# il corpo cade: da qui in poi e' un ragdoll come tutti gli altri
func _fallen(from:Vector3,ex:bool,h:int,agony:float)->void:
	if mg!=null:
		_leave()
	if carry!=null: _place(false)
	if seat!=null:
		leave_seat(true)
	prompt=null
	alive=false
	deadT=0
	# la granata gia' innescata cade dov'e' il corpo, non passa al soldato successivo
	if thr>0 and not gone:
		g.toss(self,eye(),Vector3(rnd(-1,1),1,rnd(-1,1)),g.sc.att.nade if presa==null else presa.type,maxf(.3,miccia-.4-cook))
	clean()
	g.snd.play("gore" if ex or h else "gurg",null,.9)
	var d:=Vector3(x-from.x,0,z-from.z).normalized()
	fall=Vector2(d.x,d.z)
	g.snd.lv("flame",0)
	mask=false
	maskW=0
	maskT=0
	g.snd.lv("maskb",0)
	var s:=g._mk(0,x,z,yaw)
	s.y=y
	s.set_meta("pl",true)
	if W.id=="flame" and rotta: s.set_meta("rotto",true)
	s.b.position.y=y
	if W.id!="rifle":
		g._give(s,W.mdl)
	s.b.wound(SBody.CHEST,s.b.bone(SBody.CHEST).origin-d*.1,.2)
	var r=g.kill(s,d*(.4 if not ex else 1.6)+Vector3(vel.x,0,vel.y)*.7+Vector3(0,1.6 if ex else 0.0,0),agony,h,1,d*(12 if not ex else 24))
	if burn>0 and r:
		r.burn=14
		s.b.st.w=.8
		s.b.push()
	body=r
	burn=0
	w.stain(x,z,.9,0,.8)
func _final(how:String,black:=false)->void:
	id.t=g.ui.clock()
	id.how=how
	g.fallen.append(id)
	dy=null
	prompt=null
	alive=false
	deadT=4.35 if black and not g.ui.terza else 0.0
	if body!=null:
		body.erase("pl")
		body.agony=0.0
	g.snd.deaf(.9)
	g.ui.dying()
# --- in fin di vita: a terra, cosciente, con poche cose ancora da decidere
func _down(from:Vector3,ex:bool,rg:int,h:int)->void:
	var c:=nades_
	_fallen(from,ex,h,60)
	if body==null:
		_final("Ucciso")
		return
	nades_=c
	hp=0
	dy={"t":0.0,"rg":rg,"call":-99.0,"end":"","et":0.0,"max":rnd(80,115),"cough":1.5}
	body.pl=true
	body.crawl=null
	body.erase("belly")
	if rg==0:
		body.belly=true
	body.sc=1e9
	body.hm=body.b.helmet!=null and body.b.helmet.visible
	# tappo nel colletto: da qui non si deve vedere dentro la giubba vuota
	var at:=BoneAttachment3D.new()
	at.bone_name="neck"
	body.b.sk.add_child(at)
	var sm:=SphereMesh.new()
	sm.radius=.070
	sm.height=.13
	var mi:=MeshInstance3D.new()
	mi.mesh=sm
	var mt:=StandardMaterial3D.new()
	mt.albedo_color=sleeve*.35
	mt.roughness=1.0
	mi.material_override=mt
	mi.position=Vector3(0,-.045,-.005)
	at.add_child(mi)
	body.plug=mi
	_head(outside())
	pitch=clampf(pitch,-.5,.3)
	g.snd.play("scream",null,.55,rnd(.95,1.05))
	g.ui.sub({0:"Colpito al ventre",1:"Colpito al torace"}.get(rg,"Hai perso un arto"),true)
# dagli occhi del ferito la testa non si deve vedere, da fuori e sul corpo rimasto a terra si'
func _head(on:bool)->void:
	if body==null or not body.has("plug") or not is_instance_valid(body.b): return
	if body.get("hv",null)==on: return
	body.hv=on
	for m in body.b.heads:
		m.visible=on and not bool(body.b.hide>>2&1)
	if body.b.helmet:
		body.b.helmet.visible=on and body.hm
	if is_instance_valid(body.plug): body.plug.visible=not on
func _choice(e:String)->void:
	if dy.end!="" or dy.t<1.0:
		return
	match e:
		"endself":
			dy.end="self"
			dy.et=0.0
			g.snd.play("click",null,.9,.8)
		"nade":
			if nades_>0:
				dy.end="nade"
				dy.et=0.0
				nades_-=1
				g.snd.play("click",null,.9)
				g.ui.sub("Tiri la sicura e la tieni stretta",true)
			else:
				g.ui.sub("Non hai più granate")
		"jump":
			if dy.t-dy.call>3.5:
				dy.call=dy.t
				body.call=g.t
				g.snd.play("hurt",null,.9,rnd(.9,1.0))
				g.ui.sub({"uk":"“Stretcher-bearer!”","fr":"“Brancardier!”"}.get(g.sc.att.kit,"“Sanitäter!”"))
func _dying(dt:float)->void:
	if body==null or not is_instance_valid(body.b):
		_final("Morto per le ferite")
		return
	dy.t+=dt
	gasd=maxf(0,gasd-dt*.12)
	var k:float=clampf(dy.t/dy.max,0,1)
	var c:Vector3=body.b.bone(0).origin
	x=c.x
	z=c.z
	y=w.h(x,z)
	g.snd.deaf(.12+.62*k*k)
	lens=maxf(lens,.25)
	hb-=dt
	if hb<0:
		hb=.72+.9*k*k
		g.snd.play("heart",null,.95-.5*k)
	brt-=dt
	if brt<0:
		brt=rnd(1.6,3.0)
		if dy.rg==1:
			g.snd.play("gurg",null,.5)
			lens=minf(.9,lens+.12)
		else:
			g.snd.play("breath" if randf()<.5 else "pain",null,.5)
	# un nemico l'ha finito
	if body.agony<=0:
		g.snd.play("pis",null,.8)
		_final("Finito a terra",true)
		return
	body.agony=60.0
	if dy.end!="":
		dy.et+=dt
		prompt=null
		if dy.end=="self" and dy.et>1.3:
			g.snd.play(Snd.GUN.get(W.mdl,"smle"),null,.9)
			var hd:Vector3=body.b.bone(SBody.HEAD).origin
			g.fx.blood(hd,Vector3(0,1,0),2)
			_final("Si è tolto la vita, ferito a morte",true)
		elif dy.end=="nade" and dy.et>2.6:
			var r=body
			_final("Morto con la propria granata",true)
			g.fer.dying_blast(r)
		return
	if dy.t>dy.max:
		_final("Morto per le ferite")
		return
	var by=body.get("by")
	var near=""
	if by!=null and by.hp>0:
		near="Un medico sta arrivando, a %d m\n"%roundi(Vector2(by.x-x,by.z-z).length())
	prompt=near+"%s chiama un medico     %s sparati     %s"%[Keys.key("jump"),Keys.key("endself"),"%s fatti saltare in aria"%Keys.key("nade") if nades_>0 else ""]
# il medico arriva in tempo
func saved()->void:
	if dy==null:
		return
	var c:Vector3=body.b.bone(0).origin
	g.rag.erase(body)
	g.spurts=g.spurts.filter(func(q):return not is_same(q.r,body))
	body.b.queue_free()
	body=null
	var torn:bool=dy.rg>2
	dy=null
	g.lost-=1
	x=c.x
	z=c.z
	y=w.h(x,z)
	clean()
	alive=true
	prompt=null
	hp=55
	bleed=0
	arm_=0
	leg_=1 if torn else 0
	fasce=maxi(fasce,1)
	# il medico lo rialza: da sdraiato torna in piedi
	wp=false
	wc=false
	prone=1
	vy=0
	wpn="gun"
	lens=.3
	g.snd.deaf(0)
	g.ui.sub("Il medico ti ha rimesso in piedi",true)
func _lean()->Vector3:
	return Vector3(-cos(yaw),0,sin(yaw))*lean*.42-Vector3(0,absf(lean)*.06,0)
func _mantle()->void:
	if mant>0 or vy!=0:
		return
	# da dentro un ricovero non si esce attraverso il tetto
	if w.cei(x,z,y)<1e8:
		return
	var f:=Vector2(sin(yaw),cos(yaw))
	var d:=.3
	while d<1.7:
		if w.gy(x+f.x*d,z+f.y*d,1e9)-y>.6:
			var D:=d
			while D<2.3 and w.gy(x+f.x*(D+.2),z+f.y*(D+.2),1e9)-w.gy(x+f.x*D,z+f.y*D,1e9)>.1:
				D+=.15
			D+=.3
			var H:=w.gy(x+f.x*D,z+f.y*D,1e9)
			if H-y<2.6:
				mant=.001
				m0=Vector3(x,y,z)
				m1=Vector3(x+f.x*D,H,z+f.y*D)
				wp=false
				wc=false
				g.snd.play("grunt",null,.4)
			return
		d+=.15
	if prone<.3 and stam>.12:
		vy=3.3
		y+=.06
		stam-=.07
		g.snd.play("breath",null,.3,1.5)
func _physics_process(dt:float)->void:
	if g==null or get_tree().paused:
		return
	shake=maxf(0,shake-dt*1.7)
	shock=maxf(0,shock-dt*.17)
	supp=maxf(0,supp-dt*.45)
	dirt=maxf(.05,dirt-dt*.03)
	lens=maxf(0,lens-dt*.05)
	g.snd.deaf(shock if alive else .9)
	if dy!=null:
		_dying(dt)
		return
	if not alive:
		# vista da fuori la scena dura di piu'
		deadT+=dt*(.6 if g.ui.terza else 1.0)
		hb-=dt
		if hb<0 and deadT<4.4:
			hb=.75+deadT*.24
			g.snd.play("heart",null,1.0*(1-deadT/5.2))
		if deadT>3.4 and not dead_shown:
			g.snd.master(.08,.8)
		if deadT>4.4 and not dead_shown:
			dead_shown=true
			g.ui.epitaph(id)
		return
	if gr!=null:
		_struggle(dt)
		return
	if imp!=null:
		_imp_step(dt)
		return
	rm=w.sotto(x,z,y) if w.rfi(x,z)>0 else 0
	_charge_step(dt)
	if use0>0: use0+=dt
	if chk0>0:
		chk0+=dt
		if chk0>=.28 and rel<=0 and mg==null and seat==null:
			if chk<=0: g.snd.play("click",null,.35,.8)
			chk=1.0
	else: chk=0.0
	_cura(dt)
	if guarda:
		# il corpo resta al suo posto, fermo: se viene colpito si torna subito li'
		key={}
		clickq=false
		prompt=null
		vel=Vector2.ZERO
		hitT+=dt
		gate=maxf(0,gate-dt)
		if g.ui.god: hp=100
		_breathe(dt)
		return
	if peri!=null:
		_peri_step(dt)
		return
	if bt!=null:
		bt.step(dt)
		if bt.sit:
			gate=maxf(0,gate-dt)
			_breathe(dt)
			return
	_wire_cut(dt)
	_tend(dt)
	if g.ui.god:
		hp=100
		burn=0
		bleed=0
		gasd=0
		stam=1
		arm_=0
		leg_=0
	_breathe(dt)
	_pickup(dt)
	_surrender(dt)
	g.marks_show(key.get("look",false))
	if not alive:
		return
	if seat!=null:
		_seat_step(dt)
		return
	var f:=Vector2(sin(yaw),cos(yaw))
	var r:=Vector2(-f.y,f.x)
	var mx:=float(key.get("right",false))-float(key.get("left",false))
	var mz:=float(key.get("fwd",false))-float(key.get("back",false))
	if mg!=null or turn>0:
		mx=0
		mz=0
	var l:=maxf(1,sqrt(mx*mx+mz*mz))
	mx/=l
	mz/=l
	if band>0:
		band-=dt
		if band<=0:
			band=0
			hp=minf(100,hp+45)
			arm_=0
			leg_=0
			bleed=0
			if bfree:
				bfree=false
			else:
				fasce-=1
				g.ui.sub("Ferita fasciata. "+["Era l’ultima fascia","Ti resta una fascia","Ti restano due fasce"][clampi(fasce,0,2)])
			g.snd.play("breath",null,.7)
	if burn>0:
		burn-=dt*(1.0 if prone<.6 else (3.2 if vel.length()<.2 else 5.0))
		hp-=dt*13
		lens=maxf(lens,.2)
		var e:=eye()
		if randf()<dt*24:
			g.fx.add("flame",e+Vector3(rnd(-.4,.4),rnd(-.9,-.3),rnd(-.4,.4))+Vector3(f.x,0,f.y)*.45,Vector3(0,1.6,0),.1,.45,.4,Color(1.2,1,.7),.7)
		if randf()<dt*1.2:
			g.snd.play("hurt",null,.8)
		if hp<=0:
			hurt(1,Vector3(x,y,z+1))
			return
	if not key.get("run",false):
		stay=false
	if not wc and not wp:
		stay=false
	var run:bool=key.get("run",false) and not (stay and slide<=0) and mz>.3 and stam>.05 and not key.get("aim",false) and mg==null and band<=0 and burn<=0 and leg_<2 or burn>0 and mz>.3
	if run and (wc or wp) and slide<=0 and not stay:
		wc=false
		wp=false
	if turn>0:
		turn-=dt
		if turn<=0:
			turn=0
			if turnc!=null:
				turnc.team=0
				g.gn._turn(turnc,PI if turnc.k<0 and g.atk==0 else turnc.dir+PI)
				_sit(turnc)
				turnc=null
			else:
				_solleva(tm)
	if chg<=0: stam=clampf(stam+(-dt/(6.5 if mask else 11.0) if run and mv>.3 else dt/(13.0 if mask else 9.0)),0,1)
	crouch=lerpf(crouch,1.0 if wc else 0.0,minf(1,dt*8))
	prone=lerpf(prone,1.0 if wp else 0.0,minf(1,dt*5.5))
	slide=maxf(0,slide-dt*1.35)
	lean=lerpf(lean,(float(key.get("leanr",false))-float(key.get("leanl",false))) if not run and prone<.5 else 0.0,minf(1,dt*8))
	ads=lerpf(ads,1.0 if key.get("aim",false) and wpn=="gun" and carry==null and W.id!="flame" and rel<=0 and thr<=0 and stabT<=0 and mant<=0 and band<=0 and not run else 0.0,minf(1,dt*10))
	var wet:float=g.sc.ground.wet
	var up:=clampf((w.h(x+vel.x*.12,z+vel.y*.12)-w.h(x-vel.x*.12,z-vel.y*.12))/maxf(.24*vel.length(),.05),-.6,.8)
	if chg>0:
		run=true
		mx=0.0
		mz=1.0
	var v:float=(6.7 if chg>0 else (5.0 if run else 2.6))*(.72 if chcd>4.2 and chg<=0 else 1.0)*(1.1 if wpn=="knife" else 1.0)*Cls.C[cls].v*(1-.45*crouch)*(1-.8*prone)*(1-.45*ads)*(.72 if hp<45 else 1.0)*[1.0,.78,.60][leg_]*(.4 if band>0 else 1.0)*(.74 if carry!=null else 1.0)*(1-.13*wet)*(1-.45*maxf(0,up)-.12*minf(0,up))
	if mz<0:
		v*=.75
	if w.wire_at(x,z)!=null and (mx!=0 or mz!=0):
		v*=.34
		wt-=dt
		if wt<0:
			wt=1.8
			hp-=3
			lens=minf(1,lens+.05)
			g.snd.play("grunt",null,.4)
			g.ui.sub("Il filo spinato ti trattiene. Tieni premuto %s per tagliarlo"%Keys.key("use"))
			if hp<=0:
				hurt(1,Vector3(x,y,z+1))
				return
	# accelerazione e attrito diversi: si parte pesanti, nel fango si frena piano
	var tv:=(f*mz+r*mx)*v
	var ac:=(7.0 if tv.length()>.1 else 9.0-3.5*wet)*(.25 if vy!=0 else 1.0)
	if slide>0:
		tv=f*(2.0+5.2*slide)
		ac=9
	vel=vel.lerp(tv,minf(1,dt*ac))
	var s0:=vel.length()
	mv=clampf(s0/4.6,0,1)
	if mant>0:
		mant+=dt/(1.05 if m1.y-m0.y>1.2 else .7)
		var q:=minf(1,mant)
		y=lerpf(m0.y,m1.y,smoothstep(0,.72,q))
		x=lerpf(m0.x,m1.x,smoothstep(.38,1,q))
		z=lerpf(m0.z,m1.z,smoothstep(.38,1,q))
		if q>=1:
			mant=0
			land=.35
	else:
		_axis(0,vel.x*dt)
		_axis(1,vel.y*dt)
		var pb:=g.body_push(x,z,y,.30)
		if pb!=Vector2.ZERO:
			var kk:float=minf(pb.length(),dt*3.0)
			var u:=pb.normalized()
			x+=u.x*kk
			z+=u.y*kk
			vel=vel.slide(u)
		for k in g.tanks:
			var q:=k.push(x,z,.30)
			if q!=Vector2.ZERO:
				x+=q.x
				z+=q.y
				if absf(k.v)>.35 and q.length()>.34 and not k.dead and k.team==1 and randf()<dt*3:
					hurt(400,Vector3(k.x,k.y,k.z),true)
					return
		if bt!=null: bt.walk(dt)
		else:
			x=clampf(x,-94,94)
			# il rifugio del comandante puo' stare oltre il limite di prima
			z=clampf(z,g.zmin(x),maxf(minf(194,w.line(x,1)+50),minf(196,w.line(x,3 if w.ln.has(3) else 2)+16)))
		if push!=Vector3.ZERO:
			vel+=Vector2(push.x,push.z)
			vy=maxf(vy,push.y)
			y+=.2
			push=Vector3.ZERO
		var gy:=w.gy(x,z,y+.25)
		low=w.cei(x,z,y)
		if y>gy+.3 or vy!=0:
			vy-=9.8*dt
			y+=vy*dt
			if low<1e8 and y>low-1.22 and vy>0:
				y=maxf(gy,low-1.22)
				vy=0.0
			if y<=gy:
				land=clampf(-vy*.12,0,1)
				if vy<-2.2:
					g.snd.play("land",null,clampf(-vy*.14,.2,.9))
					shake=maxf(shake,clampf(-vy*.09,0,.7))
			if y<=gy:
				if vy<-7.5:
					hurt((-vy-7)*9,Vector3(x,y,z+1))
			if y<=gy:
				y=gy
				vy=0
		else:
			y=lerpf(y,gy,minf(1,dt*14))
	if not alive:
		return
	bob+=s0*dt*(1.72 if run else 2.1)
	if s0>.5 and vy==0 and slide<=0:
		stepd+=s0*dt
	if stepd>(1.25 if run else .85):
		stepd=0
		var tr:=w.in_trench(x,z)
		var sf:=ground()
		g.snd.play("wood" if tr>0 and tr!=6 and randf()<.55 else sf,null,(.42 if run else .28)*(1-.5*crouch)*(1.0 if sf=="step" else .85),(1-.15*wet) if sf=="step" else rnd(.94,1.06))
	kick=maxf(0,kick-dt*4.5)
	if cd>0:
		cd-=dt
	cyc=maxf(0,cyc-dt)
	var cy:float=1-cyc/W.cd if cyc>0 else 0.0
	if cy>.3 and not b1:
		b1=true
		g.snd.play("rack" if W.id=="shotgun" else "bolt",null,.5)
		g._casing(gun.to_global(Vector3(.03,.05,-.04)),yaw)
	if rel>0:
		var b:=int(rel/.6)
		rel-=dt
		if int(rel/.6)!=b:
			g.snd.play("bolt" if randf()<.5 else "click",null,.6)
		if rel<=0:
			rel=0
			var n:=mini(1 if W.one>0 else W.mag-mag,pool)
			if W.one>0 and mag+n<W.mag and pool-n>0:
				rel=W.one
				relT=rel
			mag+=n
			pool-=n
			g.snd.play("bolt",null,.6)
	if stabT>0:
		stabT=maxf(0,stabT-dt)
		if stabT<.42 and not sd:
			sd=true
			_thrust()
	if thr>0:
		thr=minf(1,thr+dt*(0.0 if held and thr>.45 else 2.2))
		cook+=dt
		if cook>miccia-.4 and not gone:
			if presa!=null and presa.dif in ["cieca","debole","lunga"]: g.toss(self,eye()-Vector3(0,.4,0),Vector3.ZERO,presa.type,.01,presa.dif)
			else: g.toss(self,eye(),Vector3.ZERO,g.sc.att.nade if presa==null else presa.type,0,"")
			if presa==null: nades_-=1
			thr=0
			_presa(null)
		elif not held and thr>=.75 and not gone:
			gone=true
			if not g.ui.ammo and presa==null:
				nades_-=1
			var d:=-g.cam.global_basis.z
			g.toss(self,eye()+Vector3(d.x*.4,.15,d.z*.4),d*15+Vector3(0,4.2,0)+Vector3(vel.x,0,vel.y)*.5,g.sc.att.nade if presa==null else presa.type,maxf(.2,miccia-cook-(0.0 if presa==null else .4)),"?" if presa==null else presa.dif)
			g.snd.play("breath",null,.4,1.6)
		if thr>=1:
			thr=0
			gone=false
			_presa(null)
	if sl>0:
		sl=maxf(0,sl-dt)
		if sl<.27 and not sd:
			sd=true
			_cut()
	gate=maxf(0,gate-dt)
	if gate>0:
		clickq=false
	if sheet!=null:
		clickq=false
	if clickq:
		clickq=false
		if mg==null and turn<=0:
			_shot()
	elif gate<=0 and W.auto and key.get("fire",false) and wpn=="gun" and mg==null and turn<=0 and cd<=0 and mag>0:
		_shot()
	if W.id=="flame" and mg==null:
		_flame(dt)
	hitT+=dt
	if bleed>0 and hp<60:
		hp-=dt*bleed*1.1
		if hp<=0:
			hurt(1,Vector3(x,y,z+1))
			return
	elif hitT>7:
		hp=minf(maxf(hp,70),hp+dt*2.2)
	brt-=dt
	if brt<0:
		brt=1.9 if stam<.5 else (2.4 if supp>.3 else 5.0)
		g.snd.play("breath",null,.7 if stam<.5 else .12+supp*.4,1.2 if stam<.5 else 1.0)
	hb-=dt
	if hp<45 and hb<0:
		hb=.75
		g.snd.play("heart",null,.8)
	var m=null if mg!=null or carry!=null else _near_mg()
	if bt==null: prompt=null
	if m!=null and turn<=0:
		prompt={"no":null,"prendi":"% per caricare in spalla la mitragliatrice","ok":"% per dare il cambio al mitragliere" if m.gun!=null else "% per usare la mitragliatrice"}[_mgst(m)]
	if m==null and prompt==null:
		prompt=_around()
	if mg!=null:
		_mg_step(dt)
	if carry!=null: _porta(dt)
	var nv=_granata_vicina() if thr<=0 and mg==null and carry==null and seat==null and turn<=0 else null
	if nv!=null: prompt="%s per ributtarla indietro!"%Keys.key("nade")
# fango solo dove c'e' davvero: terreno bagnato, fondo delle buche, sponde delle pozze, pioggia
func ground()->String:
	for q in w.pools: if Vector2(q[0]-x,q[1]-z).length()<q[2]+.8 and y<q[3]+.35: return "step"
	var gr2:Dictionary=g.sc.ground
	var pio:float=g.oz.piova if g.oz!=null else 0.0
	var wt2:float=float(gr2.wet)+pio*.45
	if gr2.snow>.3: return "neve" if w.in_trench(x,z)==0 and y>w.H0[clampi(roundi((z+200)*4),0,World.GZ-1)*World.GX+clampi(roundi((x+100)*4),0,World.GX-1)]-.25 else "terra"
	if wt2>.62: return "step"
	if wt2>.30 and (w.in_trench(x,z)>0 or Game.Umano._conca(w,x,z)>.28): return "step"
	return "terra"
func _axis(a:int,d:float)->void:
	if absf(d)<1e-5:
		return
	var nx:=x+(d if a==0 else 0.0)
	var nz:=z+(d if a==1 else 0.0)
	var s:=signf(d)*.26
	if w.solid(nx,nz,y,1.72-.6*crouch-1.2*prone) and not w.solid(x,z,y,1.72-.6*crouch-1.2*prone):
		return
	var h:=maxf(w.gy(nx+(s if a==0 else 0.0),nz+(s if a==1 else 0.0),y+.25),w.gy(nx,nz,y+.25))-y
	# il bordo di un tetto si supera solo se ci si sta sopra o se sotto c'e' posto per passare accucciati
	var ce:=w.cei(nx,nz,y)
	if ce<1e8 and ce-y<1.05 and ce<low: return
	if h>.74:
		return
	if vy==0 and h<-.9 and w.wire_at(nx,nz)==null:
		pass
	x=nx
	z=nz
# --- visuale: ogni fotogramma
func _process(dt:float)->void:
	if g==null or get_tree().paused:
		return
	var cam:=g.cam
	var t:=g.t
	recoil=recoil.lerp(Vector2.ZERO,minf(1,dt*7))
	_head(outside())
	if outside():
		_out_cam(dt)
		return
	outT=0
	if dy!=null and body!=null and is_instance_valid(body.b):
		vm.visible=false
		var hb2:Transform3D=body.b.bone(SBody.HEAD)
		var hp3:=hb2*Vector3(0,.15,.13)
		hp3.y=maxf(hp3.y,w.h(hp3.x,hp3.z)+.13)
		cam.position=cam.position.lerp(hp3,minf(1,dt*9))
		pitch=clampf(pitch,-1.0,.9)
		var kk:float=clampf(dy.t/dy.max,0,1)
		cam.rotation=Vector3(pitch+.06*sin(t*.8)+.02*sin(t*2.1),yaw+PI+.05*sin(t*.55),.42+.08*sin(t*.4)+.2*kk)
		cam.fov=lerpf(cam.fov,66,minf(1,dt*3))
		return
	if not alive:
		vm.visible=false
		var q:=minf(1,deadT*1.5)
		var p:=Vector3(x,lerpf(y+1.5,w.h(x,z)+.17,1-(1-q)*(1-q)),z)
		if body!=null and is_instance_valid(body.b):
			var h:Vector3=body.b.bone(SBody.HEAD).origin
			p=p.lerp(h+Vector3(0,.12,0),q)
			p.y=maxf(w.h(p.x,p.z)+.15,p.y)
		cam.position=p
		cam.rotation=Vector3(pitch*(1-q)+q*.12,yaw+PI,q*1.25*(1.0 if fall.x>0 else -1.0))
		return
	var sk:=shake*shake
	if guarda:
		oss.cam(dt,t,sk)
		return
	if peri!=null:
		_peri_cam(dt,t,sk)
		return
	if bt!=null and bt.sit:
		bt.cam(dt,t,sk)
		return
	if seat!=null:
		_seat_cam(dt,t,sk)
		return
	if mg!=null:
		var m=mg
		vm.visible=false
		var a:=ads
		var sy:float={"mg08":.135,"vickers":.13,"hotchkiss":.079}[m.type]
		var back:=lerpf(.80,.70,a)
		var up:=lerpf(sy+.09,sy+.004,a)
		var k:=kick*.012
		cam.position=Vector3(m.gx-sin(yaw)*cos(pitch)*back-sin(yaw)*sin(pitch)*up,m.y-sin(pitch)*back+cos(pitch)*up+k*.25,m.gz-cos(yaw)*cos(pitch)*back-cos(yaw)*sin(pitch)*up)
		cam.rotation=Vector3(pitch+sin(t*47)*.02*sk+k*.18,yaw+PI+sin(t*39)*.018*sk,sin(t*31)*.02*sk)
		cam.fov=lerpf(cam.fov,lerpf(68,44,a),minf(1,dt*10))
		return
	vm.visible=true
	var run:bool=key.get("run",false) and mv>.6 and not key.get("aim",false)
	var B:=1.0 if mv>.06 and vy==0 and slide<=0 else 0.0
	var a2:=1-ads*.75
	var bx:=sin(bob)*.032*B*a2*(1.5 if run else 1.0)
	var by:=-absf(cos(bob))*.050*B*a2*(1.35 if run else 1.0)
	land=maxf(0,land-dt*3.2)
	var ld:=sin(land*PI)*.11
	var r:=Vector3(-cos(yaw),0,sin(yaw))
	cam.position=eye()+_lean()+r*bx+Vector3(0,by-ld,0)
	var sw:=(1.2-stam)*.0036+supp*.004+.0010+aw*.0035
	# gamba ferita: a ogni secondo passo il corpo cede e si sbanda; da fermi si oscilla
	lw=lerpf(lw,[0.0,.6,1.0][leg_]*(1.0-.9*prone),minf(1,dt*4))
	aw=lerpf(aw,[0.0,.6,1.0][arm_]*(1.0-.45*prone-.15*crouch),minf(1,dt*4))
	var lim:=pow(maxf(0,sin(bob*.5)),2)*B
	var stag:=lw*(sin(bob*.5+.6)*.055*B+sin(t*1.15)*.016+sin(t*2.7)*.006)
	cam.position+=Vector3(0,-lim*.085*lw,0)+r*(sin(bob*.5)*.055*B+sin(t*1.15)*.022)*lw
	# braccio ferito: il fucile trema e scivola via, e il colpo va dove punta la canna
	swy=Vector2(sin(t*1.9)*.55+sin(t*3.7+1.3)*.35+sin(t*11.3)*.16,sin(t*1.4+.7)*.6+sin(t*4.3)*.30+sin(t*13.1)*.16)*aw*lerpf(.030,.020,ads)
	var lat:=Vector2(vel.x*r.x+vel.y*r.z,0).x
	cam.rotation=Vector3(clampf(pitch+recoil.y,-1.5,1.5)+sin(t*1.3)*sw+sin(t*47)*.028*sk+(sin(mant*3.1)*-.24 if mant>0 else 0.0)-ld*.35,yaw+PI-recoil.x+cos(t*.9)*sw+sin(t*39)*.022*sk,-lat*.0075+sin(bob)*.007*B+stag-lean*.16+slide*.05+sin(t*31)*.03*sk+sin(t*1.1)*shock*.07)
	_dof()
	cam.fov=lerpf(cam.fov,lerpf(86.0 if chg>0 else (78.0 if run or slide>.2 else 72.0),44.0 if W.id=="rifle" else 52.0,ads),minf(1,dt*11))
	# la canna fuma dopo i colpi
	hotm=maxf(0,hotm-dt*.45)
	if hotm>.12 and gun.visible and randf()<dt*34*hotm and W.id!="flame":
		g.fx.add("smoke",gun.to_global(Vector3(0,.022,W.mz)),Vector3(rnd(-.05,.12),rnd(.18,.42),rnd(-.06,.06)),.008,rnd(.05,.12),rnd(.5,1.1),Color(.60,.59,.57),.16*hotm)
	# arma
	chv2=move_toward(chv2,1.0 if chk>0 else 0.0,dt*5.0)
	var rl:=minf(1,minf((relT-rel)*4,rel*4)) if rel>0 else smoothstep(0.0,1.0,chv2)*.8
	var hide:=1.0 if carry!=null or thr>0 or band>0 or turn>0 or maskW>0 else (.8 if mant>0 else 0.0)
	hid=lerpf(hid,hide,minf(1,dt*11))
	rn=lerpf(rn,1.0 if run else 0.0,minf(1,dt*7))
	var st:=0.0
	if stabT>0:
		var q:=1-stabT/.62
		st=-q/.28*.35 if q<.28 else (lerpf(-.35,1,(q-.28)/.17) if q<.45 else 1-(q-.45)/.55)
	var cy:float=1-cyc/W.cd if cyc>0 else 0.0
	var cc:=smoothstep(.18,.3,cy)*(1-smoothstep(.78,.95,cy)) if cyc>0 else 0.0
	var bk:=smoothstep(.22,.4,cy)*(1-smoothstep(.6,.75,cy)) if cyc>0 else 0.0
	lag=lag.lerp(Vector2(clampf(dyaw*3.2,-.06,.06),clampf(dpit*3.2,-.06,.06)),minf(1,dt*8))
	dyaw=0
	dpit=0
	draw=maxf(0,draw-dt*3.4)
	var idle:=sin(t*1.7)*.0022*a2
	var tl:=atan((W.sy-W.fy)/.62)
	gun.position=Vector3(lerpf(.125,0,ads)+bx*.45+lag.x*.4-cc*.02-st*.10,lerpf(-.165,-(W.sy+float(W.get("rz",.25))*tl),ads)+by*.32-lag.y*.3-hid*.5-rl*.05+st*.03-rn*.05-draw*.35+idle+ld*.3,lerpf(-.30,-.235,ads)-(.17 if W.id=="pistol" else 0.0)+kick*.055*(1+ads*.3)-st*.42+hid*.1)
	gun.rotation=Vector3(lerpf(.02,tl,ads)+kick*.055*(1-ads*.65)+rl*.32+cc*.07+rn*.22-hid*.5+lag.y*.6-draw*.4,lerpf(.05,0,ads)+lag.x*.9+rn*.62,rl*.38-cc*.13-rn*.15-lag.x*1.2+lean*.05*(1-ads))
	gun.rotation+=Vector3(swy.y,swy.x,swy.x*1.5)
	if chv>.01 and wpn=="gun":
		# fucile spianato all'altezza del fianco, la punta avanti a tutto
		var cq:=smoothstep(0.0,1.0,chv)
		var th2:float=minf(1,imp.t/.10) if imp!=null else 0.0
		var j3:=sin(bob)*.022*(1.0 if imp==null else .2)
		gun.position=gun.position.lerp(Vector3(.10+j3,-.235+absf(cos(bob))*.020,-.40-.16*th2+(.05*sin(t*23)*.12 if imp!=null else 0.0)),cq)
		gun.rotation=gun.rotation.lerp(Vector3(.075-.05*th2,.075,.20),cq)
	gun.position+=Vector3(-swy.x*.10,swy.y*.10-aw*.012*(1-ads),0)
	# fucili incrociati durante la lotta
	if gr!=null and wpn!="knife":
		var j2:=sin(t*8.0)*.02
		gun.position=Vector3(.16+j2,-.27+j2*.6,-.34)
		gun.rotation=Vector3(.30+j2,1.02,.18+j2*2)
	var kf:=wpn=="knife"
	gun.visible=not kf and hid<.95
	if pump:
		pump.position.z=bk*.10
	hl.position.z=W.lh+(bk*.10 if W.id=="shotgun" else 0.0)
	hr.visible=not kf and hid<.5 or thr>0
	hr.position=gun.position
	hr.rotation=gun.rotation+Vector3(maxf(0,.098-W.sy)*7.5*ads if W.id!="pistol" else 0.0,0,0)
	var hu:=maxf(cc if W.id!="shotgun" else 0.0,rl)
	if hu>0:
		hr.position+=Vector3(.03,.055+(sin(t*9)*.02 if rel>0 else 0.0),.0)*hu+Vector3(0,0,bk*.07)
	if thr>0 and hid>.3:
		var aa:=thr*2 if thr<.5 else 1-(thr-.5)*2.6
		hr.position=Vector3(.10+.13*mfa,-.12+aa*.17-.10*mfa,-.38+aa*.20-(.2 if thr>.7 else 0.0)-.16*mfa)
		hr.rotation=Vector3(.9+aa*.5,0,.2)
		gn.visible=not gone
		gn.transform=Transform3D((hr.basis*Basis(Vector3.RIGHT,-PI/2)).scaled(Vector3.ONE*.85),hr.position+hr.basis*Vector3(-.012,-.012,0))
	else:
		gn.visible=false
	mfa=move_toward(mfa,1.0 if thr>0 and held and not gone else 0.0,dt*6.0)
	mhF.visible=mfa>.02
	if mhF.visible:
		var u2:=smoothstep(0.0,1.0,mfa)
		mhF.position=Vector3(-.038-(1-u2)*.12+sin(t*1.3)*.0012,.004-(1-u2)*.30+sin(t*1.7)*.0016,-.40)
		mhF.rotation=Vector3(0,0,(1-u2)*.5)
	kn.visible=kf and thr<=0 and band<=0 and carry==null
	if kf:
		var S2:=0.0
		if sl>0:
			var q:=1-sl/.44
			S2=-q/.25*.4 if q<.25 else (lerpf(-.4,1,(q-.25)/.25) if q<.5 else 1-(q-.5)/.5)
		var u:=1.0 if alt else 0.0
		kn.position=Vector3(.17+bx*.6+lag.x*.5-(S2*.24 if alt else S2*.12),-.185+by*.4-lag.y*.3-draw*.35+(S2*.05 if alt else 0.0)-rn*.03,-.40-(S2*.16 if alt else S2*.34)+rn*.05)
		kn.rotation=Vector3(.22+(0.0 if alt else -S2*.18)+rn*.3+lag.y*.5,.22+(S2*.95 if alt else S2*.10)+lag.x,.10+(S2*.55 if alt else -S2*.12)-rn*.2)
# --- osservatorio: l'occhio sale sopra il parapetto, il telefono e' a portata di mano
func _near_peri():
	for q in w.hq:
		if q.tm==0 or g.stage=="att" and q.k==g.tgt and g.breach:
			if Vector2(q.peri.x-x,q.peri.z-z).length()<1.35 and absf(y-w.h(q.peri.x,q.peri.z))<1.3: return q
	return null
func _peri_on(q:Dictionary)->void:
	peri=q
	w.lente(7.0)
	vel=Vector2.ZERO
	yaw=PI if q.s>0 else 0.0
	pitch=0.0
	ads=0
	szoom=false
	rel=0
	g.snd.play("slide",null,.35,1.2)
	g.ui.hint("%s chiede il tiro sul punto al centro, %s tipo di tiro, %s ingrandisce, %s lascia."%[Keys.key("fire"),Keys.key("knife"),Keys.key("aim"),Keys.key("use")],9)
func _peri_off()->void:
	if peri!=null and is_instance_valid(peri.get("node")): peri.node.visible=true
	peri=null
	w.lente(0)
	w.foco=null
	szoom=false
	clickq=false
	g.ui.optic(null)
func _peri_in(e:String)->void:
	match e:
		"use","jump","map":
			_peri_off()
		"aim": szoom=not szoom
		"knife","reload","melee":
			g.cm.sel=(g.cm.sel+1)%3
			g.snd.play("click",null,.4,1.2)
		"fire","spot":
			var o:=g.cam.global_position
			var d:=-g.cam.global_basis.z
			var q:=w.ground_ray(o,d,420)
			if q<0: g.ui.sub("Sopra l’orizzonte: abbassa il periscopio")
			else: g.cm.ask(o.x+d.x*q,o.z+d.z*q)
var foT:=0.0
func _peri_step(dt:float)->void:
	# erba, zolle e suolo fine si spostano dove guarda l'oculare; chi e' appena arrivato si vede anche da lontano
	foT-=dt
	if foT<0:
		foT=.2
		var o:=g.cam.global_position
		var d:=-g.cam.global_basis.z
		var q:=w.ground_ray(o,d,420)
		w.foco=o+d*(q if q>0 else 160.0)
		for s in g.sol: if is_instance_valid(s.b): w.lente_su(s.b)
	prompt=null
	clickq=false
	vel=Vector2.ZERO
	hitT+=dt
	if hitT>7: hp=minf(maxf(hp,70),hp+dt*2.2)
	var c:float=PI if peri.s>0 else 0.0
	yaw=c+clampf(Game.ang(yaw-c),-1.25,1.25)
	pitch=clampf(pitch,-.45,.22)
	x=lerpf(x,peri.peri.x-.30*peri.s,minf(1,dt*4))
	z=lerpf(z,peri.peri.z+.34*peri.s,minf(1,dt*4))
	y=w.gy(x,z,y+.25)
	# da dentro non si vede il proprio tubo
	if is_instance_valid(peri.get("node")): peri.node.visible=false
func _peri_cam(dt:float,t:float,sk:float)->void:
	vm.visible=false
	var c:=g.cam
	c.position=peri.eye+Vector3(0,.02,0)
	c.rotation=Vector3(pitch+sin(t*47)*.012*sk+sin(t*1.1)*.0007,yaw+PI+sin(t*39)*.010*sk+cos(t*.8)*.0007,0)
	c.fov=6.2 if szoom else 13.0
	g.ui.optic(self)
# --- comandante
func _map(on:bool)->void:
	if on and sheet==null and mg==null and seat==null:
		sheet=Cmd.Sheet.new()
		g.ui.hud.add_child(sheet)
		g.ui.hud.move_child(sheet,0)
		sheet.open(g)
		wc=w.in_trench(x,z)>0
		g.snd.play("slide",null,.35,1.5)
	elif not on and sheet!=null:
		sheet.queue_free()
		sheet=null
		clickq=false
func _spot()->void:
	var o:=eye()
	var d:=-g.cam.global_basis.z
	var t:=w.ground_ray(o,d,420)
	if t<0:
		g.ui.sub("Troppo lontano, o sopra l’orizzonte")
		return
	g.cm.ask(o.x+d.x*t,o.z+d.z*t)
# --- cannoni e carri
func _near_can():
	for c in g.gn.cans:
		if c.hp>0 and Vector2(c.px-x,c.z-z).length()<1.7 and absf(y-w.h(c.px,c.z))<1.2:
			return c
	return null
func _near_tank():
	for k in g.tanks:
		if k.team==0 and not k.dead and k.drv==null and k.dist(Vector3(x,y+1,z))<1.5:
			return k
	return null
func _sit(q)->void:
	seat=q
	szoom=false
	wc=false
	wp=false
	rel=0
	sl=0
	stabT=0
	vel=Vector2.ZERO
	pitch=0
	if q is Tank:
		q.drv=self
		q.sel=0
		yaw=q.yaw
		g.snd.play("metal",null,.6,.7)
		g.ui.hint("%s %s %s %s guida, %s spara, %s arma, %s mira, %s scendi"%[Keys.key("fwd"),Keys.key("left"),Keys.key("back"),Keys.key("right"),Keys.key("fire"),Keys.key("knife"),Keys.key("aim"),Keys.key("use")],12)
	else:
		g.gn.lost(q)
		yaw=q.dir+clampf(Game.ang(yaw-q.dir),-.5,.5)
		g.snd.play("bolt",null,.7,.7)
		g.ui.hint(("%s spara, %s mira"%[Keys.key("fire"),Keys.key("aim")])+("" if q.small else ", %s granata o mitraglia"%Keys.key("knife"))+", %s per lasciare il pezzo."%Keys.key("use"),10)
func leave_seat(force:=false)->void:
	var q=seat
	seat=null
	szoom=false
	if q is Tank:
		q.drv=null
		var e:Vector3=q.global_transform*q.D.door
		x=e.x
		z=e.z
		for k in 6:
			var p:Vector2=q.push(x,z,.35)
			x+=p.x
			z+=p.y
		y=w.h(x,z)
		if not force:
			g.snd.play("metal",null,.6,.8)
	elif q!=null:
		x=q.px
		z=q.z
		y=w.h(x,z)
	vy=0
	vel=Vector2.ZERO
func _seat_in(e:String)->void:
	match e:
		"use","jump":
			leave_seat()
		"aim":
			szoom=not szoom
		"knife","melee":
			if seat is Tank:
				seat.sel=(seat.sel+1)%seat.D.guns.size()
				g.ui.sub(String(seat.D.guns[seat.sel].name).capitalize())
				g.snd.play("click",null,.6,.8)
			elif not seat.small:
				seat.mode="he" if seat.mode=="case" else "case"
				seat.rlt=maxf(seat.rlt,1.6)
				g.ui.sub("Granata esplosiva: contro carri e ripari" if seat.mode=="he" else "Scatola di mitraglia: contro i fanti entro cento metri")
				g.snd.play("bolt",null,.6,.7)
func _seat_step(dt:float)->void:
	# i serventi si scansano: nessuno resta fra l'occhio e il mirino
	if not seat is Tank:
		for s in g.sol:
			if s.team==0 and s.st!="climb" and absf(s.x-x)<1.15 and absf(s.z-z)<1.3:
				s.x+=(1.0 if s.x>=x else -1.0)*dt*2.6
				s.tsp=0
	prompt=null
	hitT+=dt
	if hitT>7:
		hp=minf(maxf(hp,70),hp+dt*2.2)
	clickq=false
	var on:bool=key.get("fire",false) and gate<=0
	gate=maxf(0,gate-dt)
	if seat is Tank:
		var k:Tank=seat
		if hp<=0 or k.dead:
			leave_seat(true)
			hurt(300,k.position,true)
			return
		x=k.x
		z=k.z
		y=k.y+1.0
		var G:Dictionary=k.D.guns[k.sel]
		var ry:float=Game.ang(yaw-k.yaw)
		var ly:float=G.c+clampf(Game.ang(ry-G.c),-G.a,G.a)
		G.yaw+=clampf(Game.ang(ly-G.yaw),-dt*1.5,dt*1.5)
		# si tiene conto dell'assetto del carro
		var dir:Vector3=k.inv.basis*Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
		G.pit=clampf(atan2(dir.y,Vector2(dir.x,dir.z).length()),-.30,.32)
		sfire-=dt
		if on:
			if G.k=="can":
				if G.cd<=0:
					G.cd=G.rl*.75
					k.shoot(G,.0025)
					shake=maxf(shake,1.0)
			elif sfire<=0:
				sfire=.13
				k.shoot(G,.008)
				shake=maxf(shake,.16)
		shake=maxf(shake,.05+.10*absf(k.v))
		if k.stuck>0:
			prompt=null
	else:
		var c:Dictionary=seat
		if c.hp<=0:
			leave_seat()
			return
		x=c.px
		z=c.z
		y=lerpf(y,w.h(x,z),minf(1,dt*10))
		yaw=c.dir+clampf(Game.ang(yaw-c.dir),-.55,.55)
		pitch=clampf(pitch,-.24,.30)
		c.yaw+=clampf(Game.ang(yaw-c.yaw),-dt*.9,dt*.9)
		# si mira da sopra lo scudo: la canna alza un poco perche' le due linee si incontrino a ottanta metri
		c.pit+=clampf(pitch+(0.0 if c.small else .0075)-c.pit,-dt*.7,dt*.7)
		g.gn._point(c)
		if on and c.rlt<=0:
			if c.ammo<=0:
				g.ui.sub("Munizioni finite")
			else:
				g.gn.fire(c,self,.0015)
func _seat_cam(dt:float,t:float,sk:float)->void:
	var cam:=g.cam
	vm.visible=false
	if seat is Tank:
		var k:Tank=seat
		var e:Vector3=k.global_transform*k.D.eye
		cam.position=cam.position.lerp(e,minf(1,dt*22)) if cam.position.distance_to(e)<3 else e
		cam.rotation=Vector3(clampf(pitch,-.9,.7)+sin(t*47)*.02*sk+sin(t*31)*.0016*absf(k.v),yaw+PI+sin(t*39)*.018*sk,-k.rol*.5*cos(yaw-k.yaw)+sin(t*29)*.02*sk)
		cam.fov=lerpf(cam.fov,26.0 if szoom else 72.0,minf(1,dt*9))
	else:
		var c:Dictionary=seat
		var b:Basis=c.arm.global_basis.orthonormalized()
		var o:Vector3=c.n.global_transform*Vector3(0,c.H,0)
		var up:=lerpf(.42 if c.small else .82,c.sy,1.0 if szoom else 0.0)
		var e:Vector3=o-b.z*(c.back)+b.y*up
		cam.position=cam.position.lerp(e,minf(1,dt*18)) if cam.position.distance_to(e)<3 else e
		cam.rotation=Vector3(pitch+sin(t*47)*.02*sk,yaw+PI+sin(t*39)*.018*sk,sin(t*31)*.02*sk)
		cam.fov=lerpf(cam.fov,22.0 if szoom else 66.0,minf(1,dt*9))
# --- morte vista da fuori: la camera arretra dal viso, gira piano attorno al corpo e segue il mouse
var outT:=0.0
var outP:=Vector3.ZERO
var outC:=Vector3.ZERO
var outA:=0.0
func _dof()->void:
	var at:=g.cam.attributes as CameraAttributesPractical
	if at==null: return
	var on:=ads>.3 and wpn=="gun" and alive and not outside()
	if at.dof_blur_near_enabled!=on: at.dof_blur_near_enabled=on
	if on: at.dof_blur_amount=.055*smoothstep(.3,1.0,ads)
func outside()->bool:
	return g!=null and g.ui.terza and (not alive or dy!=null) and body!=null and is_instance_valid(body.b)
# fra camera e corpo c'e' il tetto di un ricovero o della sua scala
func _covered(p:Vector3,c:Vector3,_inside:bool)->bool:
	var to:=c+Vector3(0,.35,0)
	for b in w.tetti:
		if absf(b.position.x-c.x)<9 and absf(b.position.z-c.z)<9 and b.grow(.12).intersects_segment(p,to):
			return true
	return false
func _out_cam(dt:float)->void:
	var cam:=g.cam
	vm.visible=false
	var c:Vector3=body.b.bone(SBody.CHEST).origin
	if outT==0:
		outP=cam.position
		outC=c
		outA=0
		pitch=0
	outT+=dt
	outA+=dt*.07
	outC=outC.lerp(c,minf(1,dt*6))
	var el:=clampf(.40-pitch*.7,.10,1.15)
	pitch=clampf(pitch,-1.05,.42)
	var best:=outC+Vector3(0,1.6,0)
	var roof:=w.roofed(c.x,c.z)
	# si accorcia la distanza, poi si sale, finche' il corpo e' in vista
	for e2 in [[el,0.0],[minf(1.2,el+.35),0.0],[el,.6],[el,-.6],[1.25,0.0],[el,1.3],[el,-1.3],[el,2.6]]:
		var ok:=false
		var e:float=e2[0]
		var a:float=yaw+outA+e2[1]
		for R in [3.6,3.0,2.4,1.8,1.3]:
			var p:=outC+Vector3(-sin(a)*cos(e)*R,sin(e)*R+.15,-cos(a)*cos(e)*R)
			if roof:
				p.y=minf(p.y,outC.y+1.35)
			if p.y>w.h(p.x,p.z)+.25 and w.los(p,outC+Vector3(0,.45,0)) and not _covered(p,outC,roof):
				best=p
				ok=true
				break
		if ok:
			break
	best.y=maxf(best.y,w.h(best.x,best.z)+.25)
	var k:=smoothstep(0.0,1.0,minf(1,outT/1.3))
	outP=outP.lerp(best,minf(1,dt*(1.5+5.0*k)))
	outP.y=maxf(outP.y,w.h(outP.x,outP.z)+.2)
	cam.position=outP
	var to:=outC+Vector3(0,.15,0)
	if outP.distance_to(to)>.2:
		var q:=Basis.looking_at(to-outP,Vector3.UP).get_rotation_quaternion()
		cam.quaternion=cam.quaternion.slerp(q,minf(1,dt*(3.0+9.0*k)))
	cam.fov=lerpf(cam.fov,58.0,minf(1,dt*2))
func hud()->Array:
	if bt!=null and bt.sit: return [str(bt.b.shells[bt.b.k]),"colpi",bt.b.pz().n]
	if seat is Tank:
		var w2:Dictionary=seat.D.guns[seat.sel]
		return ["…" if w2.k=="can" and w2.cd>0 else "pronto","","%s — %s, corazza %d%%%s"%[seat.D.name,w2.name,roundi(maxf(0,seat.hp)/seat.D.hp*100),"" if seat.trk else ", cingolo spezzato"]]
	if seat!=null:
		return ["…" if seat.rlt>0 else str(int(seat.ammo)),"colpi","%s — %s"%[seat.name,"mitraglia" if seat.mode=="case" else "granata"]]
	if carry!=null: return ["","",{"mg08":"MG 08","vickers":"Vickers","hotchkiss":"Hotchkiss Mle 1914"}[carry.type]+" in spalla"]
	if mg!=null:
		var m=mg
		return ["…" if m.rl>0 else str(m.ammo),"/ %d %s"%[m.belts,"lastrine" if m.type=="hotchkiss" else "nastri"],{"mg08":"MG 08","vickers":"Vickers","hotchkiss":"Hotchkiss Mle 1914"}[m.type]+(" — rovente" if m.heat>.6 else "")]
	if wpn=="knife":
		return ["","",g.sc.att.knife+", fasce %d"%fasce]
	if W.id=="flame":
		return [("%.1f"%fuel if fuel<10 else str(int(fuel))).replace(".",","),"secondi di getto",W.name]
	return [str(mag),"/ %d"%pool,W.name+", fasce %d"%fasce+(", bende per gli altri %d"%bende if cls=="medico" else ("  ·  artiglieria %d / %d / %d"%g.cm.batt[0].shells if cls=="comandante" else ""))]

# --- corpo a corpo: lui ti e' addosso, vince chi spinge di piu'
var gr=null
func grapple(s:Sol)->void:
	gr={"s":s,"m":.46,"t":0.0,"k":rnd(.17,.27)}
	thr=0
	rel=0
	wc=false
	wp=false
	vel=Vector2.ZERO
	g.snd.play("yell",null,.9)
	g.snd.play("flesh",null,.6)
	shake=1
	g.ui.sub("Corpo a corpo!",true)
func hold_enemy(s:Sol,dt:float)->void:
	var f:=Vector3(sin(yaw),0,cos(yaw))
	var d:float=.86+.05*sin(g.t*9)-(.16*(.5-gr.m) if gr!=null else 0.0)
	s.x=lerpf(s.x,x+f.x*d,minf(1,dt*12))
	s.z=lerpf(s.z,z+f.z*d,minf(1,dt*12))
	s.y=lerpf(s.y,maxf(w.h(s.x,s.z),y-.15),minf(1,dt*12))
	s.yaw=yaw+PI+.10*sin(g.t*7)
	s.want=s.yaw
	s.b.position=s.pos()
	s.b.rotation=Vector3(.05+.04*sin(g.t*8),s.yaw,.07*sin(g.t*6))
	s.b.play("port",.12,2.2)
	s.pose_="port"
	s.b.ap.advance(dt)
	s.b.face(1,0)
func _struggle(dt:float)->void:
	var s:Sol=gr.s
	if s.hp<=0 or s.down>0:
		gr=null
		return
	gr.t+=dt
	gr.m-=dt*gr.k*(1+gr.t*.12)
	y=lerpf(y,w.h(x,z),minf(1,dt*12))
	shake=maxf(shake,.28)
	yaw+=sin(g.t*5.3)*dt*.35
	pitch=lerpf(pitch,-.07,dt*5)
	supp=.4
	stam=maxf(.1,stam-dt*.05)
	mv=0
	if randf()<dt*1.6:
		g.snd.play(["grunt","hurt","breath"].pick_random(),null,.6)
	# anche nella stretta cerca di infilarti la lama
	gr.st=float(gr.get("st",1.3))-dt
	if gr.st<0:
		gr.st=rnd(1.1,2.0)
		if randf()<.55:
			hp-=rnd(6,13)
			hitT=0
			lens=minf(1,lens+.18)
			shake=1.0
			_blood(vb+.12)
			g.snd.play("flesh",null,.9)
			if hp<=0:
				gr=null
				prompt=null
				_down(s.pos(),false,1,0)
				return
	prompt="Premi %s ripetutamente per liberarti   %s"%[Keys.key("melee"),"█".repeat(clampi(roundi(gr.m*16),0,16))+"░".repeat(clampi(16-roundi(gr.m*16),0,16))]
	var f:=Vector3(sin(yaw),0,cos(yaw))
	if gr.m>=1:
		gr=null
		prompt=null
		var p:Vector3=s.b.bone(SBody.NECK).origin
		s.b.rotation=Vector3(0,s.yaw,0)
		if wpn=="knife" or randf()<.55:
			s.b.wound(SBody.HEAD,p,.13)
			g.fx.blood(p,-f*.5+Vector3(0,.4,0),2.8)
			g.snd.play("gurg",null,1)
			var r=g.kill(s,f*1.2,rnd(4,8),0,1,f*20)
			if r:
				g._spurt(r,SBody.NECK,rnd(6,10))
		else:
			g.snd.play("bone",null,1.1)
			g.fx.gore(p,10,4)
			g._helmet_off(s,f*3+Vector3(0,3,0))
			g.kill(s,f*.6,0,g.fer.capo(s.b,s.b.bone(SBody.HEAD)*Vector3(0,.09,0),f,1),2,f*9)
		g.snd.play("flesh",null,1)
		_blood(vb+.3)
		lens=minf(.85,lens+.45)
		shake=.9
		stabT=0
		cd=.4
	elif gr.m<=0 or gr.t>8:
		gr=null
		prompt=null
		push+=-f*3.2+Vector3(0,1.6,0)
		s.cd=1.6
		s.b.rotation=Vector3(0,s.yaw,0)
		hurt(rnd(52,96),s.pos())
# --- azioni attorno: ambienti, ricoveri, filo spinato
var cut:=0.0
var cutw=null
func _room():
	for i in w.inter:
		if absf(i.x-x)<2.1 and absf(i.z-z)<1.7:
			return i
	return null
func _hurt()->bool: return hp<96 or arm_>0 or leg_>0 or bleed>.05
# medico in piedi accanto a te: solo chi e' vivo puo' curarti
func _near_med():
	if not _hurt() or cls=="medico" and band>0: return null
	for s in g.sol:
		if s.team==0 and s.med and s.hp>0 and s.down<=0 and s.burn<=0 and not s.st in ["evac","climb","resa","pris","fuga"] and Vector2(s.x-x,s.z-z).length()<1.9 and absf(s.y-y)<1.3 and g._foe(s)[1]>6: return s
	return null
func _dead_med():
	if fasce>=3 and (cls!="medico" or bende>=6): return null
	for r in g.rag:
		if r.has("medico") and not r.has("preso") and r.agony<=0 and is_instance_valid(r.b):
			var c:Vector3=r.b.bone(0).origin
			if Vector2(c.x-x,c.z-z).length()<1.5 and absf(c.y-y)<1.6: return r
	return null
func _nurse(i:Dictionary):
	for s in g.sol:
		if s.team==0 and s.med and s.hp>0 and s.down<=0 and Vector2(s.x-i.x,s.z-i.z).length()<4.5: return s
	return null
func _cura(dt:float)->void:
	if cura<=0: return
	if curm==null or curm.hp<=0 or curm.down>0 or Vector2(curm.x-x,curm.z-z).length()>2.6:
		cura=0
		curm=null
		bfree=false
		g.ui.sub("La medicazione si interrompe")
		return
	vel*=.5
	curm.want=atan2(x-curm.x,z-curm.z)
	curm.tsp=0
	curm.supp=0
	cura-=dt
	if fmod(cura,.7)<dt: g.snd.play("click",null,.4,.6)
	if cura<=0:
		hp=100
		arm_=0
		leg_=0
		bleed=0
		fasce=maxi(fasce,1)
		bfree=false
		curm=null
		g.ui.sub("Medicato")
func _dug():
	if nades_<=0 or g.stage!="att" or not g.breach:
		return null
	for d in w.dug:
		if d.size()<4 and int(d[2]) in [g.tgt,g.sup()] and Vector2(d[0]-x,d[1]-z).length()<1.5:
			return d
	return null
func _wire():
	var f:=Vector2(sin(yaw),cos(yaw))
	for d in [0.0,.8,1.5]:
		var q=w.wire_at(x+f.x*d,z+f.y*d)
		if q!=null:
			return q
	return null
func _around():
	if turn>0 or band>0:
		return null
	if bt!=null: return prompt
	if carry!=null:
		return "% per piazzare la mitragliatrice" if dove!=null else "Cerca un punto in piano per la mitragliatrice"
	var cn=_near_can()
	if cn!=null:
		if cn.team==1:
			return null if cn.gun!=null else "% per girare il cannone contro il nemico"
		return "% per usare il "+cn.name
	var tk=_near_tank()
	if tk!=null:
		return "% per salire sul "+tk.D.name
	var gd=_gun_near()
	if gd!=null:
		var n:String=Cls.gname(g.sc,gd.get_meta("gun"))
		if pick>0:
			return "Raccogli… %d%%"%roundi(pick/.8*100)
		var sta:String=" ("+["scarico","mezzo carico","carico"][int(gd.get_meta("mag"))]+")"
		var ro=_room()
		if cls=="medico" and bende>0 and _hurt_near()!=null: pass
		elif ro!=null and g.t>ro.cd and not ro.has("smk"):
			return "Tieni premuto % per raccogliere "+n+sta+"\nPremi % per "+{"deposito":"munizioni e granate","cucina":"mangiare e bere qualcosa","infermeria":"farti medicare"}[ro.t]
		else: return "Tieni premuto % per raccogliere "+n+sta
	var rs:=g.um.near_pl()
	if rs!=null:
		return "% per farlo prigioniero"
	if _near_peri()!=null:
		return "% per osservare dal periscopio"
	if _near_med()!=null: return "Ti sta medicando…" if cura>0 else "% per farti medicare"
	if _dead_med()!=null: return "% per prendere le bende del medico caduto"
	var i=_room()
	if i!=null and i.t=="infermeria" and g.t>i.cd: return "% per farti medicare" if _nurse(i)!=null else "% per prendere fasce e bende: qui non c’è più nessuno che medichi"
	if i!=null and i.has("smk"): return "Il deposito brucia: allontanati!"
	if i!=null and g.t>i.cd:
		return {"deposito":"% per prendere munizioni e granate","cucina":"% per mangiare e bere qualcosa","infermeria":"% per farti medicare"}[i.t]
	if _dug()!=null:
		return "% per gettare una granata nel ricovero"
	if cls=="medico":
		var r=_hurt_near()
		if r!=null:
			return ("Lo stai fasciando… %d%%"%roundi(tend/2.6*100) if tend>0 else "Tieni premuto % per curare il ferito") if bende>0 else "Bende finite: rifornisciti all’infermeria"
	if _wire()!=null:
		return "Tagli il filo… %d%%"%roundi(cut/1.9*100) if cut>0 else "Tieni premuto % per tagliare il filo spinato"
	return null
# aria, maschera e gas: senza protezione si tossisce, poi bruciano i polmoni
func _breathe(dt:float)->void:
	if maskW>0:
		maskW-=dt
		if maskW<=0:
			mask=not mask
	maskT=move_toward(maskT,1.0 if mask or maskW>0 and not mask and maskW<.55 else 0.0,dt*2.4)
	g.snd.lv("maskb",.55+.25*(1-stam) if mask else 0.0)
	if mask or gasc<.04:
		gasd=maxf(0,gasd-dt*.22)
	else:
		if gasd<.02 and smell<g.t:
			smell=g.t+30
			g.ui.sub("Un odore pungente ti prende alla gola" if g.gas.kind=="cloro" else "Odore di fieno appena tagliato")
		gasd=minf(6,gasd+gasc*dt)
		if gasd>.3 and g.ui.hintT<0 and maskW<=0:
			g.ui.hint("Stai respirando gas. %s per la maschera"%Keys.key("mask"),2)
	if gasd>.35:
		cgh-=dt
		if cgh<0:
			cgh=rnd(1.3,2.6)
			g.snd.play("cough",null,.8)
			recoil+=Vector2(rnd(-.03,.03),-rnd(.02,.05))
			shake=maxf(shake,.45)
	if gasd>1.1 and not mask and gasc>.04:
		hp-=dt*gasc*16
		stam=minf(stam,.35)
		if hp<=0:
			g.snd.lv("maskb",0)
			_down(Vector3(x,y,z+1),false,1,0)
			g.ui.sub("Il gas ti ha bruciato i polmoni",true)
# arma abbandonata a portata di mano
func _gun_near():
	var b=null
	var bd:=2.0
	for d in g.deb:
		if not is_instance_valid(d) or not d.has_meta("gun"):
			continue
		var q:Vector3=d.global_position
		var l:=Vector2(q.x-x,q.z-z).length()
		if l<bd and absf(q.y-y)<1.6:
			bd=l
			b=d
	return b
func _take(d:RigidBody3D)->void:
	var n:String=d.get_meta("gun")
	var k:int=d.get_meta("mag")
	var W2:Dictionary=Cls.pickup(g.sc,n)
	if W2.is_empty():
		return
	# l'arma che avevi resta dov'eri
	if W.id!="flame" and mag+pool>0:
		_drop_mine()
	var o:Dictionary=Cls.from_gun(g.sc,n)
	if not o.is_empty():
		cls=o.cls
		arm=o.arm
	W=W2
	_view()
	wpn="gun"
	mag=[0,int(W.mag*.5),W.mag][k]
	pool=[0,int(W.pool*.25),int(W.pool*.5)][k]
	draw=1
	# il serbatoio era sulla schiena del caduto: ora ce l'ha chi ha preso la lancia
	for r in g.rag:
		if is_instance_valid(r.b) and r.b.has_meta("arma") and is_same(r.b.get_meta("arma"),d):
			if r.get("fl",false):
				r.fl=false
				g._strip_tank(r.b)
	rotta=false
	d.queue_free()
	g.deb.erase(d)
	g.snd.play("bolt",null,.7,.9)
	g.ui.sub("Hai preso %s"%W.name)
func _drop_mine()->void:
	var rb:=RigidBody3D.new()
	var cs:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	var ab:AABB=Game._gun_box(gunm)
	b.size=ab.size+Vector3(.02,.02,.02)
	cs.shape=b
	cs.position=ab.get_center()
	rb.add_child(cs)
	rb.mass=4
	var mdl:=Game.weapon_node(W.mdl)
	rb.add_child(mdl)
	g.add_child(rb)
	var f:=Vector3(sin(yaw),0,cos(yaw))
	rb.global_position=eye()+f*.5-Vector3(0,.5,0)
	rb.global_rotation=Vector3(0,yaw,0)
	rb.set_meta("gun",W.get("gun",W.mdl))
	rb.set_meta("mag",2 if mag>W.mag*.5 else (1 if mag+pool>0 else 0))
	g._deb(rb,f*1.2+Vector3(0,.6,0),3)
# alzare le mani: solo se qualcuno ti ha davvero sotto tiro
func _aimed()->Sol:
	for s in g.sol:
		if s.team!=1 or s.hp<=0 or s.st in ["evac","resa","pris"] or s.med:
			continue
		var d:=Vector2(x-s.x,z-s.z)
		var l:=d.length()
		if l>16 or l<.6:
			continue
		# ti ha davanti e ti sta guardando, oppure ti e' addosso
		if (sin(s.yaw)*d.x+cos(s.yaw)*d.y)/l<(.62 if l>6 else .1):
			continue
		if l<4.5 or w.los(Vector3(s.x,s.y+1.4,s.z),eye()):
			return s
	return null
func _surrender(dt:float)->void:
	if gave or dy!=null:
		return
	var s:=_aimed()
	if s==null:
		give=maxf(0,give-dt*2)
		return
	if not key.get("give",false):
		if give<=0 and g.ui.hintT<0:
			g.ui.hint("Tieni premuto %s per arrenderti"%Keys.key("give"),1.5)
		give=maxf(0,give-dt*2)
		return
	give+=dt
	vel*=.3
	wc=false
	wp=false
	if wpn!="knife" and give>.3:
		hid=1.0
	prompt="Mani in alto… %d%%"%roundi(give/1.6*100)
	if give>1.6:
		_taken_prisoner(s)
func _taken_prisoner(s:Sol)->void:
	gave=true
	prompt=null
	if mag+pool>0 and W.id!="flame":
		_drop_mine()
	mag=0
	pool=0
	nades_=0
	g.snd.play("yell",s.pos()+Vector3(0,1.5,0),.9,.95,10)
	# non tutti fanno prigionieri
	if randf()<.45 or g.stage=="att" and g.breach and randf()<.5:
		g.ui.sub("Non fa prigionieri.",true)
		get_tree().create_timer(1.1,true,false,true).timeout.connect(func():
			if alive:
				hurt(400,s.pos(),false,1,1.0))
		return
	g.ui.sub("Ti portano via disarmato. Per te la guerra è finita.",true)
	g.fallen.append({"n":id.n,"a":id.a,"c":id.c,"m":id.m,"t":g.ui.clock(),"how":"Fatto prigioniero"})
	get_tree().create_timer(2.6,true,false,true).timeout.connect(func():
		if alive and not g.over:
			id.t=g.ui.clock()
			id.how="Fatto prigioniero"
			alive=false
			deadT=4.35
			dead_shown=false
			g.ui.dying())
# rifornimento completo dal menu sviluppatore
func resupply()->void:
	mag=W.mag
	pool=W.pool
	if W.id=="flame":
		fuel=W.fuel
	nades_=maxi(nades_,Cls.C[cls].nades)
	bende=6
	fasce=3
	hp=100
	stam=1
	bleed=0
	gasd=0
	arm_=0
	leg_=0
	rel=0
	if mg!=null:
		mg.ammo=mg.cap
		mg.belts=maxi(mg.belts,4)
		mg.heat=0
		mg.jam=0
	g.snd.play("bolt",null,.7,.9)
	g.ui.sub("Rifornito")
func _hurt_near():
	if cls!="medico":
		return null
	for r in g.rag:
		if r.team==0 and r.agony>1 and not r.old and not r.has("stable") and not r.has("end") and not r.has("ust"):
			var c:Vector3=r.b.bone(SBody.CHEST).origin
			if Vector2(c.x-x,c.z-z).length()<1.9 and absf(c.y-y)<1.8:
				return r
	return null
# raccogliere richiede un attimo, come chinarsi davvero
func _pickup(dt:float)->void:
	if not key.get("use",false) or carry!=null or mg!=null or gate>0 or cls=="medico" and bende>0 and _hurt_near()!=null:
		pick=0
		return
	var d=_gun_near()
	if d==null:
		pick=0
		return
	pick+=dt
	if pick>.8:
		pick=0
		_take(d)
func _tend(dt:float)->void:
	if W.id!="pistol" or not key.get("use",false) or bende<=0 or mg!=null or gate>0:
		tend=0
		return
	var r=_hurt_near()
	if r==null:
		tend=0
		return
	var o:=tend
	tend+=dt
	vel*=.7
	if int(o/.6)!=int(tend/.6):
		g.snd.play("click",null,.4,.6)
		_blood(vb+.03)
	if tend>2.6:
		tend=0
		bende-=1
		g.fer.revive(r)
		g.ui.sub("Fasciato. Non può più combattere, ma vivrà" if r.has("stable") else "Rimesso in piedi")
func _act()->void:
	if carry!=null:
		_place()
		return
	var rs:=g.um.near_pl()
	if rs!=null:
		g.um.capture(rs,0)
		g.snd.play("grunt",null,.4)
		return
	var pq=_near_peri()
	if pq!=null and thr<=0 and band<=0:
		_peri_on(pq)
		return
	var cn=_near_can()
	if cn!=null and thr<=0 and mant<=0 and band<=0:
		if cn.team==1:
			if cn.gun!=null:
				g.ui.sub("C’è ancora il servente")
				return
			turn=2.8
			turnc=cn
			g.ui.sub("Giri il cannone verso il nemico")
			g.snd.play("trk",null,.0001)
			g.snd.play("bolt",null,.7,.55)
			return
		_sit(cn)
		return
	var tk=_near_tank()
	if tk!=null and thr<=0 and band<=0:
		_sit(tk)
		return
	if cls=="medico" and _hurt_near()!=null:
		return
	if _near_mg()!=null:
		_use()
		return
	var md=_near_med()
	if md!=null and cura<=0 and band<=0:
		cura=2.4
		curm=md
		bfree=true
		g.ui.sub("Il medico si china su di te")
		return
	var dm=_dead_med()
	if dm!=null:
		dm.preso=true
		fasce=3
		bende=6
		g.snd.play("click",null,.6,.7)
		g.ui.sub("Prendi fasce e bende dalla sua borsa")
		return
	var i=_room()
	if i!=null and i.t=="infermeria" and g.t>i.cd and _nurse(i)==null:
		i.cd=g.t+45
		fasce=3
		bende=6
		g.snd.play("click",null,.6,.7)
		g.ui.sub("Tre fasce dallo scaffale: dovrai medicarti da solo")
		return
	if i!=null and g.t>i.cd and not i.has("smk"):
		i.cd=g.t+45
		match i.t:
			"deposito":
				pool=W.pool
				if W.id=="flame" and not rotta:
					fuel=W.fuel
				nades_=maxi(nades_,Cls.C[cls].nades)
				g.ui.sub("Hai fatto rifornimento")
				g.snd.play("bolt",null,.8,.8)
				g.snd.play("metal",null,.3,1.5)
			"cucina":
				hp=minf(100,hp+35)
				stam=1
				g.ui.sub("Un sorso di vino e un pezzo di pane")
				g.snd.play("click",null,.5,.7)
			"infermeria":
				hp=100
				bleed=0
				gasd=0
				band=1.4
				bfree=true
				arm_=0
				leg_=0
				bende=6
				fasce=3
				g.ui.sub("Ti steccano, ti fasciano e ti danno tre fasce")
		return
	var d=_dug()
	if d!=null:
		nades_-=1
		g.mine_dugout(d)
		g.ui.sub("Granata nel ricovero!")
func _wire_cut(dt:float)->void:
	if not key.get("use",false) or mg!=null or turn>0 or band>0 or gate>0:
		cut=0
		return
	var q=_wire()
	if q==null or _near_mg()!=null or _room()!=null or cls=="medico" and _hurt_near()!=null:
		cut=0
		return
	var o:=cut
	cut+=dt
	vel*=.8
	if int(o/.45)!=int(cut/.45):
		g.snd.play("click",null,.8,1.3)
		g.snd.play("metal",null,.18,2.2)
	if cut>1.9:
		cut=0
		var f:=Vector2(sin(yaw),cos(yaw))
		w.cut_wire(x+f.x*1.1,z+f.y*1.1,1.9)
		g.ui.sub("Varco aperto")
