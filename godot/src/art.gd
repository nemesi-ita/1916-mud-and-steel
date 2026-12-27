class_name Art
# Artiglieria simulata: batterie con missioni, osservatori che devono vedere, aggiustamento, dispersione, colpi inesplosi
const GUN={"field":{"p":.72,"ang":.33,"warn":.35,"sl":15.0,"sw":4.0,"rof":4.5,"shr":.55},"how":{"p":1.05,"ang":.85,"warn":2.0,"sl":11.0,"sw":5.0,"rof":8.0,"shr":.12},"heavy":{"p":1.55,"ang":.95,"warn":2.4,"sl":17.0,"sw":7.0,"rof":15.0,"shr":0.0},"mortar":{"p":1.25,"ang":1.25,"warn":1.6,"sl":6.0,"sw":5.0,"rof":11.0,"shr":0.0}}
const SFUMO:=preload("res://shaders/scia_fumo.gdshader")
const SSCIA:=preload("res://shaders/scia.gdshader")
var g:Game
var bat:Array=[]
var sh:Array=[]
var mis:Array=[]
var sos:=-1.0
var sosT:=0.0
var obsT:=6.0
var creep:=0.0
var dud:Array
var coda:Array=[] # colpi della batteria in volo, con la durata vera della traiettoria
static func rnd(a:float,b:float)->float:
	return a+randf()*(b-a)
func _init(game:Game)->void:
	g=game
	var id:String=g.sc.id
	dud=[.30 if id=="somme_uk" else .14,.12]
	if g.rov: dud.reverse()
	creep=g.sc.field.get("creep",0.0)
	for e in [[0,"field",4],[0,"how",2],[0,"heavy",2 if id.begins_with("verdun") else 1],[0,"mortar",1],[1,"field",4 if id=="somme_uk" else 3],[1,"how",2],[1,"heavy",1]]:
		for i in e[2]:
			var b:Dictionary=GUN[e[1]].duplicate()
			b.side=1-e[0] if g.rov else e[0]
			b.k=e[1]
			b.brg=rnd(-.35,.35)
			b.cd=rnd(0,b.rof)
			b.busy=false
			bat.append(b)
func reset()->void:
	mis.clear()
	sos=-1
	sosT=rnd(4,12)
	for b in bat:
		b.busy=false
		b.cd=rnd(0,b.rof)
func curtain(x:float): # posizione della cortina mobile, o null
	var t:=g.t-g.zero
	if creep<=0 or t<=-4 or g.atk!=0 or g.tgt!=-1:
		return null
	return maxf(g.w.line(x,1)-62-creep*maxf(0,t),g.w.line(x,-1)-96)
# il comando sta in contropendenza, nascosto agli osservatori: raramente un colpo gli cade vicino
func _scansa(side:int,ax:float,az:float)->float:
	for q in g.w.hq:
		if q.tm!=side and Vector2(ax-q.x,az-q.z-6.0*q.s).length()<15.0 and randf()<.92: ax=clampf(ax+(22.0 if ax>q.x else -22.0),-97,97)
	return ax
func fire(b:Dictionary,x:float,z:float,k:=1.0,sh1:=-1)->void:
	var s:=1.0 if b.side else -1.0
	var L:float=randfn(0,1)*b.sl*k
	var Q:float=randfn(0,1)*b.sw*k
	var dx:=sin(b.brg)
	var dz:=s*cos(b.brg)
	var ax:=x+dx*L+dz*Q
	var az:=z+dz*L-dx*Q
	var w:=g.w
	if k>0: ax=_scansa(b.side,ax,az)
	var V:=Vector3(dx*cos(b.ang),-sin(b.ang),dz*cos(b.ang))
	var y0:=w.h(ax,az)
	var P:=Vector3(ax,y0,az)
	var t:=70.0
	while t>-14:
		var q:=Vector3(ax,y0,az)-V*t
		if w.clr(q.x,q.z,q.y)<0:
			P=q
			break
		else:
			t-=1.0
	var o:={"b":b,"p":P,"V":V,"t":b.warn+.12,"shr":randf()<b.shr*(.6 if g.sc.ground.wet>.7 else 1.0),"dud":randf()<dud[b.side],"s":false}
	if sh1>=0:
		o.shr=sh1==1
	if o.shr:
		var bk:=rnd(24,42)
		var q:=Vector3(ax,y0,az)-V*bk
		q.y=maxf(w.h(q.x,q.z)+4,y0-V.y*bk*.55+rnd(-1.5,2.5))
		o.p=q
		o.dud=randf()<.06
	sh.append(o)
	# il colpo parte prima dalle retrovie, poi passa sopra la testa e infine si sente arrivare
	if randf()<.55:
		g.snd.play("gunf" if randf()<.75 else "gunfar",g.cam.global_position+Vector3(g.rnd(-120,120),8,-s*g.rnd(190,280)),.8,1.12 if b.k=="field" else .86,95)
	var pd:=Vector2(P.x-g.cam.global_position.x,P.z-g.cam.global_position.z).length()
	if b.k!="field" and pd>55 and randf()<.6:
		g.snd.play("over",g.cam.global_position+Vector3(g.rnd(-30,30),45,-s*20),.62,.84 if b.k=="heavy" else 1.08,34)
	elif pd<130:
		g.snd.incoming(P-V*16+Vector3(0,4,0),clampf(b.p*.72,.55,.95),g.rnd(.93,1.08),b.warn+.12,{"field":"inca","how":"incb","heavy":"incc","mortar":"incm"}[b.k])
func ready(side:int,f:Callable=Callable())->Array:
	return bat.filter(func(b):return b.side==side and b.cd<=0 and not b.busy and (f.is_null() or f.call(b)))
func _coda(dt:float)->void:
	for e in coda.duplicate():
		e.t-=dt
		if e.t<=e.b.warn+.12:
			coda.erase(e)
			var n:=sh.size()
			fire(e.b,clampf(e.x,-1100,1100),clampf(e.z,-1100,1100),0.0,e.shr)
			if sh.size()>n:
				e.sh=sh[-1]
				sh[-1].ob=e.get("ob")
				sh[-1].cb=e.get("cb")
				if not e.has("m"): sh[-1].dud=sh[-1].dud and randf()<.4
# --- proietti visibili negli ultimi istanti: una macchia scura velocissima. La scia di fumo la lascia solo la spoletta a tempo,
# che brucia polvere per tutto il volo; gli altri smuovono appena l'aria umida
const VEL:={"field":290.0,"how":235.0,"heavy":245.0,"mortar":115.0}
var sci:Array=[]
var fumi:Array=[]
func _fumo(s:Dictionary)->Variant:
	if fumi.size()>13: return null
	var m:=MeshInstance3D.new()
	var q:=QuadMesh.new()
	q.size=Vector2(1,1)
	m.mesh=q
	var mt:=ShaderMaterial.new()
	mt.shader=SFUMO
	mt.set_shader_parameter("sd",randf()*40.0)
	var c:=Color(g.sc.look.fog).srgb_to_linear()*float(g.sc.look.bg)
	# spoletta a tempo: fumo grigio della polvere che brucia; percussione: solo aria smossa e umidita' che condensa
	var tm:bool=s.shr
	var wet:float=g.sc.ground.wet
	var cc:=c*.42 if tm else c*1.25
	mt.set_shader_parameter("col",Vector3(cc.r,cc.g,cc.b))
	m.material_override=mt
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb=AABB(Vector3(-140,-140,-140),Vector3(280,280,280))
	g.add_child(m)
	var e:={"m":m,"s":s,"p":s.p,"V":s.V,"v":float(VEL.get(s.b.k,240.0)),"t":0.0,"T":2.6 if tm else 1.3,"L":0.0,"w":.20 if tm else .16,"a":.62 if tm else .20+.16*wet}
	fumi.append(e)
	return e
func _scie(dt:float)->void:
	var c:=g.cam.global_position
	var n:=0
	for s in sh:
		if s.t>1.0 or s.t<=0 or s.dud and s.t<.02: continue
		var V:Vector3=s.V
		var v:float=VEL.get(s.b.k,240.0)
		var p:Vector3=s.p-V*v*s.t
		if p.distance_to(c)>330: continue
		if n>=sci.size():
			if n>=10: break
			var m:=MeshInstance3D.new()
			var q:=QuadMesh.new()
			q.size=Vector2(1,1)
			m.mesh=q
			var mt:=ShaderMaterial.new()
			mt.shader=SSCIA
			m.material_override=mt
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.custom_aabb=AABB(Vector3(-40,-40,-40),Vector3(80,80,80))
			g.add_child(m)
			sci.append(m)
		var m:MeshInstance3D=sci[n]
		n+=1
		m.visible=true
		m.global_position=p
		# lunga quanto la strada fatta in un sessantesimo di secondo: come la vede l'occhio
		m.material_override.set_shader_parameter("dir",V*v*.020)
		m.material_override.set_shader_parameter("wd",{"field":.042,"how":.080,"heavy":.080,"mortar":.115}.get(s.b.k,.06))
		if not s.has("sm"): s.sm=_fumo(s)
		if s.sm!=null: s.sm.p=p
	# le scie restano nell'aria un paio di secondi, si allargano e svaniscono
	for e in fumi.duplicate():
		var alive:bool=sh.has(e.s)
		if not alive: e.t+=dt
		var k:float=1.0-e.t/e.T
		if k<=0:
			e.m.queue_free()
			fumi.erase(e)
			continue
		if alive: e.L=minf(e.L+e.v*dt,e.v*.42)
		e.m.global_position=e.p
		var mt:ShaderMaterial=e.m.material_override
		mt.set_shader_parameter("dir",e.V*maxf(e.L,.5))
		mt.set_shader_parameter("wd",e.w*(1.0+1.6*(1.0-k)))
		mt.set_shader_parameter("al",e.a*k)
	for i in range(n,sci.size()): sci[i].visible=false
func update(dt:float)->void:
	_coda(dt)
	_scie(dt)
	var after:=g.t-g.zero
	var w:=g.w
	for b in bat:
		b.cd-=dt
	var A:=g.atk
	var D:=1-A
	var sg:=g.sg
	var tg:=g.tgt
	if after<(0 if A==0 else -3):
		# la preparazione contro una trincea occupata dal giocatore e' breve e concentrata
		if after<-15 and (A==1 or g.camp and g.tgt!=-1):
			return _land(dt)
		var hur:=2.1 if after>-9 else 1.0
		if A==1:
			hur*=.7
		for b in ready(A):
			b.cd=b.rof/hur*rnd(.75,1.35)
			var x:=rnd(-92,92)
			var tb:=w.blocks.filter(func(q):return q.k==tg) if b.k!="field" else []
			if not tb.is_empty() and randf()<.34:
				var q:Dictionary=tb.pick_random()
				fire(b,q.x,q.bb.get_center().z,.32)
				continue
			if b.k!="field" and randf()<.30:
				# colpi d'infilata sulla linea stessa
				fire(b,x,w.tc(x,tg),.35)
				continue
			fire(b,x,w.line(x,tg)+sg*(rnd(14,30) if b.k=="field" and randf()<.45 else (rnd(-34,-20) if randf()<.3 else rnd(-6,5))),1.1)
	else:
		var lift:=floorf(after/50)
		for b in ready(A,func(b):return b.k!="mortar"):
			b.cd=b.rof*rnd(1.3,2.6)
			var x:=rnd(-90,90)
			var c=curtain(x)
			if c!=null and b.k!="heavy":
				fire(b,x,c-rnd(0,8),.55)
			else:
				fire(b,x,w.line(x,tg)-sg*(66+minf(lift,2)*28+rnd(0,40)))
	var nm:=g.sol.filter(func(s):return s.team==A and s.st=="adv" and g.out(s))
	var obs:=g.sol.filter(func(s):return s.team==D and s.up>0 and s.down<=0)
	if after>0 and sos<0 and nm.size()>=4 and not obs.is_empty():
		sosT-=dt
		if sosT<0:
			var o=obs.pick_random()
			g.flare(Vector3(o.x,o.y+1.8,o.z-1))
			sos=rnd(13,27)
	if sos>=0:
		sos-=dt
		if sos<0:
			sosT=rnd(50,85)
			mis.append({"k":"sos","t":0.0,"x":rnd(-55,55),"w":75.0,"d":rnd(26,clampf(absf(w.line(0,g.own)-w.line(0,tg))-10,34,95)),"end":rnd(38,60),"done":false})
	obsT-=dt
	if after>0 and obsT<0:
		obsT=rnd(13,27)
		if not obs.is_empty() and not mis.any(func(m):return m.k=="obs"):
			var o=obs.pick_random()
			var P:=[]
			for s in nm:
				P.append(Vector3(s.x,s.y,s.z))
			var p:=g.pl
			if A==0 and p.alive and g.out(p):
				P.append(Vector3(p.x,p.y,p.z))
			var best=null
			var bn:=1
			for q in P:
				var n:=0
				for e in P:
					if Vector2(e.x-q.x,e.z-q.z).length()<13:
						n+=1
				if n>bn and absf(q.z-w.tc(q.x,tg))>32 and w.los(Vector3(o.x,o.y+1.6,o.z),q+Vector3(0,1.2,0)):
					bn=n
					best=q
			var R:=ready(D,func(b):return b.k!="heavy")
			if best!=null and not R.is_empty():
				var a:=randf()*6.28
				var e:=rnd(22,48)
				R[0].busy=true
				mis.append({"k":"obs","t":0.0,"b":R[0],"o":o,"x":best.x,"z":best.z,"ex":cos(a)*e,"ez":sin(a)*e,"n":0,"cd":rnd(3,7),"done":false})
	for m in mis:
		m.t+=dt
		if m.k=="cmd":
			# tiro chiesto da un comandante: un primo colpo di aggiustamento, poi la batteria
			# il colpo parte prima di arrivare: il volo si vede dalla telecamera sul pezzo
			var vol:float=Cmd.VOLO[m.ty]
			if m.t<m.dl-vol:
				continue
			m.cd-=dt
			if m.cd<=0:
				var bt=g.cm.batt[m.side]
				if bt.shells[m.ty]<=0:
					m.done=true
					continue
				if not (m.side==0 and g.ui.ammo): bt.shells[m.ty]-=1
				var q:Dictionary=m.q
				var b:Dictionary=GUN[q.k].duplicate()
				b.side=m.side
				b.k=q.k
				b.brg=rnd(-.2,.2)
				# tiro osservato: il primo colpo serve ad aggiustare, gli altri cadono dove e' stato chiesto
				var ag:=1.0 if m.n==q.c else .30
				b.sl*=.30*ag
				b.sw*=.45*ag
				var s1:=1.0 if m.side else -1.0
				var L1:float=randfn(0,1)*b.sl*.8
				var Q1:float=randfn(0,1)*b.sw*.8
				var px:float=m.x+rnd(-q.w,q.w)+sin(b.brg)*L1+s1*cos(b.brg)*Q1
				var pz:float=m.z+rnd(-q.r,q.r)+s1*cos(b.brg)*L1-sin(b.brg)*Q1
				coda.append({"t":vol,"b":b,"x":px if m.side==0 else _scansa(m.side,px,pz),"z":pz,"shr":q.shr,"n":m.ty,"m":m})
				if m.side==0 and g.spe!=null: g.spe.sparato(coda[-1],q.c-m.n)
				m.cd=(2.6 if m.n==q.c else q.gap*rnd(.6,1.4))
				m.n-=1
				if m.n<=0:
					m.done=true
		elif m.k=="sos":
			if m.t>m.end:
				m.done=true
				continue
			for b in ready(D):
				b.cd=b.rof*rnd(.85,1.35)
				var x:float=m.x+rnd(-m.w,m.w)
				if absf(x)<100:
					fire(b,x,w.line(x,tg)+sg*m.d)
		else:
			m.cd-=dt
			if m.cd>=0:
				continue
			var b:Dictionary=m.b
			var lost:bool=m.o.hp<=0
			if m.n<3:
				fire(b,m.x+m.ex,m.z+m.ez,.5)
				m.n+=1
				m.cd=rnd(6,9)
				if lost:
					if randf()<.6:
						m.done=true
						b.busy=false
						b.cd=rnd(5,12)
				else:
					pass
			else:
				if m.n<3+(9 if b.k=="field" else 6):
					m.n+=1
					fire(b,m.x+m.ex,m.z+m.ez,.85)
					m.cd=rnd(.9,2.2) if b.k=="field" else rnd(2.2,4)
				else:
					m.done=true
					b.busy=false
					b.cd=b.rof*2
			if not lost and m.n<=3:
				m.ex*=rnd(.15,.55)
				m.ez*=rnd(.15,.55)
	mis=mis.filter(func(m):return not m.done)
	_land(dt)
func _land(dt:float)->void:
	var keep:=[]
	for s in sh:
		s.t-=dt
		if s.t>0:
			keep.append(s)
			continue
		if s.get("cb")!=null:
			if is_instance_valid(s.cb):
				if s.dud: g.dud(s)
				else: s.cb.vicino(s.p,s.b.p)
			continue
		if s.get("ob")!=null: s.ob.observed(s.p.x,s.p.z)
		if absf(s.p.x)>98 or absf(s.p.z)>198:
			g.snd.play("bmb_f",s.p,1.2,1,60)
			continue
		if s.dud:
			g.dud(s)
		elif s.shr:
			g.airburst(s)
		else:
			g.boom(s.p.x,s.p.z,s.b.p)
	sh=keep
