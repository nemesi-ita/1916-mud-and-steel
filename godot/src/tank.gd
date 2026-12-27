class_name Tank extends Node3D
# Carro armato: appoggio dei cingoli sul terreno, armi con il loro arco di tiro, danni, equipaggio, guida del giocatore
# mezzo di ogni fazione. Nessuno dei tre porto' in battaglia un lanciafiamme: hanno cannone e mitragliatrici
const KIND:={"uk":"mk1","fr":"ca1","deP":"a7v","deS":"a7v"}
var g:Game
var team:=0
var kind:=""
var D:Dictionary
var hp:=3.0
var x:=0.0
var z:=0.0
var y:=0.0
var yaw:=0.0
var pit:=0.0
var rol:=0.0
var v:=0.0
var vt:=0.0 # sterzata
var dead:=false
var burn:=0.0
var stuck:=0.0
var broke:=false # guasto meccanico: fermo, ma spara ancora
var trk:=true # cingoli interi
var drv=null # giocatore alla guida
var lane:=0.0
var state:="wait" # wait, go, hold
var holdT:=0.0
var inv:=Transform3D()
var body:AnimatableBody3D
var eng:AudioStreamPlayer3D
var clk:AudioStreamPlayer3D
var mm:MultiMesh
var path:Array=[] # per cingolo: [punti, lunghezze cumulate, x, larghezza]
var roll:=[0.0,0.0]
var nshoe:=0
var kids:Array[GeometryInstance3D]=[]
var smT:=0.0
var tgT:=0.0
var crT:=0.0
var foe=null # ultimo bersaglio del cannone
var sel:=0 # arma scelta dal giocatore
var shake:=0.0
static func rnd(a:float,b:float)->float:
	return a+randf()*(b-a)
func setup(game:Game,tm:int,k:String,px:float,pz:float,yw:float)->void:
	g=game
	team=tm
	kind=k
	D=Forge.tank(k,g.sc)
	D.hp*=1.35
	hp=D.hp
	x=px
	z=pz
	lane=px
	yaw=yw
	add_child(D.root)
	for q in D.root.find_children("*","GeometryInstance3D",true,false):
		kids.append(q)
	for w in D.guns:
		w.cd=rnd(1,4)
		w.b=0
		w.t=0.0
		w.q=null
		w.yaw=w.c
		w.pit=0.0
		w.th=rnd(0,.8)
		w.kick=0.0
		w.z0=w.n.position
	_tracks()
	body=AnimatableBody3D.new()
	body.collision_layer=1
	body.collision_mask=0
	body.sync_to_physics=false
	for b:AABB in D.box:
		var cs:=CollisionShape3D.new()
		var s:=BoxShape3D.new()
		s.size=b.size
		cs.shape=s
		cs.position=b.get_center()
		body.add_child(cs)
	add_child(body)
	eng=_loop("eng",9.0)
	clk=_loop("trk",7.0)
	_support(1.0,true)
func _loop(n:String,u:float)->AudioStreamPlayer3D:
	var a:=AudioStreamPlayer3D.new()
	a.stream=g.snd.lib[n][0]
	a.bus="Mondo"
	a.unit_size=u
	a.max_db=3
	a.max_distance=260
	a.volume_db=-60
	a.position=Vector3(0,1.2,-.5)
	add_child(a)
	a.play(randf()*3)
	return a
# pattini: ognuno percorre il profilo del cingolo
func _tracks()->void:
	var f:=Forge.new()
	f.col=Color(.075,.072,.066,0)
	var w:float=D.tracks[0][2]
	f.box(Vector3(0,.012,0),Vector3(w,.030,.165))
	f.box(Vector3(0,.034,.055),Vector3(w,.030,.030))
	f.rivets(Vector3(-w*.42,.028,-.04),Vector3(w*.42,.028,-.04),w*.28,Vector3.UP,.014)
	for t in D.tracks:
		var P:PackedVector2Array=t[0]
		var C:=[0.0]
		for i in P.size():
			C.append(C[i]+P[i].distance_to(P[(i+1)%P.size()]))
		path.append([P,C,t[1]])
	nshoe=int(path[0][1][-1]/.185)
	mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=f.done(D.mat)
	mm.instance_count=nshoe*2
	var mi:=MultiMeshInstance3D.new()
	mi.multimesh=mm
	D.root.add_child(mi)
	kids.append(mi)
	_shoes(0)
	_shoes(1)
func _shoes(k:int)->void:
	var P:PackedVector2Array=path[k][0]
	var C:Array=path[k][1]
	var L:float=C[-1]
	var px:float=path[k][2]
	var seg:=0
	var o:=fposmod(roll[k],L/nshoe)
	for i in nshoe:
		var s:=o+i*L/nshoe
		while seg<P.size()-1 and s>C[seg+1]:
			seg+=1
		var a:=P[seg]
		var b:=P[(seg+1)%P.size()]
		var u:float=(s-C[seg])/maxf(.001,C[seg+1]-C[seg])
		var q:=a.lerp(b,u)
		var d:=(b-a).normalized()
		# normale verso l'esterno del nastro
		var n:=Vector3(0,-d.x,d.y)
		var fw:=Vector3(0,d.y,d.x)
		mm.set_instance_transform(k*nshoe+i,Transform3D(Basis(n.cross(fw),n,fw),Vector3(px,q.y,q.x)))
# piano su cui poggia un corpo rigido: spigolo dell'inviluppo superiore del terreno sotto i cingoli
func _line(sx:float)->Vector2:
	var S:=sin(yaw)
	var C:=cos(yaw)
	var P:PackedVector2Array=path[0][0]
	var F:=PackedVector2Array()
	var zf:float=D.zf
	var zr:float=D.zr
	var n:=int((zf-zr)/.42)
	for i in n+1:
		var s:=lerpf(zr,zf,float(i)/n)
		F.append(Vector2(s,g.w.h(x+C*sx+S*s,z-S*sx+C*s)-_bottom(P,s)))
	var best:=-1e9
	var sl:=0.0
	for i in n+1:
		if F[i].x>=0:
			break
		for j in range(n,i,-1):
			if F[j].x<=0:
				break
			var k:=(F[j].y-F[i].y)/(F[j].x-F[i].x)
			var y0:=F[i].y-k*F[i].x
			if y0>best:
				best=y0
				sl=k
	return Vector2(best,sl)
var bot:={}
var ndyn:=[]
var nx:=1e6
var nzz:=1e6
func _bottom(P:PackedVector2Array,s:float)->float:
	var k:=roundi(s*50)
	if bot.has(k):
		return bot[k]
	var m:=9.0
	for i in P.size():
		var a:=P[i]
		var b:=P[(i+1)%P.size()]
		if (a.x-s)*(b.x-s)<=0 and absf(a.x-b.x)>.001:
			m=minf(m,lerpf(a.y,b.y,(s-a.x)/(b.x-a.x)))
	bot[k]=m if m<9 else 1.0
	return bot[k]
func _support(k:float,now:=false)->void:
	var hw:float=D.tracks[0][1]
	var L:=_line(hw)
	var R:=_line(-hw)
	var ty:=(L.x+R.x)*.5-.05
	var tp:=clampf(-atan((L.y+R.y)*.5),-.62,.62)
	var tr:=clampf(atan((L.x-R.x)/(hw*2)),-.45,.45)
	if now:
		y=ty
		pit=tp
		rol=tr
	else:
		# sale piano, ricade di peso
		y=lerpf(y,ty,minf(1,k*(3.5 if ty>y else 6.0)))
		pit=lerp_angle(pit,tp,minf(1,k*2.6))
		rol=lerp_angle(rol,tr,minf(1,k*2.6))
	position=Vector3(x,y,z)
	basis=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pit)*Basis(Vector3(0,0,1),rol)
	inv=global_transform.affine_inverse()
# --- geometria per proiettili, vista e persone
func hit_ray(o:Vector3,d:Vector3,mx:float)->Array: # [] oppure [t, normale]
	var a:=inv*o
	var b:=inv.basis*d
	if (o+d*clampf((position-o).dot(d),0,mx)).distance_squared_to(position+Vector3(0,1.2,0))>60:
		return []
	var bt:=mx
	var bn:=Vector3.ZERO
	for q:AABB in D.box:
		var t0:=.02
		var t1:=bt
		var n:=Vector3.ZERO
		var ok:=true
		for i in 3:
			if absf(b[i])<1e-6:
				if a[i]<q.position[i] or a[i]>q.end[i]:
					ok=false
					break
				continue
			var u:=(q.position[i]-a[i])/b[i]
			var w:=(q.end[i]-a[i])/b[i]
			var sg:=-1.0
			if u>w:
				var s:=u
				u=w
				w=s
				sg=1.0
			if u>t0:
				t0=u
				n=Vector3.ZERO
				n[i]=sg
			t1=minf(t1,w)
			if t0>t1:
				ok=false
				break
		if ok and n!=Vector3.ZERO and t0<bt:
			bt=t0
			bn=n
	return [] if bn==Vector3.ZERO else [bt,(global_transform.basis*bn).normalized()]
func dist(p:Vector3)->float: # distanza dallo scafo
	var a:=inv*p
	var m:=1e9
	for q:AABB in D.box:
		m=minf(m,a.distance_to(a.clamp(q.position,q.end)))
	return m
# spinge fuori chi si trova dentro la sagoma
func push(px:float,pz:float,r:float)->Vector2:
	var dx:=px-x
	var dz:=pz-z
	if dx*dx+dz*dz>40:
		return Vector2.ZERO
	var S:=sin(yaw)
	var C:=cos(yaw)
	var a:=dx*C-dz*S
	var b:=dx*S+dz*C
	var hw:float=D.hw+r+.12
	var zf:float=(3.65 if kind=="a7v" else (3.1 if kind=="ca1" else 4.0))+r
	if absf(a)>hw or absf(b)>zf:
		return Vector2.ZERO
	var ex:=hw-absf(a)
	var ez:=zf-absf(b)
	return Vector2(C,-S)*signf(a)*ex if ex<ez else Vector2(S,C)*signf(b)*ez
# --- ciclo
func step(dt:float)->void:
	if dead:
		_wreck(dt)
		return
	var near:=g.fx.near(position,130)
	var want:=0.0
	var tv:=0.0
	if drv!=null:
		want=(float(drv.key.get("fwd",false))-.55*float(drv.key.get("back",false)))
		tv=float(drv.key.get("left",false))-float(drv.key.get("right",false))
	elif not (g.ui.frozen and team==1):
		var q:=_ai(dt)
		want=q.x
		tv=q.y
	if broke or not trk:
		want=0
		if not trk:
			tv=0
	var wet:float=g.sc.ground.wet
	var up:=-sin(pit)*signf(want if want!=0 else 1.0)
	var top:float=D.v*(1.0-.30*wet)*clampf(1.0-up*1.15,.28,1.25)
	v=lerpf(v,want*top,minf(1,dt*.9))
	vt=lerpf(vt,tv*D.turn*(.55+.45*minf(1,absf(v)/.6)),minf(1,dt*1.6))
	yaw+=vt*dt
	var S:=sin(yaw)
	var C:=cos(yaw)
	x=clampf(x+S*v*dt,-86,86)
	z=clampf(z+C*v*dt,-190,190)
	if absf(v)>.02 or absf(vt)>.01 or g.w.moved.size()>0 or Engine.get_physics_frames()%40==0:
		_support(dt if absf(v)>.02 or absf(vt)>.01 else .3)
		if near:
			for k in 2:
				roll[k]-=(v+vt*D.tracks[k][1]*(-1.0))*dt
				_shoes(k)
	crT-=dt
	if crT<0 and (absf(v)>.12 or absf(vt)>.05):
		crT=.28
		_crush()
	_sound(dt)
	_arms(dt)
	smT-=dt
	if smT<0 and near:
		smT=.16 if absf(v)>.2 else .4
		var e:Vector3=global_transform*D.exh
		g.fx.add("smoke",e,Vector3(rnd(-.2,.2),rnd(.6,1.3),rnd(-.2,.2)),.10,rnd(.5,.9),rnd(1.0,2.2),Color(.24,.23,.22),.30)
		if hp<D.hp*.5:
			g.fx.add("smoke",global_transform*Vector3(rnd(-.6,.6),2.2,rnd(-1,1)),Vector3(rnd(-.2,.4),rnd(1,2),0),.25,rnd(1.2,2.4),rnd(2,5),Color(.06,.055,.05),.55)
func _sound(dt:float)->void:
	var on:=1.0 if not broke else 0.0
	var k:=minf(1,absf(v)/1.2+absf(vt)*1.5)
	eng.volume_db=lerpf(eng.volume_db,linear_to_db(maxf(.0001,on*(.62+.38*k))),minf(1,dt*3))
	eng.pitch_scale=lerpf(eng.pitch_scale,(.72 if kind=="mk1" else (.92 if kind=="ca1" else .80))*(1+.42*k),minf(1,dt*2))
	clk.volume_db=lerpf(clk.volume_db,linear_to_db(maxf(.0001,k*.8)),minf(1,dt*5))
	clk.pitch_scale=clampf(.55+absf(v)*.42,.5,1.3)
# schiaccia reticolati, sacchi e chi non si sposta
func _crush()->void:
	var S:=sin(yaw)
	var C:=cos(yaw)
	var f:float=D.zf*(1.0 if v>=0 else -1.0)
	var nz:Vector2=Vector2(x+S*f*.86,z+C*f*.86)
	if g.w.wire_at(nz.x,nz.y)!=null:
		g.w.cut_wire(nz.x,nz.y,2.3)
	if Vector2(nx-x,nzz-z).length()>12:
		nx=x
		nzz=z
		ndyn=g.w.near_dyn(x,z,24)
	for s in [-1.0,1.0]:
		var hx:float=D.tracks[0][1]*s
		var a:=Vector2(nz.x+C*hx,nz.y-S*hx)
		g.w._sweep(a.x,a.y,.62,ndyn)
		g.w.stain(a.x,a.y,.75,.42,0,.0,1.7,yaw)
	g.fling(Vector3(nz.x,g.w.h(nz.x,nz.y),nz.y),.35)
	for q in g.sol.duplicate():
		var dx:float=q.x-x
		var dz:float=q.z-z
		if dx*dx+dz*dz>26 or q.hp<=0 or q.y<y-1.0:
			continue
		var a:=dx*C-dz*S
		var b:=dx*S+dz*C
		if absf(a)<D.hw and absf(b)<D.zf*.93:
			if q.team!=team or absf(b)<D.zf*.6 and q.down>0:
				_mangle(q)
			else:
				var p:=push(q.x,q.z,.3)
				q.x+=p.x*.5
				q.z+=p.y*.5
	for r in g.rag:
		if r.has("pressed") or not is_instance_valid(r.b):
			continue
		var c:Vector3=r.b.bone(0).origin
		var dx:=c.x-x
		var dz:=c.z-z
		var a:=dx*C-dz*S
		var b:=dx*S+dz*C
		if absf(absf(a)-D.tracks[0][1])<.42 and absf(b)<D.zf*.7 and c.y>y-.8:
			r.pressed=true
			g.fx.gore(c,12,2.5)
			g.snd.play("gore",c,1.0,.8,7)
			g.snd.play("bone",c,1.0,.8,6)
			g.w.stain(c.x,c.z,1.5,0,.95,.6)
			r.agony=0
			r.b.maim((SBody.GUTS|g._limb_mask(1))&~int(r.b.hide))
			if r.get("fl",false):
				g.blow_tank(r)
func _mangle(q:Sol)->void:
	var c:=q.pos()
	g.fx.gore(c+Vector3(0,.6,0),20,3)
	g.fx.blood(c+Vector3(0,.8,0),Vector3.UP,3)
	g.snd.play("scream",c+Vector3(0,1,0),1.1,1.1,12)
	g.snd.play("bone",c,1.1,.75,8)
	g.w.stain(c.x,c.z,1.6,0,1.0,.6)
	if q.fl:
		g.blow_tank(q)
	else:
		g.kill(q,Vector3(0,.2,0),0,g._limb_mask(2)|SBody.GUTS,1)
# --- guida automatica: verso la linea contesa, poi a cavallo della trincea per batterla d'infilata
func _ai(dt:float)->Vector2:
	if g.over>0:
		return Vector2.ZERO
	if team==g.atk:
		if g.t<g.zero+2:
			return Vector2.ZERO
		var goal:=Vector2(lane,g.w.tc(lane,g.tgt)-g.sg*1.2)
		var d:=goal-Vector2(x,z)
		if g.breach:
			goal.y-=g.sg*9.0
			d=goal-Vector2(x,z)
		if d.length()<2.2:
			return Vector2.ZERO
		return _steer(d)
	# in difesa resta dietro la propria linea e fronteggia il nemico
	var f:=ang(atan2(0.0,g.sg)-yaw)
	return Vector2(0,clampf(f*1.5,-1,1) if absf(f)>.12 else 0.0)
static func ang(a:float)->float:
	return wrapf(a,-PI,PI)
func _steer(d:Vector2)->Vector2:
	var S:=sin(yaw)
	var C:=cos(yaw)
	var w:=ang(atan2(d.x,d.y)-yaw)
	# si evita un altro carro o un bunker davanti
	for t in g.tanks:
		if t!=self:
			var q:=Vector2(t.x-x,t.z-z)
			var b:=q.x*S+q.y*C
			var a:=q.x*C-q.y*S
			if b>0 and b<9 and absf(a)<3.4:
				w-=signf(a if a!=0 else 1.0)*.8
	for bl in g.w.blocks:
		var c:Vector3=bl.bb.get_center()
		var q:=Vector2(c.x-x,c.z-z)
		var b:=q.x*S+q.y*C
		var a:=q.x*C-q.y*S
		if b>0 and b<11 and absf(a)<4.6:
			w-=signf(a if a!=0 else 1.0)*.9
	return Vector2(1.0 if absf(w)<.9 else .25,clampf(w*1.8,-1,1))
# --- armi
func _arms(dt:float)->void:
	for i in D.guns.size():
		var w:Dictionary=D.guns[i]
		w.cd-=dt
		w.kick=maxf(0,w.kick-dt*2.6)
		var n:Node3D=w.n
		if drv!=null and i==sel:
			n.rotation=Vector3(-w.pit,w.yaw,0)
			if w.k=="can":
				n.position=w.z0-n.basis.z*w.kick*.28
			continue
		if g.ui.frozen and team==1:
			continue
		w.th-=dt
		if w.th<0:
			w.th=rnd(.5,.9)
			w.q=_pick(w)
		var q=w.q
		if q!=null and (q is Tank and q.dead or q is Sol and q.hp<=0 or q is Player and not q.alive):
			w.q=null
			q=null
		var ty:float=w.c
		var tp:=0.0
		if q!=null:
			var p:=_aim(q)
			var l:Vector3=inv*p-w.z0
			ty=clampf(ang(atan2(l.x,l.z)-w.c),-w.a,w.a)+w.c
			tp=clampf(atan2(l.y,Vector2(l.x,l.z).length()),-.30,.32)
		w.yaw+=clampf(ang(ty-w.yaw),-dt*.75,dt*.75)
		w.pit+=clampf(tp-w.pit,-dt*.5,dt*.5)
		n.rotation=Vector3(-w.pit,w.yaw,0)
		if w.k=="can":
			n.position=w.z0-n.basis.z*w.kick*.28
		if q==null or absf(ang(ty-w.yaw))>.05 or g.t<g.zero:
			continue
		if w.k=="can":
			if w.cd<0:
				w.cd=w.rl*rnd(1.1,1.7)
				shoot(w,.012)
		else:
			w.t-=dt
			if w.b<=0 and w.cd<0:
				w.b=int(rnd(6,18))
				w.cd=rnd(1.6,4.2)
				w.t=0
			while w.b>0 and w.t<=0:
				w.b-=1
				w.t+=.13
				shoot(w,.026)
func _aim(q)->Vector3:
	if q is Tank:
		return q.position+Vector3(0,1.2,0)
	if q is Dictionary:
		return Vector3(q.x,q.y,q.gz)
	return Vector3(q.x,g._aimh(q),q.z)
func _pick(w:Dictionary)->Variant:
	var o:Vector3=global_transform*w.z0
	var best=null
	var bd:=130.0 if w.k=="mg" else 200.0
	if w.k=="can":
		for t in g.tanks:
			if t.team!=team and not t.dead:
				var d:float=o.distance_to(t.position)*.35
				if d<bd and _arc(w,t.position) and g.w.los(o,t.position+Vector3(0,1.6,0),self):
					bd=d
					best=t
		if best!=null:
			return best
		for m in g.mgs:
			if m.team!=team and m.gun!=null:
				var p:=Vector3(m.gx,m.y,m.gz)
				var d:=o.distance_to(p)*.8
				if d<bd and _arc(w,p) and g.w.los(o,p+Vector3(0,.2,0),self):
					bd=d
					best=m
	var c:=0
	for s in g.sol:
		if s.team==team or s.st in ["wait","lad"] or s.down>0:
			continue
		var p:=Vector3(s.x,s.y+1.3,s.z)
		var d:=o.distance_to(p)*rnd(.75,1.35)
		if d<bd and _arc(w,p):
			c+=1
			if c>9:
				break
			if g.w.los(o,p,self):
				bd=d
				best=s
	if team==1 and g.pl.alive and g.pl.seat==null and not (g.pl.prone>.7 and randf()<.6):
		var p:=g.pl.eye()
		var d:=o.distance_to(p)*rnd(.8,1.4)
		if d<bd and _arc(w,p) and g.w.los(o,p,self):
			best=g.pl
	return best
func _arc(w:Dictionary,p:Vector3)->bool:
	var l:Vector3=inv*p-w.z0
	return absf(ang(atan2(l.x,l.z)-w.c))<w.a
func shoot(w:Dictionary,spr:float)->void:
	var n:Node3D=w.n
	var d:=n.global_basis.z.normalized()
	d=(d+Vector3(randf()+randf()-1,(randf()+randf()-1)*.7,randf()+randf()-1)*spr).normalized()
	var o:Vector3=n.global_position+d*(w.L+.05)
	var me=drv if drv!=null else self
	if w.k=="can":
		w.kick=1.0
		g.gn.blast_muzzle(o,d,1.0,drv!=null)
		g.snd.play(w.snd,null if drv!=null else o,1.0,1.0,34)
		g.gn.shell(o,d,"he",me,self,1.0 if w.snd=="c57" else 1.35)
		pit+=(.012 if w.c==0 else .004)
	else:
		g.fx.muzzle(o,d,1.1,drv!=null)
		g.snd.play(w.snd,null if drv!=null else o,.62 if drv!=null else .78,1.0,24)
		g.tskip=self
		g.fire(o,d,me,0,1.1)
		g.tskip=null
# --- danni
func damage(k:float,p:Vector3,own=null)->void:
	if dead:
		return
	hp-=k
	if k>.25:
		g.snd.play("bong",p,1.1,1,14)
		for i in 14:
			g.fx.add("spark",p,FX.rv(9)+Vector3(0,3,0),.012,.004,rnd(.2,.6),Color(1,.65,.3))
		if trk and randf()<k*.15:
			trk=false
			if g.fx.near(p,60):
				g.ui.sub("Il cingolo è saltato" if drv!=null or team==0 else "Cingolo spezzato: il carro è fermo")
		if drv!=null:
			drv.shake=1.3
			drv.shock=maxf(drv.shock,.4)
			drv.hp-=rnd(2,14)*k
	if hp<=0:
		_die(own)
func _die(own)->void:
	dead=true
	burn=1.0
	v=0
	eng.stop()
	clk.stop()
	var c:=position+Vector3(0,1.3,0)
	if drv!=null:
		var q=drv
		q.leave_seat(true)
		q.hurt(rnd(60,400),c,true)
	g.fire_.burst(c+Vector3(0,1,0),own)
	g.snd.play("bmb",c,1.3,.9,34)
	g.fx.explode(c,1.25,0)
	g.fx.light(c+Vector3(0,2,0),40,40,.6)
	for i in 30:
		g.fx.add("flame",c+FX.rv(1),Vector3(rnd(-4,4),rnd(4,14),rnd(-4,4)),.7,rnd(2,4.2),rnd(.4,1.0),Color(1.6,1.2,.8))
	for q in kids:
		q.set_instance_shader_parameter("burnt",.95)
	for w in D.guns:
		w.n.rotation.x=.16
	# chi riesce a uscire scappa in fiamme
	var e:Vector3=global_transform*D.door
	for i in randi_range(1,3):
		var s:=g._mk(team,e.x+rnd(-.8,.8),e.z+rnd(-.8,.8),randf()*TAU)
		s.st="evac"
		s.nogun=true
		if s.b.gun:
			s.b.gun.queue_free()
			s.b.gun=null
		if randf()<.7:
			g.fire_.ignite.call_deferred(s,own)
	if g.fx.near(c,140):
		g.ui.sub("%s distrutto"%D.name,true)
func _wreck(dt:float)->void:
	if burn<=0:
		return
	burn-=dt/110.0
	smT-=dt
	if smT<0 and g.fx.near(position,190):
		smT=.10
		var p:=global_transform*Vector3(rnd(-.8,.8),rnd(1.4,2.5),rnd(-2,2))
		g.fx.add("smoke",p,Vector3(rnd(.1,.8),rnd(2,4.2),rnd(-.3,.3)),.6,rnd(2.5,5.5)*(.5+burn*.5),rnd(5,11),Color(.03,.028,.026),.75*minf(1,burn*2))
		if burn>.25:
			g.fx.add("flame",p,Vector3(0,rnd(.8,2.4),0),.25,rnd(.5,1.4),rnd(.3,.7),Color(1.2,.95,.65),.9)
			if randf()<.12:
				g.fx.light(p,3.5*burn,11,.5)
	if Engine.get_physics_frames()%30==0:
		for q in kids:
			q.set_instance_shader_parameter("burnt",clampf(.6+burn*.35,0,1))
