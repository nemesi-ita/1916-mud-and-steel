extends RefCounted
# Gesti dei soldati che le animazioni registrate non hanno: feriti a terra, trasporto dei caduti, resa, prigionieri, carica.
# Le pose nascono qui osso per osso (due segmenti per arto, con il gomito o il ginocchio dalla parte giusta)
var g:Game
const UP3:=Vector3.UP
func _init(game:Game)->void: g=game
static func rnd(a:float,b:float)->float: return a+randf()*(b-a)
# --- cinematica inversa
# spazio dello scheletro: davanti = +z, sinistra del soldato = +x
static func rest(b:int)->Vector3: var a:Array=SBody.info.rest[b];return Vector3(a[0],a[1],a[2])
static func _gl(sk:Skeleton3D,i:int)->Transform3D: return sk.get_bone_global_pose(i)
static func _setg(sk:Skeleton3D,i:int,G:Basis)->void:
	var p:=sk.get_bone_parent(i)
	var P:=_gl(sk,p).basis.orthonormalized() if p>=0 else Basis()
	sk.set_bone_pose_rotation(i,(P.inverse()*G).orthonormalized().get_rotation_quaternion())
static func _arc(a:Vector3,b:Vector3)->Basis:
	a=a.normalized();b=b.normalized()
	var c:=a.cross(b)
	if c.length()<1e-5: return Basis() if a.dot(b)>0 else Basis(Vector3.RIGHT if absf(a.x)<.9 else Vector3.UP,PI)
	return Basis(c.normalized(),a.angle_to(b))
# porta l'estremita' di un arto sul punto T (spazio dello scheletro); pole = verso del gomito o del ginocchio
static func limb(sk:Skeleton3D,a:int,b:int,c:int,T:Vector3,pole:Vector3,w:=1.0)->void:
	var A:=_gl(sk,a).origin
	var L1:=(rest(b)-rest(a)).length()
	var L2:=(rest(c)-rest(b)).length()
	var d:=T-A
	var L:=clampf(d.length(),absf(L1-L2)+.02,L1+L2-.004)
	var u:=d.normalized()
	var ca:=clampf((L1*L1+L*L-L2*L2)/(2*L1*L),-1,1)
	var pp:=(pole-u*pole.dot(u)).normalized()
	var E:=A+u*(ca*L1)+pp*(sqrt(maxf(0,1-ca*ca))*L1)
	var H:=A+u*L
	var q0:=sk.get_bone_pose_rotation(a)
	var q1:=sk.get_bone_pose_rotation(b)
	_setg(sk,a,_arc(rest(b)-rest(a),E-A))
	_setg(sk,b,_arc(rest(c)-rest(b),H-E))
	if w<1.0:
		sk.set_bone_pose_rotation(a,q0.slerp(sk.get_bone_pose_rotation(a),w))
		sk.set_bone_pose_rotation(b,q1.slerp(sk.get_bone_pose_rotation(b),w))
static func rot(sk:Skeleton3D,b:int,x:float,y:=0.0,z:=0.0)->void: sk.set_bone_pose_rotation(b,Quaternion.from_euler(Vector3(x,y,z)))
# azzera la posa: in piedi, braccia come nel modello
static func zero(sk:Skeleton3D)->void:
	for i in sk.get_bone_count():
		sk.set_bone_pose_rotation(i,Quaternion.IDENTITY)
		var p:=sk.get_bone_parent(i)
		sk.set_bone_pose_position(i,rest(i)-(rest(p) if p>=0 else Vector3.ZERO))
# --- feriti a terra ------------------------------------------------------------------
# modi: stringe (si tiene la ferita), chiama (mezzo sollevato, un braccio in alto), striscia (verso la propria trincea)
func wounded(r:Dictionary,dt:float)->bool:
	var b:SBody=r.b
	if r.has("pl") or r.has("bed") or r.burn>0 or r.has("end") or r.has("carried"): return false
	if not r.has("ge"):
		# prima la caduta vera, poi il ferito riprende il controllo del corpo
		if r.t<1.0 or b.sim!=null and r.t<2.6 and b.bone(SBody.CHEST).origin.y-g.w.hb(b.bone(SBody.CHEST).origin.x,b.bone(SBody.CHEST).origin.z,b.quota())>.5: return false
		if not g.fx.near(b.bone(0).origin,55): return false
		_begin(r)
	var e:Dictionary=r.ge
	e.t+=dt
	e.k=minf(1,e.k+dt*1.5)
	e.nx-=dt
	if e.nx<0: _next(r,e)
	if e.m=="striscia": _drag_self(r,e,dt)
	_pose(r,e,dt)
	return true
func _begin(r:Dictionary)->void:
	var b:SBody=r.b
	var hp:=b.bone(SBody.HIPS)
	var ch:=b.bone(SBody.CHEST).origin
	if b.sim: b.freeze()
	if not b.lay_.is_empty(): b.lay_step(9)
	var old:=[]
	for i in 21: old.append(b.sk.get_bone_pose_rotation(i))
	var d:=ch-hp.origin
	d.y=0
	if d.length()<.1: d=Vector3(sin(b.rotation.y),0,cos(b.rotation.y))
	var hid:int=b.hide
	var e:={"t":0.0,"k":0.0,"old":old,"op":b.sk.get_bone_pose_position(0),"og":b.global_transform,"x":hp.origin.x,"z":hp.origin.z,"y":hp.origin.y,"yaw":atan2(d.x,d.z),"m":"","nx":0.0,"ph":randf()*9.0,"sd":1.0 if randf()<.5 else -1.0,
		"aL":not (hid>>3&1 or hid>>4&1),"aR":not (hid>>5&1 or hid>>6&1),"lL":not (hid>>7&1),"lR":not (hid>>10&1),"sL":not (hid>>8&1 or hid>>7&1),"sR":not (hid>>11&1 or hid>>10&1),"sm":0.0,"wv":0.0}
	e.w=_where(r,e)
	r.ge=e
	b.held=true
# quale parte premere: l'arto mancante o colpito, il ventre, il petto
func _where(r:Dictionary,e:Dictionary)->int:
	if not e.lL or not e.sL: return SBody.THL
	if not e.lR or not e.sR: return SBody.THR
	if not e.aL: return SBody.UPL
	if not e.aR: return SBody.UPR
	if r.has("belly"): return SBody.SPINE
	return {0:SBody.SPINE,1:SBody.CHEST,3:SBody.UPL,4:SBody.LOL,14:SBody.LOL,5:SBody.UPR,6:SBody.LOR,15:SBody.LOR,7:SBody.THL,8:SBody.SHL,9:SBody.SHL,10:SBody.THR,11:SBody.SHR,12:SBody.SHR}.get(int(r.bn),SBody.CHEST)
func home_z(tm:int,x:float,z:float)->float:
	# la linea amica piu' vicina
	var b:=1e9
	var o:=z
	for k in g.w.tr:
		if k==-4: continue
		var mine:bool=(k>0)==(tm==0)
		if g.stage=="def" and k==g.tgt: mine=tm!=g.atk
		if g.stage=="att" and k==g.own: mine=tm==g.atk
		if not mine: continue
		var q:=g.w.tc(x,k)
		if absf(q-z)<b: b=absf(q-z);o=q
	return o
func _next(r:Dictionary,e:Dictionary)->void:
	var arms:=int(e.aL)+int(e.aR)
	var tz:=home_z(r.team,e.x,e.z)
	var can:bool=arms>0 and not r.has("belly") and not r.has("cough") and absf(tz-e.z)>2.2 and g.w.in_trench(e.x,e.z)==0
	var c:=[["stringe",1.0]]
	if arms>0: c.append(["chiama",.55 if r.agony>5 else .25])
	if can: c.append(["striscia",1.6 if r.has("lame") or r.crawl!=null or r.agony>6 else .5])
	if r.has("stable"): c=[["stringe",.8],["chiama",.35]]
	var s:=0.0
	for q in c: s+=q[1]
	var u:=randf()*s
	var m:="stringe"
	for q in c:
		u-=q[1]
		if u<=0: m=q[0];break
	if m!=e.m:
		# si passa da una posa all'altra senza scatti
		e.k=0.0
		for i in 21: e.old[i]=r.b.sk.get_bone_pose_rotation(i)
		e.op=r.b.sk.get_bone_pose_position(0)
		e.og=r.b.global_transform
	e.m=m
	e.nx={"stringe":rnd(3,6),"chiama":rnd(2.6,4.6),"striscia":rnd(5,11)}[m]
	if m=="chiama" and r.agony>4 and randf()<.35 and g.t-float(g.get_meta("ult",-99.0))>5.0:
		g.set_meta("ult",g.t)
		r.call=g.t
		g.say(g._cry(r.team),r.b.bone(SBody.CHEST).origin)
func _drag_self(r:Dictionary,e:Dictionary,dt:float)->void:
	var tz:=home_z(r.team,e.x,e.z)
	var want:=atan2(clampf(-e.x*.01,-.3,.3),tz-e.z)
	e.yaw=lerp_angle(e.yaw,want,minf(1,dt*1.3))
	# avanza a strappi: braccia che tirano, poi una pausa per respirare
	var arms:=int(e.aL)+int(e.aR)
	var pull:=maxf(0,sin(e.t*2.5+e.ph))
	var v:=.52*pull*(1.0 if arms==2 else .55)*clampf(r.agony*.25,.15,1)
	var nx:float=e.x+sin(e.yaw)*v*dt
	var nz:float=e.z+cos(e.yaw)*v*dt
	if g.w.h(nx,nz)-g.w.h(e.x,e.z)<.5: e.x=nx;e.z=nz
	e.sm-=v*dt
	if e.sm<0:
		e.sm=.15
		_scia(e,e.x,e.z,e.yaw)
	if absf(tz-e.z)<1.6: e.nx=0
# striscia lasciata da un corpo trascinato: segno sfrangiato e continuo, con una chiazza ogni tanto
func _scia(e:Dictionary,x:float,z:float,yaw:float)->void:
	var s:=rnd(-.07,.07)
	g.w.stain(x+cos(yaw)*s,z-sin(yaw)*s,rnd(.13,.19),0,rnd(.50,.85),0,2.3,yaw)
	if randf()<.5: g.w.stain(x+cos(yaw)*rnd(.10,.20),z-sin(yaw)*rnd(.10,.20),.07,0,.6,0,3.2,yaw)
	e.pz=float(e.get("pz",2.0))-.15
	if e.pz<0:
		e.pz=rnd(1.6,3.8)
		g.w.stain(x,z,rnd(.26,.40),0,.75)
func _pose(r:Dictionary,e:Dictionary,dt:float)->void:
	var b:SBody=r.b
	var sk:=b.sk
	var T:float=e.t
	var ph:float=e.ph
	var w:=g.w
	var pr:bool=e.m=="striscia"
	zero(sk)
	# il corpo segue il pendio sotto di se'
	var f:=Vector3(sin(e.yaw),0,cos(e.yaw))
	var c:=Vector3(e.x,0,e.z)
	var y0:=w.hs(e.x,e.z,e.y+.4)
	var ya:=w.hs(e.x+f.x*.55,e.z+f.z*.55,e.y+.4)
	var yb:=w.hs(e.x-f.x*.65,e.z-f.z*.65,e.y+.4)
	var sl:=clampf((ya-yb)/1.2,-.8,.8)
	var lo:=minf(y0,minf(ya,yb))
	if maxf(y0,maxf(ya,yb))-lo>.60:
		# a cavallo di un ciglio non si resta: scivola verso il basso e si mette lungo la parete
		var bu:=Vector2.ZERO
		var bh:=1e9
		for i in 10:
			var u:=Vector2(cos(i*TAU/10),sin(i*TAU/10))
			var q:=w.hs(e.x+u.x*.8,e.z+u.y*.8,e.y+.4)+w.hs(e.x+u.x*.4,e.z+u.y*.4,e.y+.4)
			if q<bh: bh=q;bu=u
		e.x+=bu.x*dt*1.9
		e.z+=bu.y*dt*1.9
		var a1:=atan2(bu.y,-bu.x)
		e.yaw=lerp_angle(e.yaw,a1 if absf(angle_difference(e.yaw,a1))<PI*.5 else a1+PI,minf(1,dt*3))
		sl=0.0
		e.vy=float(e.get("vy",0.0))+9.8*dt
		e.y=maxf(w.hs(e.x,e.z,e.y+.1),e.y-e.vy*dt)
	else:
		var ty:=maxf(y0,(ya+yb)*.5)
		if ty<e.y-.25:
			e.vy=float(e.get("vy",0.0))+9.8*dt
			e.y=maxf(ty,e.y-e.vy*dt)
		else:
			e.vy=0.0
			e.y=lerpf(e.y,ty,minf(1,dt*8))
	var br:=sin(T*3.1+ph)
	var fw:=Vector3(f.x,sl,f.z).normalized()
	var up:=(UP3-fw*fw.y).normalized()
	var rt:=up.cross(fw).normalized()
	var B:Basis
	var hy:=.13
	if pr:
		# prono: faccia a terra, petto appena sollevato sui gomiti
		B=Basis(rt,fw,-up) # terna destra: specchiata, il corpo passava per la misura zero e spariva un istante
		hy=.12
		var s:=sin(T*2.5+ph)
		rot(sk,SBody.HIPS,0,s*.10,0)
		rot(sk,SBody.SPINE,-.16,0,s*.10)
		rot(sk,SBody.CHEST,-.20,0,s*.08)
		rot(sk,SBody.NECK,-.30)
		rot(sk,SBody.HEAD,-.42+.08*br,s*.12)
	else:
		# supino, girato un po' sul fianco
		B=Basis(-rt,fw,up)
		var sd:float=e.sd
		var lift:=.62 if e.m=="chiama" else (.34 if e.w in [SBody.THL,SBody.THR,SBody.SHL,SBody.SHR] else .20)
		B=B*Basis(Vector3.UP,sd*(.10 if e.m=="chiama" else .34))
		hy=.125
		rot(sk,SBody.HIPS,0)
		rot(sk,SBody.SPINE,lift*.55+.03*br,0,.05*sin(T*1.3+ph))
		rot(sk,SBody.CHEST,lift*.45+.02*br,.10*sin(T*.9+ph))
		rot(sk,SBody.NECK,.22+.10*sin(T*1.7+ph))
		rot(sk,SBody.HEAD,.20+.16*sin(T*1.1+ph),.32*sin(T*.8+ph*2),.10*sin(T*2.3))
	var G:=Transform3D(B,Vector3(e.x,e.y+hy,e.z))
	var hr:=rest(SBody.HIPS)
	b.global_transform=G*Transform3D(Basis(),-hr)
	sk.force_update_all_bone_transforms()
	_legs(sk,e,T,ph,pr)
	sk.force_update_all_bone_transforms()
	_arms(b,sk,e,T,ph,pr)
	# raccordo con la posa precedente
	if e.k<1:
		var k:=smoothstep(0.0,1.0,e.k)
		b.global_transform=(e.og as Transform3D).interpolate_with(b.global_transform,k)
		sk.set_bone_pose_position(0,(e.op as Vector3).lerp(sk.get_bone_pose_position(0),k))
		for i in 21: sk.set_bone_pose_rotation(i,(e.old[i] as Quaternion).slerp(sk.get_bone_pose_rotation(i),k))
	b.face(clampf(.45+.35*sin(T*1.9+ph),0,1),.55 if r.agony<3 else .15)
func _legs(sk:Skeleton3D,e:Dictionary,T:float,ph:float,pr:bool)->void:
	for q in [[SBody.THL,SBody.SHL,SBody.FTL,1.0,e.lL,SBody.SHL],[SBody.THR,SBody.SHR,SBody.FTR,-1.0,e.lR,SBody.SHR]]:
		var x:float=q[3]
		var hip:=rest(q[0])
		var bad:bool=e.w==q[0] or e.w==q[5]
		var t:Vector3
		var pole:=Vector3(x*.25,0,1)
		if pr:
			# la gamba sana spinge, quella ferita resta trascinata
			var s:=sin(T*2.5+ph+(0.0 if x>0 else PI))
			var kn:=0.0 if bad else maxf(0,s)*.26
			t=hip+Vector3(x*(.06+kn*.75),-.86+kn,.02)
			pole=Vector3(x,0,.15)
		elif bad:
			# ginocchio raccolto verso le mani che stringono
			t=hip+Vector3(x*.05,-.58+.03*sin(T*4.0+ph),.18)
			pole=Vector3(x*.1,.25,1)
		elif e.w==SBody.SPINE:
			t=hip+Vector3(x*.03,-.50+.05*sin(T*1.6+x),.22)
		else:
			# l'altra gamba scalcia piano nella terra
			var u:=maxf(0,sin(T*1.5+ph+x))
			t=hip+Vector3(x*.10,-.84+.20*u,.05+.05*u)
		limb(sk,q[0],q[1],q[2],t,pole)
func _arms(b:SBody,sk:Skeleton3D,e:Dictionary,T:float,ph:float,pr:bool)->void:
	var W:=Vector3.ZERO
	var wb:int=e.w
	# il punto da premere, sulla superficie del corpo
	var A:=_gl(sk,wb)
	match wb:
		SBody.THL,SBody.THR: W=A*Vector3(0,-.20,.085)
		SBody.SHL,SBody.SHR: W=A*Vector3(0,-.06,.075)
		SBody.SPINE: W=A*Vector3(0,.02,.15)
		SBody.CHEST: W=A*Vector3(.05,.18,.14)
		SBody.UPL,SBody.LOL,SBody.UPR,SBody.LOR: W=A*((rest({SBody.UPL:SBody.LOL,SBody.LOL:SBody.HAL,SBody.UPR:SBody.LOR,SBody.LOR:SBody.HAR}[wb])-rest(wb))*.45)
	var press:=.012*sin(T*5.0+ph)
	for q in [[SBody.UPL,SBody.LOL,SBody.HAL,1.0,e.aL],[SBody.UPR,SBody.LOR,SBody.HAR,-1.0,e.aR]]:
		if not q[4]: continue
		var x:float=q[3]
		var ch:=_gl(sk,SBody.CHEST)
		var t:Vector3
		var pole:Vector3=ch.basis*Vector3(x,-.4,-.3)
		var own:bool=(wb in [SBody.UPL,SBody.LOL]) and x>0 or (wb in [SBody.UPR,SBody.LOR]) and x<0
		if pr:
			# un braccio si allunga e afferra il terreno, l'altro tira
			var s:=sin(T*2.5+ph+(0.0 if x>0 else PI))
			t=ch*Vector3(x*(.24+.06*s),.42+.20*s,.16-.04*maxf(0,s))
			pole=ch.basis*Vector3(x,-.2,.15)
			if own: t=ch*Vector3(x*.12,.02,.17)
		elif e.m=="chiama" and x==(1.0 if e.sd<0 and e.aL or not e.aR else -1.0) and not own:
			# la mano in alto che si agita: perche' qualcuno lo veda
			t=ch*Vector3(x*(.20+.16*sin(T*4.6)),.62,.20+.06*sin(T*2.3))
			pole=ch.basis*Vector3(x,0,-.6)
		elif e.m=="chiama" and not own and wb!=SBody.CHEST and wb!=SBody.SPINE:
			# l'altro braccio lo tiene sollevato da terra
			t=ch*Vector3(x*.40,-.16,-.24)
			pole=ch.basis*Vector3(x*.4,-.1,-1)
		elif own:
			# il braccio colpito resta stretto al petto
			t=ch*Vector3(-x*.02,.06,.20)
		else:
			t=W+(ch.basis*Vector3(x*.035,press+x*.02,.01))
		limb(sk,q[0],q[1],q[2],t,pole)
# --- trasporto di un caduto ----------------------------------------------------------
# due modi veri: in spalla chi non si muove piu', per le ascelle chi e' ancora vivo o pesa troppo
var jobs:Array=[] # {"s":soldato,"r":corpo,"m":modo,"ph":fase,"t":tempo}
var jt:=[4.0,7.0]
var nresT:=0.0
func carriers(dt:float)->void:
	nresT-=dt
	if nresT<0:
		nresT=.5
		nres=maxi(0,nres-1)
	for tm in 2:
		jt[tm]-=dt
		if jt[tm]>0: continue
		jt[tm]=rnd(5,9)
		if jobs.filter(func(j):return j.s.team==tm).size()<(2 if g.qi>0 else 1): _hire(tm)
	for j in jobs.duplicate(): _job(j,dt)
func _hire(tm:int)->void:
	if g.over: return
	var best=null
	var bd:=26.0
	var bs:Sol=null
	var A:=[]
	for s in g.sol:
		if A.size()<6 and s.team==tm and randf()<.35 and g.fx.near(s.pos(),90) and libero(s,tm): A.append(s)
	if A.is_empty(): return
	for r in g.rag:
		if r.team!=tm or r.has("pl") or r.has("bed") or r.has("carried") or r.has("portato") or r.has("mezzo") or r.has("ust") or r.burn>0 or r.b.sim!=null and r.t<4 or r.t<3 or not is_instance_valid(r.b): continue
		# chi e' ancora in agonia lo soccorrono i medici; qui i morti e chi e' gia' fasciato
		if r.agony>0 and not r.has("stable"): continue
		var c:Vector3=r.b.bone(0).origin
		if not g.fx.near(c,75) or absf(c.x)>90: continue
		if g.w.in_trench(c.x,c.z)>0 and absf(c.z-home_z(tm,c.x,c.z))<3.0 and randf()<.6: continue
		# allo scoperto si esce solo per pochi metri e quando nessuno spara: per il resto si aspetta la notte
		if g.w.in_trench(c.x,c.z)==0 and (absf(c.z-home_z(tm,c.x,c.z))>11.0 or g.t>g.zero-6 and g.left>4 and not g.over): continue
		# meno gambe ha, piu' colpisce chi guarda: ha la precedenza
		var pri:=-7.0 if r.b.hide&(1<<7|1<<8|1<<10|1<<11) else 0.0
		for s:Sol in A:
			var d:float=Vector2(s.x-c.x,s.z-c.z).length()+pri
			if d<bd: bd=d;best=r;bs=s
	if best==null: return
	var m:="spalla" if best.agony<=0 and randf()<.55 else "trascina"
	best.carried=true
	best.erase("ge")
	bs.set_meta("job",true)
	jobs.append({"s":bs,"r":best,"m":m,"ph":"va","t":0.0,"w":0.0})
func libero(s:Sol,tm:int)->bool:
	if s.team!=tm or s.hp<=0 or s.down>0 or s.gu>0 or s.fl or s.cmd or s.mg!=null or s.cn!=null or s.burn>0 or s.arm>0 or s.limp or s.st in ["evac","climb","lad","out","adv","resa","pris"] or s.has_meta("job") or s.pat!=null or s.ex!=null: return false
	if s.supp>.5: return false
	return g._foe(s)[1]>17.0
func _drop(j:Dictionary,ok:=false)->void:
	jobs.erase(j)
	var s:Sol=j.s
	for k in ["job","back","spalla","go"]: if s.has_meta(k): s.remove_meta(k)
	var r:Dictionary=j.r
	r.erase("carried")
	if not is_instance_valid(r.b): return
	if ok:
		r.portato=true
		fatti+=1
	if j.ph in ["porta","alza"]:
		var c:Vector3=r.b.bone(0).origin
		r.b.held=true
		if ok:
			r.b.lay(g.w,.7)
		else:
			g._wake(r)
			if r.b.sim==null: r.b.lay(g.w,.5)
func _job(j:Dictionary,dt:float)->void:
	var s:Sol=j.s
	var r:Dictionary=j.r
	if s.hp<=0 or s.down>0 or s.burn>0 or not is_instance_valid(r.b) or not g.rag.has(r) or s.st in ["resa","pris","evac"] or g.over:
		_drop(j)
		return
	j.t+=dt
	var F:=g._foe(s)
	if F[1]<9 or s.supp>1.4 or j.t>70:
		_drop(j)
		return
	var c:Vector3=r.b.bone(0).origin
	match j.ph:
		"va":
			var d:=Vector2(c.x-s.x,c.z-s.z).length()
			if d<.75:
				j.ph="alza"
				j.w=0.0
				if r.b.sim: r.b.freeze()
				if not r.b.lay_.is_empty(): r.b.lay_step(9)
				j.old=[]
				for i in 21: j.old.append(r.b.sk.get_bone_pose_rotation(i))
				j.op=r.b.sk.get_bone_pose_position(0)
				j.og=r.b.global_transform
				j.dest=_dest(s)
				s.set_meta("back" if j.m=="trascina" else "spalla",true)
				g.snd.play("grunt",s.pos()+Vector3(0,1,0),.6,1,6)
			elif j.t>24: _drop(j)
			else: s.set_meta("go",Vector3(c.x,2.3,c.z))
		"alza":
			j.w+=dt/1.5
			if s.has_meta("go"): s.remove_meta("go")
			if j.w>=1: j.ph="porta";j.w=1.0
		"porta":
			var D:Vector2=j.dest
			var d:=Vector2(D.x-s.x,D.y-s.z).length()
			if d<1.3: _drop(j,true);return
			s.set_meta("go",Vector3(D.x,1.15 if j.m=="spalla" else .72,D.y))
func _mine_k(tm:int,k:int)->bool:
	var mine:bool=(k>0)==(tm==0)
	if g.stage=="def" and k==g.tgt: mine=tm!=g.atk
	if g.stage=="att" and k==g.own: mine=tm==g.atk
	if g.stage=="att" and k==g.tgt and g.breach and tm==g.atk: mine=true
	return mine
func _dest(s:Sol)->Vector2:
	var w:=g.w
	var inside:=w.in_trench(s.x,s.z)>0
	var a:=w.node(s.x,s.z)
	if inside and a>=0:
		# infermeria raggiungibile per i camminamenti, altrimenti in disparte lungo il fosso
		var bd:=45.0
		var o=null
		for i in w.inter:
			if i.t=="infermeria" and _mine_k(s.team,int(i.k)):
				var d:=Vector2(i.x-s.x,i.z-s.z).length()
				var n:=w.node(i.x,i.z)
				if d<bd and n>=0 and w.step_to(a,n)>=0: bd=d;o=Vector2(i.x+rnd(-.8,.8),i.z)
		if o!=null: return o
	var best:=1e9
	var out:=Vector2(s.x,home_z(s.team,s.x,s.z))
	for i in w.nodes.size():
		var q:=w.nodes[i]
		var k:=int(q.y)
		if k in [6,7] or k!=5 and not _mine_k(s.team,k): continue
		var d:=Vector2(q.x-s.x,q.z-s.z).length()
		if inside:
			if d<6 or d>17 or w.step_to(a,i)<0: continue
			d=absf(d-9)+randf()*4
		elif w.wire_at(q.x,q.z)!=null: continue
		if d<best: best=d;out=Vector2(q.x,q.z)
	return out
# da un punto all'altro restando sempre dentro il fosso: mai tagliare per il terreno scoperto
func _path(s:Sol,x:float,z:float,v:float)->bool:
	var w:=g.w
	if Vector2(x-s.x,z-s.z).length()<.35: return true
	if w.in_trench(s.x,s.z)==0: return g._go(s,x,z,v)
	var a:=w.node(s.x,s.z)
	var b:=w.node(x,z)
	if a<0 or b<0 or a==b: return g._go(s,x,z,v)
	var n:=w.step_to(a,b)
	if n<0: return g._go(s,x,z,v)
	var A:=w.nodes[a]
	var N:=w.nodes[n]
	# si passa al nodo seguente solo se la strada e' tutta scavata
	var ok:=true
	for i in 5: if w.in_trench(lerpf(s.x,N.x,(i+1)/5.0),lerpf(s.z,N.z,(i+1)/5.0))==0: ok=false
	g._go(s,N.x if ok else A.x,N.z if ok else A.z,v)
	return false
# decide al posto di _think; vero se il soldato e' occupato a portare
func busy(s:Sol,dt:float)->bool:
	if not s.has_meta("job"): return false
	if s.has_meta("go"):
		var G:Vector3=s.get_meta("go")
		_path(s,G.x,G.z,G.y)
		s.tsp=minf(s.tsp,G.y)
	else: s.tsp=0
	return true
# dopo l'animazione: braccia del portatore e corpo del portato
func late(dt:float)->void:
	for j in jobs:
		if j.ph=="va": continue
		_carry_pose(j,dt)
func _carry_pose(j:Dictionary,dt:float)->void:
	var s:Sol=j.s
	var b:SBody=s.b
	var o:SBody=j.r.b
	if not is_instance_valid(o): return
	var sk:=b.sk
	var T:=g.t
	var k:=smoothstep(0.0,1.0,minf(1,j.w))
	var R:=b.global_transform
	zero(o.sk)
	var hr:=rest(SBody.HIPS)
	if b.gun: b.gun.visible=false
	var stp:=sin(T*(6.4 if j.m=="spalla" else 4.6))
	if j.m=="spalla":
		# piegato in due sulla spalla destra: gambe davanti, busto che pende dietro
		rot(sk,SBody.SPINE,.20*k,0,-.06*k)
		sk.force_update_all_bone_transforms()
		var sh:Vector3=b.sk.global_transform*(_gl(sk,SBody.CHEST)*Vector3(-.16,.40,.02))
		rot(o.sk,SBody.SPINE,1.10,0,0)
		rot(o.sk,SBody.CHEST,.75+.05*stp,0,0)
		rot(o.sk,SBody.NECK,.35)
		rot(o.sk,SBody.HEAD,.25+.10*stp,.2)
		# bacino sulla spalla, ventre in giu', testa dietro la schiena del portatore
		var B:=Basis(R.basis.x,-R.basis.z.normalized(),R.basis.y)
		B=Basis(-R.basis.x.normalized(),(-R.basis.z*.55+R.basis.y*.83).normalized(),Vector3.ZERO)
		B.z=B.x.cross(B.y).normalized()
		var G:=Transform3D(B,sh+R.basis.z*.10+R.basis.y*.13)
		_place(j,o,G*Transform3D(Basis(),-hr),k)
		o.sk.force_update_all_bone_transforms()
		for q in [[SBody.THL,SBody.SHL,SBody.FTL,1.0],[SBody.THR,SBody.SHR,SBody.FTR,-1.0]]:
			var w0:Vector3=o.sk.global_transform.affine_inverse()*(sh+R.basis.z*.30-R.basis.y*(.60+.02*stp)+R.basis.x*(-.04-.08*q[3]))
			limb(o.sk,q[0],q[1],q[2],w0,o.sk.global_transform.basis.inverse()*(R.basis.z))
		for q in [[SBody.UPL,SBody.LOL,SBody.HAL,1.0],[SBody.UPR,SBody.LOR,SBody.HAR,-1.0]]:
			var w0:Vector3=o.sk.global_transform.affine_inverse()*(sh-R.basis.z*(.42+.03*stp)-R.basis.y*(.95)+R.basis.x*(.12*q[3]))
			limb(o.sk,q[0],q[1],q[2],w0,o.sk.global_transform.basis.inverse()*(-R.basis.z))
		# un braccio tiene le gambe, l'altro bilancia
		var I:=sk.global_transform.affine_inverse()
		limb(sk,SBody.UPR,SBody.LOR,SBody.HAR,I*(sh+R.basis.z*.30-R.basis.y*.36+R.basis.x*.02),Vector3(-1,-.5,0),k)
		limb(sk,SBody.UPL,SBody.LOL,SBody.HAL,I*(sh+R.basis.z*.22-R.basis.y*.05+R.basis.x*.10),Vector3(1,-.6,.2),k*(.8 if stp>0 else .7))
	else:
		# cammina all'indietro, chino, con le mani sotto le ascelle: talloni (o moncherini) strisciano
		rot(sk,SBody.SPINE,.42*k)
		rot(sk,SBody.CHEST,.22*k)
		rot(sk,SBody.HEAD,-.30*k)
		sk.force_update_all_bone_transforms()
		var gp:=R.origin+R.basis.z*.46+R.basis.y*(.70+.02*stp)
		var gd:=R.origin+R.basis.z*1.34
		gd.y=g.w.hs(gd.x,gd.z,gd.y+.4)+.13
		var ax:=(gp-gd).normalized() # dal bacino alle spalle
		var bz:=(R.basis.y-ax*ax.dot(R.basis.y)).normalized()
		var B:=Basis(ax.cross(bz).normalized(),ax,bz)
		var ch:=rest(SBody.CHEST)-hr
		rot(o.sk,SBody.SPINE,.10)
		rot(o.sk,SBody.NECK,.40+.06*stp)
		rot(o.sk,SBody.HEAD,.38+.12*stp,.25*sin(T*1.1))
		var G:=Transform3D(B,gp-B*(ch+Vector3(0,.24,0)))
		_place(j,o,G*Transform3D(Basis(),-hr),k)
		o.sk.force_update_all_bone_transforms()
		var hp:=G.origin
		for q in [[SBody.THL,SBody.SHL,SBody.FTL,1.0],[SBody.THR,SBody.SHR,SBody.FTR,-1.0]]:
			var ft:Vector3=hp+R.basis.z*.80+B.x*(.12*q[3]+.02*stp)
			ft.y=g.w.hs(ft.x,ft.z,ft.y+.3)+.10
			limb(o.sk,q[0],q[1],q[2],o.sk.global_transform.affine_inverse()*ft,Vector3(q[3]*.2,0,1))
		for q in [[SBody.UPL,SBody.LOL,SBody.HAL,1.0],[SBody.UPR,SBody.LOR,SBody.HAR,-1.0]]:
			var hd:Vector3=gp+B.x*(.36*q[3])+R.basis.z*(.42+.03*stp)
			hd.y=maxf(g.w.hs(hd.x,hd.z,hd.y+.3)+.05,hd.y-.52)
			limb(o.sk,q[0],q[1],q[2],o.sk.global_transform.affine_inverse()*hd,Vector3(q[3],0,-.4))
		var I:=sk.global_transform.affine_inverse()
		for q in [[SBody.UPL,SBody.LOL,SBody.HAL,-1.0],[SBody.UPR,SBody.LOR,SBody.HAR,1.0]]:
			limb(sk,q[0],q[1],q[2],I*(gp+B.x*(.17*q[3])+B.y*.10),Vector3(-q[3],-.2,-.6),k)
		var lp:Vector2=j.get("lp",Vector2(gd.x,gd.z))
		if lp.distance_to(Vector2(gd.x,gd.z))>.15:
			j.lp=Vector2(gd.x,gd.z)
			_scia(j,gd.x,gd.z,atan2(gd.x-lp.x,gd.z-lp.y))
func _place(j:Dictionary,o:SBody,G:Transform3D,k:float)->void:
	if k>=1: o.global_transform=G;return
	# dal suolo alle braccia: anche la posa si raccorda
	o.global_transform=(j.og as Transform3D).interpolate_with(G,k)
# --- resa ------------------------------------------------------------------------------
const PIETA:={"uk":["Don’t shoot! I give up!","Mercy, mate!","I’m done! I’m done!"],"fr":["Pitié! Je me rends!","Ne tirez pas!","Camarade! Pitié!"],"de":["Kamerad! Nicht schießen!","Ich ergebe mich!","Pardon, Kamerad!"]}
var fatti:=0 # caduti e feriti portati al riparo
var presi:=[0,0] # prigionieri fatti da ciascuna parte
var fucilati:=[0,0]
var ri:=0
var nres:=0 # quanti aspettano con le mani alzate: se nessuno, nessuno deve decidere
func surrender_check(dt:float)->void:
	if g.t<g.zero+4 or g.over or g.sol.is_empty(): return
	# due uomini per passo: ognuno viene guardato circa una volta al secondo
	var L:=[]
	for i in 2:
		ri=(ri+1)%g.sol.size()
		L.append(g.sol[ri])
	for s:Sol in L:
		if s.st in ["resa","pris","evac","wait","lad","climb","out"] or s.fl or s.cmd and s.has_meta("hq") or s.down>0 or s.burn>0 or s.sui>0 or s.has_meta("job") or s.has_meta("mai") or s.spawnt>1e8: continue
		# ci si arrende a chi si vede, non a chi sta oltre la parete
		if g.t-s.vt>3.0: continue
		var foes:=0
		var pals:=0
		var near:=99.0
		for q in g.sol:
			if q.st in ["resa","pris","evac","wait","lad"]: continue
			var d:=absf(q.x-s.x)+absf(q.z-s.z)
			if q.team==s.team: pals+=int(d<11 and q!=s)
			elif d<13:
				foes+=1
				near=minf(near,d)
		var me:=false
		if s.team==1 and g.pl.alive and g.pl.seat==null:
			var d:=Vector2(g.pl.x-s.x,g.pl.z-s.z).length()
			if d<9 and (sin(g.pl.yaw)*(s.x-g.pl.x)+cos(g.pl.yaw)*(s.z-g.pl.z))/maxf(d,.1)>.9 and g.w.los(g.pl.eye(),s.pos()+Vector3(0,1.2,0)):
				foes+=2
				me=true
				near=minf(near,d)
		# rarissimo: i nervi cedono, butta il fucile e corre verso la propria trincea
		if s.brave<.45 and s.supp>1.0 and pals<=2 and s.mg==null and s.cn==null and not s.nogun and randf()<(.06 if s.hp<70 else .028) and flee(s): continue
		if near>10: continue
		# isolato nella trincea perduta, oppure ferito e solo nell'assalto fallito
		var p:=0.0
		if s.team!=g.atk and g.breach and g.left<=8 and pals<=1: p+=.20
		if foes>=2 and pals==0: p+=.12
		if foes>=4 and pals<=1: p+=.10
		if s.team==g.atk and pals==0 and foes>=2: p+=.08
		if s.hp<70: p+=.05
		if s.nogun: p+=.12
		if me and pals==0: p+=.12
		p*=1.25-s.brave
		if p<.02 or g.t<resaT[s.team]: continue
		# non comune: ognuno ci pensa una volta sola, i piu' combattono fino all'ultimo; mai due rese ravvicinate
		if randf()<clampf(p*.7,.02,.20): give_up(s)
		else: s.set_meta("mai",true)
var resaT:=[0.0,0.0] # prima di questo istante nessun altro della fazione si arrende
func flee(s:Sol)->bool:
	var k:int=g.own if s.team==g.atk else g.sup()
	if k==0 or not g.w.tr.has(k) or s.st in ["wait","lad","out"]: return false
	var x:=clampf(s.x+rnd(-9,9),-85,85)
	s.set_meta("verso",Vector2(x,g.w.tc(x,k)))
	s.set_meta("vk",k)
	s.set_meta("rt",0.0)
	if s.has_meta("chg"): s.remove_meta("chg")
	g.drop_gun(s,Vector3(sin(s.yaw),.8,cos(s.yaw))*1.6)
	s.nogun=true
	s.st="fuga"
	s.gar=null
	s.yelT=2.0
	fuggiti[s.team]+=1
	g.snd.play("yell",s.pos()+Vector3(0,1.5,0),.8,1.12,10)
	if g.fx.near(s.pos(),24): g.ui.sub("Uno getta il fucile e scappa")
	return true
var fuggiti:=[0,0]
var arresi:=[0,0]
func fuga(s:Sol,dt:float)->bool:
	if s.st!="fuga": return false
	var D:Vector2=s.get_meta("verso")
	s.aim=false
	s.crouch=false
	s.rush=true
	s.set_meta("rt",float(s.get_meta("rt"))+dt)
	if Vector2(D.x-s.x,D.y-s.z).length()>1.6 and s.get_meta("rt")<70:
		if g.w.in_trench(s.x,s.z)>0 and absf(D.y-s.z)>4: g._go(s,D.x,D.y,4.9) if g.w.node(s.x,s.z)<0 else g._trek(s,D.x,D.y,4.9)
		else: g._go(s,D.x,D.y,5.1)
		# se la parete lo ferma si issa fuori
		if s.stuck>.9: s.vault=1.0;s.stuck=0
		return true
	# al riparo: rannicchiato, poi un altro fucile e si ricomincia
	s.tsp=0
	s.crouch=true
	s.supp=2.0
	s.set_meta("rt",maxf(70.0,float(s.get_meta("rt"))))
	if s.get_meta("rt")>84:
		s.nogun=false
		g._give(s,(g.sc.def if s.team else g.sc.att).gun)
		s.supp=0
		if s.team==g.atk: g._start(s,maxf(0,g.t-g.zero)+rnd(2,8))
		else:
			s.st="hold"
			g._slot(s,int(s.get_meta("vk")))
	return true
func give_up(s:Sol)->void:
	s.st="resa"
	resaT[s.team]=g.t+rnd(90,200)
	arresi[s.team]+=1
	nres=3
	if s.mg!=null: s.mg.gun=null;s.mg=null
	if s.cn!=null: s.cn.gun=null;s.cn=null
	if not s.nogun: g.drop_gun(s,Vector3(sin(s.yaw),.6,cos(s.yaw))*.8);s.nogun=true
	s.nade=0
	s.med=false
	s.gar=null
	s.hd=0.0
	s.set_meta("rt",0.0)
	s.set_meta("knee",false)
	for k in ["gin","chg"]: if s.has_meta(k): s.remove_meta(k)
	s.yelT=2.5
	var k:String=s.b.kit
	g.say(PIETA["de" if k.begins_with("de") else k].pick_random(),s.pos())
	g.snd.play("yell",s.pos()+Vector3(0,1.5,0),.8,1.05,9)
# chi si e' arreso aspetta con le mani alzate; i nemici vicini decidono della sua sorte
func resa(s:Sol,dt:float)->bool:
	if s.st!="resa" and s.st!="pris": return false
	if s.st=="resa": nres=3
	s.tsp=0
	s.crouch=false
	s.aim=false
	s.charge=false
	if s.st=="pris":
		# verso le retrovie di chi lo ha preso
		var D:Vector2=s.get_meta("verso")
		s.set_meta("rt",float(s.get_meta("rt"))+dt)
		# risparmiato: in ginocchio con le mani alzate, finche' qualcuno non lo manda indietro
		if s.get_meta("rt")<s.get_meta("att",40.0): return true
		s.set_meta("knee",false)
		if Vector2(D.x-s.x,D.y-s.z).length()>1.4 and s.get_meta("rt")<130: g._trek(s,D.x,D.y,1.35)
		else:
			g.sol.erase(s)
			s.morto=true
			s.hp=-999
			s.b.queue_free()
		return true
	s.set_meta("rt",float(s.get_meta("rt"))+dt)
	var c:Sol=s.get_meta("chi") if s.has_meta("chi") else null
	if c!=null and (c.hp<=0 or c.down>0): c=null
	if c==null:
		var bd:=14.0
		for q in g.sol:
			if q.team!=s.team and not q.nogun and q.down<=0 and not q.st in ["resa","pris","evac","wait","lad","climb"] and q.mg==null and not q.has_meta("job"):
				var d:=Vector2(q.x-s.x,q.z-s.z).length()
				if d<bd: bd=d;c=q
		if c!=null: s.set_meta("chi",c)
	var f:=Vector2(g.pl.x-s.x,g.pl.z-s.z) if s.team==1 and g.pl.alive and Vector2(g.pl.x-s.x,g.pl.z-s.z).length()<9 else (Vector2(c.x-s.x,c.z-s.z) if c!=null else Vector2(sin(s.yaw),cos(s.yaw)))
	s.want=atan2(f.x,f.y)
	# va incontro a chi puo' risparmiarlo, piano e con le mani bene in vista
	if (c!=null or s.team==1 and f.length()<9 and g.pl.alive) and f.length()>2.4: g._trek(s,s.x+f.x,s.z+f.y,1.25)
	# nessuno lo ha visto per un pezzo: si allontana da solo verso le linee nemiche
	if s.get_meta("rt")>25 and c==null: capture(s,1-s.team)
	return true
# il soldato che lo ha sotto tiro: lo manda indietro o gli spara
func judge(s:Sol,dt:float)->bool:
	if nres<=0: return false
	for q in g.sol:
		if q.st=="resa" and q.team!=s.team and q.has_meta("chi") and q.get_meta("chi")==s:
			var d:=Vector2(q.x-s.x,q.z-s.z).length()
			# se il giocatore e' li' vicino tocca a lui
			if s.team==0 and g.pl.alive and Vector2(g.pl.x-q.x,g.pl.z-q.z).length()<5.5 and q.get_meta("rt")<12:
				s.want=atan2(q.x-s.x,q.z-s.z)
				s.aim=true
				s.tsp=0
				return true
			if d>8.0: continue
			if d>3.4 and float(s.get_meta("gw",0.0))<6.0:
				# lo tiene sotto tiro e aspetta che si avvicini
				s.set_meta("gw",float(s.get_meta("gw",0.0))+dt)
				s.want=atan2(q.x-s.x,q.z-s.z)
				s.aim=true
				s.tsp=0
				return true
			s.want=atan2(q.x-s.x,q.z-s.z)
			s.tsp=0
			s.aim=true
			var w:=float(s.get_meta("gt",0.0))+dt
			s.set_meta("gt",w)
			if w>1.6:
				s.set_meta("gt",0.0)
				s.set_meta("gw",0.0)
				if randf()<.30: shoot_him(s,q)
				else: capture(q,s.team)
			return true
	return false
func shoot_him(s:Sol,q:Sol)->void:
	var o:=Vector3(s.x+sin(s.yaw)*.6,s.y+1.35,s.z+cos(s.yaw)*.6)
	var c:=q.b.bone(SBody.CHEST).origin
	var u:=(c-o).normalized()
	s.fire_t=1.25
	s.cd=2
	g.fx.muzzle(o+u*.3,u)
	g.snd.play(Snd.GUN.get(s.gt,"smle"),o,.86,1,20)
	q.set_meta("cond",true)
	g.hit(q,1,c,u,s,false,1.4)
	if q.hp>0: g.kill(q,u*.3,0,0,1,u*10)
func capture(q:Sol,by:int)->void:
	q.st="pris"
	q.set_meta("rt",0.0)
	q.set_meta("knee",true)
	q.set_meta("att",rnd(28,60))
	if q.has_meta("chi"): q.remove_meta("chi")
	presi[by]+=1
	var x:=clampf(q.x+rnd(-6,6),-85,85)
	var k:=1 if by==0 else -1
	var z:=g.w.tc(x,2 if by==0 else (-3 if g.w.tr.has(-3) else -2))
	q.set_meta("verso",Vector2(x,z))
	if by==0 and g.fx.near(q.pos(),30): g.ui.sub("Risparmiato: resta in ginocchio con le mani alzate")
# mani alzate sopra la testa, in piedi o in ginocchio
func hands_up(s:Sol,dt:float)->void:
	var sk:=s.b.sk
	var T:=g.t+s.seed*9.0
	var kn:bool=s.get_meta("knee",false) and s.sp<.1
	s.hd=move_toward(s.hd,1.0 if kn else 0.0,dt*1.4) if s.hd<=1.0 else 0.0
	var k:=smoothstep(0.0,1.0,s.hd)
	if k>.01:
		sk.set_bone_pose_position(0,rest(0)-Vector3(0,.43*k,0))
		for q in [[SBody.THL,SBody.SHL,SBody.FTL,1.0],[SBody.THR,SBody.SHR,SBody.FTR,-1.0]]:
			sk.force_update_all_bone_transforms()
			limb(sk,q[0],q[1],q[2],Vector3(q[3]*.11,.10,-.38),Vector3(q[3]*.1,-.2,1),k)
	rot(sk,SBody.SPINE,-.04+.05*k)
	rot(sk,SBody.HEAD,-.05+.04*sin(T*1.3),.12*sin(T*.7))
	sk.force_update_all_bone_transforms()
	var ch:=_gl(sk,SBody.CHEST)
	for q in [[SBody.UPL,SBody.LOL,SBody.HAL,1.0],[SBody.UPR,SBody.LOR,SBody.HAR,-1.0]]:
		limb(sk,q[0],q[1],q[2],ch*Vector3(q[3]*(.27+.015*sin(T*7.0+q[3])),.66+.02*sin(T*2.1+q[3]),.09),ch.basis*Vector3(q[3],.0,-.2))
# il giocatore davanti a un nemico che si arrende
func near_pl()->Sol:
	var p:=g.pl
	var b:Sol=null
	var bd:=3.4
	for s in g.sol:
		if s.st=="resa" and s.team==1:
			var d:=Vector2(s.x-p.x,s.z-p.z)
			if d.length()<bd and (sin(p.yaw)*d.x+cos(p.yaw)*d.y)/maxf(d.length(),.1)>.6: bd=d.length();b=s
	return b
# --- comandante al suo posto: rifugio e periscopio ----------------------------------------
func post(s:Sol,dt:float)->bool:
	if not s.has_meta("hq"): return false
	var q:Dictionary=s.get_meta("hq")
	if g._foe(s)[1]<12: return false
	s.set_meta("ht",float(s.get_meta("ht",0.0))-dt)
	if s.get_meta("ht")<0:
		s.set_meta("ht",rnd(14,34))
		s.set_meta("hp",randf()<(.75 if g.t>g.zero-20 else .3))
	var P:Vector3=q.seat if s.get_meta("hp") else q.table+Vector3(-.75,0,-.35*q.s)
	if Vector2(P.x-s.x,P.z-s.z).length()>.35: g._trek(s,P.x,P.z,1.5)
	else:
		s.want=(PI if q.s>0 else 0.0) if s.get_meta("hp") else atan2(q.table.x+.3-s.x,q.table.z-s.z)
		s.up=1.0
	return true
# --- carica alla baionetta -------------------------------------------------------------------
var chT:=0.0
func charge(s:Sol,dt:float)->bool:
	# solo allo scoperto: nelle trincee si avanza piano
	if not s.st in ["adv","storm"] or s.med or s.fl or s.nogun or s.limp or s.arm>0 or s.cmd or not s.gt in ["smle","g98","lebel"]: return false
	if s.has_meta("chg"):
		var f=s.get_meta("chg")
		var left:=float(s.get_meta("chl"))-dt
		s.set_meta("chl",left)
		if left<0 or f is Sol and (f.hp<=0 or f.st in ["resa","pris"]) or f is Player and not f.alive or g.w.in_trench(s.x,s.z)>0:
			s.remove_meta("chg")
			s.cd=rnd(1,2)
			return false
		var d:=Vector2(f.x-s.x,f.z-s.z).length()
		s.charge=true
		s.rush=true
		s.crouch=false
		if d>1.7: g._go(s,f.x,f.z,5.6)
		else:
			s.want=atan2(f.x-s.x,f.z-s.z)
			s.tsp=1.2
			if s.stT<=0:
				s.stT=.50
				s.sv=f
				s.cd=rnd(1.2,2.2)
		return true
	if g.t<chT or s.brave<.3 or s.supp>1.2 or randf()>.22 or g.w.in_trench(s.x,s.z)>0: return false
	var F:=g._foe(s)
	if F[0]==null or F[1]>17 or F[1]<3.4: return false
	var e=F[0]
	if absf(e.y-s.y)>2.4 or not g.w.los(s.pos()+Vector3(0,1.3,0),Vector3(e.x,e.y+1.1,e.z)): return false
	chT=g.t+rnd(.8,2.6)
	s.set_meta("chg",e)
	s.set_meta("chl",4.2)
	s.yelT=2.2
	s.yell=true
	g.snd.play("yell" if randf()<.7 else "warcry",s.pos()+Vector3(0,1.5,0),1.15,rnd(.92,1.06),15)
	return true
# --- assalto -----------------------------------------------------------------------------------
# si corre da una buca all'altra: allo scoperto mai fermi ne' accovacciati, nel cratere si tira il fiato e si spara
static func _conca(w:World,x:float,z:float)->float:
	var c:=w.h(x,z)
	var a:=0.0
	for i in 6: a+=w.h(x+cos(i*TAU/6)*1.5,z+sin(i*TAU/6)*1.5)
	return a/6-c
func riparo(s:Sol,dz:float):
	var w:=g.w
	var hot:=s.supp>.6
	var best=null
	var bs:=-1e9
	for i in 18:
		var a:=rnd(1.5,10) if hot else rnd(8,24)
		if a>dz-7: continue
		var X:=clampf(s.x+rnd(-7,7),-90,90)
		var Z:=s.z-a*g.sg
		var d:=_conca(w,X,Z)
		if d<.30 or w.in_trench(X,Z)>0 or w.wire_at(X,Z)!=null: continue
		var q:=minf(d,.9)*7.0-absf(X-s.x)*.30-(a*.35 if hot else absf(a-14.0)*.12)+randf()
		if q>bs: bs=q;best=Vector2(X,Z)
	return best
func assault(s:Sol,dt:float)->void:
	var w:=g.w
	var sg:float=g.sg
	var fz:=w.tc(s.x,g.tgt)
	var dz:=(s.z-fz)*sg
	var N:=g._foe(s)
	if N[1]<3.2:
		g._melee(s,N[0],N[1])
		return
	if dz<1.55 or dz<14 and w.in_trench(s.x,s.z)>0 and s.y<w.h(s.x,s.z)+.9:
		s.st="storm"
		s.hole=null
		s.cov=0
		return
	var v:=(4.8 if g.atk==0 else 4.3)*(1.0+.06*sin(s.seed*40.0))
	if dz<30:
		s.charge=true
		if not s.yell:
			s.yell=true
			s.yelT=1.7
			g.snd.play("yell",Vector3(s.x,s.y+1.5,s.z),1.0,rnd(.92,1.08),13)
	# dietro la cortina mobile si avanza al suo passo, in piedi; troppo vicino ci si butta nella prima buca
	var cu=g.art.curtain(s.x)
	var held2:bool=cu!=null and s.z<cu+22.0 and dz>24
	if s.hole!=null:
		var d:=Vector2(s.hole.x-s.x,s.hole.y-s.z).length()
		if d>.55:
			s.ht+=dt
			if s.ht>7.5: s.hole=null;s.ht=0
			else: g._go(s,s.hole.x,s.hole.y,v)
			_nade(s,dt,dz,fz)
			return
		if s.cov<=0 and s.ht>=0:
			# arrivato: chi e' coraggioso e non e' sotto tiro non si ferma nemmeno
			s.cov=rnd(2.0,3.8)*(1.3-s.brave) if s.supp>.4 else (0.05 if s.brave>.6 and not held2 else rnd(.6,1.7))
			s.ht=-1.0
		s.cov-=dt
		if held2: s.cov=maxf(s.cov,.3)
		s.crouch=true
		s.tsp=0
		var f=N[0]
		# dal riparo si tiene giu' la testa al mitragliere, cosi' gli altri possono correre
		if s.seed<.7:
			var bm:=130.0
			for m in g.mgs:
				if m.gun!=null and m.gun.team!=s.team:
					var dm:=Vector2(m.gx-s.x,m.gz-s.z).length()+absf(m.gx-s.x)*.5
					if dm<bm: bm=dm;f=m.gun
		if f!=null:
			g._face(s,f)
			if N[1]<190 and s.supp<=1.0:
				s.aim=true
				if s.cd<0:
					s.cd=rnd(1.5,2.8)
					if w.los(Vector3(s.x,s.y+1.1,s.z),Vector3(f.x,f.y+1.5,f.z)): g.shoot(s,Vector3(f.x,f.y+1.5,f.z),.0062)
		if s.cov>0: return
		s.hole=null
		s.ht=0
		s.cov=0
		s.crouch=false
		s.set_meta("bz",s.z-6.0*sg)
	# prossimo balzo
	s.cov=0
	if dz>16 and (float(s.get_meta("bz",1e9*sg))-s.z)*sg>=0 or s.supp>.8 and dz>10:
		var h2=riparo(s,dz)
		if h2!=null:
			s.hole=h2
			s.ht=0
		else: s.set_meta("bz",s.z-(3.0 if s.supp>.6 else 5.0)*sg)
	if held2 and s.hole==null: v=1.5
	s.th-=dt
	if s.th<0 and dz>8:
		s.th=rnd(.5,.9)
		if s.brave>.10 and [s.z-1*sg,s.z-4*sg,s.z-7*sg].any(func(zz):return w.wire_at(s.lane,zz)!=null):
			for k in range(1,22):
				var done:=false
				for q in [1,-1]:
					var xx:=clampf(s.lane+q*k*1.4,-88,88)
					if not done and not [-1,-4,-7,-10].any(func(o):return w.wire_at(xx,s.z+o*sg)!=null):
						s.lane=xx
						done=true
				if done: break
	if w.wire_at(s.x,s.z)!=null:
		v*=.30
		if randf()<dt*.5: g.snd.play("grunt",s.pos()+Vector3(0,1,0),.5)
	_nade(s,dt,dz,fz)
	if s.thr<=0 and s.hole==null:
		var ax:=signf(s.lane-s.x)*minf(1,absf(s.lane-s.x)*.3) if absf(s.lane-s.x)>.4 else 0.0
		g._go(s,s.x+ax*2.2,s.z-2*sg,v)
func _nade(s:Sol,dt:float,dz:float,fz:float)->void:
	if dz<26 and dz>9 and s.nade>0 and s.thr<=0 and randf()<dt*.35:
		s.nade-=1
		s.rel=false
		s.tg=Vector2(s.x+rnd(-2,2),fz+rnd(-1,1))
		s.thr=.01
		s.want=PI if g.sg>0 else 0.0
# --- colpito a una gamba: in ginocchio, ma non ha finito
func gin(s:Sol,dt:float)->bool:
	if not s.has_meta("gin"): return false
	var T:=float(s.get_meta("gin"))-dt
	s.set_meta("gin",T)
	if T<0:
		s.remove_meta("gin")
		s.limp=true
		return false
	var F:=g._foe(s)
	s.tsp=0
	s.crouch=true
	s.aim=false
	var f=F[0]
	if f==null: return true
	g._face(s,f)
	var d:=Vector2(f.x-s.x,f.z-s.z).length()
	if d<2.1:
		if s.cd<0 and s.stT<=0:
			s.cd=rnd(.9,1.6)
			s.stT=.62
			s.sv=f
			s.yelT=.8
	elif d<6: g._go(s,f.x,f.z,.85)
	elif d<18 and not s.nogun:
		s.aim=true
		if s.cd<0 and g.w.los(s.pos()+Vector3(0,1,0),Vector3(f.x,f.y+1.0,f.z)):
			s.cd=rnd(1.8,3.0)
			g.shoot(s,Vector3(f.x,g._aimh(f),f.z),.06)
	return true
# --- pistola: impugnata con una mano sola, braccio teso; se non serve resta nella fondina
const PST:=["webley","luger","ruby"]
func pistol(s:Sol)->void:
	var b:=s.b
	var sk:=b.sk
	var T:=g.t+s.seed*9.0
	var on:bool=(s.aim or s.fire_t>0) and not s.nogun
	var ch:=_gl(sk,SBody.CHEST)
	var st:=sin(T*6.0)*minf(1,s.sp*.6)
	var up:=float(s.get_meta("pa",0.0))
	up=move_toward(up,1.0 if on else 0.0,.09)
	s.set_meta("pa",up)
	var k:=smoothstep(0.0,1.0,up)
	var rec:=smoothstep(1.02,1.25,s.fire_t)
	# dove guarda la canna: verso il nemico, in alto o in basso secondo il terreno
	var el:=float(s.get_meta("pe",0.0))
	if on:
		var tp:=float(s.get_meta("pet",0.0))-.016
		if tp<=0:
			tp=.3
			var F:=g._foe(s)
			var e:=0.0
			if F[0]!=null:
				var dd:=maxf(1.0,Vector2(F[0].x-s.x,F[0].z-s.z).length())
				e=clampf(atan2(g._aimh(F[0])-(s.y+(1.0 if s.crouch else 1.4)),dd),-.55,.60)
			s.set_meta("pg",e)
		s.set_meta("pet",tp)
		el=lerpf(el,float(s.get_meta("pg",0.0)),.12)
		s.set_meta("pe",el)
	var aimd:=Vector3(0,sin(el),cos(el))
	if k>.01:
		# il busto si raddrizza e la testa guarda lungo il braccio, anche rannicchiato
		var by:=ch.basis.y.normalized()
		var lean:=maxf(0.0,atan2(by.z,by.y)-.26)*k
		if lean>0:
			var c0:=ch.basis.orthonormalized()
			_setg(sk,SBody.SPINE,Basis(Vector3.RIGHT,-lean*.5)*_gl(sk,SBody.SPINE).basis.orthonormalized())
			sk.force_update_all_bone_transforms()
			_setg(sk,SBody.CHEST,Basis(Vector3.RIGHT,-lean)*c0)
			sk.force_update_all_bone_transforms()
			_setg(sk,SBody.NECK,_gl(sk,SBody.CHEST).basis.orthonormalized())
		sk.force_update_all_bone_transforms()
		_setg(sk,SBody.HEAD,Basis(_gl(sk,SBody.HEAD).basis.get_rotation_quaternion().slerp(Quaternion(Vector3.RIGHT,-el*.8),k*.9)))
		sk.force_update_all_bone_transforms()
		ch=_gl(sk,SBody.CHEST)
	# la terra davanti: se la parete e' vicina il braccio si piega, non la attraversa
	var spalla:=_gl(sk,SBody.UPR).origin
	var stende:=.50
	if k>.01:
		var gt3:=sk.global_transform
		for q in 6:
			var d:=.25+q*.11
			var p:=gt3*(spalla+aimd*d)
			if g.w.clr(p.x,p.z,p.y)<.10:
				stende=clampf(d-.22,.16,.50)
				break
		stende=lerpf(float(s.get_meta("ps",.5)),stende,.2)
		s.set_meta("ps",stende)
	# il ferito che sta medicando
	var cu:bool=s.med and s.pat!=null and s.crouch and s.tsp<=.05 and is_instance_valid(s.pat.b)
	for q in [[SBody.UPL,SBody.LOL,SBody.HAL,1.0],[SBody.UPR,SBody.LOR,SBody.HAR,-1.0]]:
		var x:float=q[3]
		var t:=ch.origin+Vector3(x*.27,-.38,.06+.17*st*x)
		var pole:=Vector3(x*.5,0,-1)
		if cu:
			var c:Vector3=sk.global_transform.affine_inverse()*(s.pat.b.bone(SBody.CHEST).origin+Vector3(0,.12,0))
			t=c+Vector3(x*(.09+.02*sin(T*5.0+x)),.03*sin(T*6.3+x*2.0),0)
			pole=Vector3(x,-.2,-.3)
		elif x<0:
			# braccio teso dalla spalla all'altezza degli occhi, polso in linea con la canna
			var a:=spalla+aimd*(stende-.06*rec)+Vector3(.05,.07+.05*rec+.10*(.5-stende),0)
			t=t.lerp(a,k)
			pole=pole.lerp(Vector3(-.75,-1,-.1),k)
		elif k>.01 and s.crouch and s.sp<.3:
			# l'altra mano poggia sul ginocchio e tiene fermo il corpo
			var kn:=_gl(sk,SBody.SHL).origin+Vector3(.01,.075,.03)
			t=t.lerp(kn,k)
			pole=pole.lerp(Vector3(1,.1,-.4),k)
		limb(sk,q[0],q[1],q[2],t,pole)
	if b.gun==null: return
	b.gun.visible=k>.25 and not cu
	if not b.gun.visible: return
	var H:=sk.global_transform*_gl(sk,SBody.HAR)
	var fw:=(sk.global_transform.basis.z).normalized()
	var dir:=(sk.global_transform.basis.orthonormalized()*aimd+Vector3(0,.22*rec-.5*(1-k),0)).normalized()
	var hd:Vector3=H.origin+dir*.058+dir.cross(sk.global_transform.basis.x.normalized())*.028
	b.gun.global_transform=Transform3D(Basis.looking_at(dir,Vector3.UP),hd)
# --- infermiere fisso al posto di medicazione
func nurse(s:Sol,dt:float)->bool:
	if not s.has_meta("inf"): return false
	var P:Vector3=s.get_meta("inf")
	var F:=g._foe(s)
	if F[1]<5.5 and s.st!="resa" and not s.has_meta("mai"):
		if randf()<.30 and g.t>resaT[s.team]: give_up(s);s.remove_meta("inf");return false
		s.set_meta("mai",true)
	if F[1]<5.5:
		# disarmato e senza scampo: si rannicchia accanto ai suoi feriti
		s.crouch=true
		s.tsp=0
		s.supp=2.0
		return true
	s.st="hold"
	s.aim=false
	if Vector2(P.x-s.x,P.z-s.z).length()>.6: g._trek(s,P.x,P.z,1.4)
	elif s.team==0 and g.pl.alive and Vector2(g.pl.x-s.x,g.pl.z-s.z).length()<4: s.want=atan2(g.pl.x-s.x,g.pl.z-s.z)
	return true
func nurses()->void:
	for r in g.w.rooms:
		if r.t!="infermeria": continue
		var tm:=0 if int(r.k)>0 else 1
		var p:=Vector3(r.x+.55,0,r.z+.25*r.s)
		var s:=g._mk(tm,p.x,p.z,PI if r.s>0 else 0.0)
		s.y=r.f
		s.st="hold"
		s.ln=int(r.k)
		s.slot=r.x
		g.fer.medic(s)
		s.set_meta("inf",p)
