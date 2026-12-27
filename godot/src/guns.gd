class_name Guns
# Cannoni in postazione: pezzi da 37 contro i carri, pezzi da campagna contro i fanti. Proiettili veri, serventi, uso del giocatore
const AT:={"fr":"trp","deP":"tak","deS":"tak","uk":"q18"} # gli inglesi non ebbero un'arma anticarro propria: tiravano diretto con il 18 libbre
const AP:={"fr":"m75","deP":"fk","deS":"fk","uk":"q18"}
var g:Game
var cans:Array[Dictionary]=[]
var fly:Array=[] # proiettili in volo
var crT:=0.0
static func rnd(a:float,b:float)->float:
	return a+randf()*(b-a)
func _init(game:Game)->void:
	g=game
func place()->void:
	for tm in 2:
		var kit:String=(g.sc.def if tm else g.sc.att).kit
		var k:=-1 if tm else 1
		_add(AT[kit],tm,k,true)
		_add(AP[kit],tm,k,false)
# cerca il punto con il campo di tiro migliore
func _add(type:String,tm:int,k:int,at:bool)->void:
	var w:=g.w
	var fz:=-1.0 if k>0 else 1.0 # verso del nemico
	var small:=type in ["trp","tak"]
	var H:=.52 if small else 1.0
	var best=null
	var bs:=-1.0
	for i in 70:
		var x:=rnd(-52,52)
		var z:=w.tc(x,k)+fz*1.56 if small else w.line(x,k)-fz*rnd(7,15)
		if small and (w.steep(x,k,.9) or w.bunk.any(func(b):return absf(b-x)<4.5)) or not small and _bad(x,z):
			continue
		if g.mgs.any(func(m):return absf(m.x-x)<5 and absf(m.gz-z)<12) or cans.any(func(c):return absf(c.x-x)<11 and c.team==tm):
			continue
		var y:=w.h(x,z)+H
		var s:=0.0
		for a in [-.45,-.22,0.0,.22,.45]:
			for d in [28.0,55.0,85.0,120.0]:
				var q:=Vector3(x+sin(a)*d,0,z+fz*cos(a)*d)
				q.y=w.h(q.x,q.z)+1.3
				s+=float(w.los(Vector3(x,y,z),q))
		s+=randf()*2-absf(x)*.03
		if s>bs:
			bs=s
			best=Vector2(x,z)
	if best==null:
		return
	var d:=Forge.cannon(type,g.sc)
	g.add_child(d.n)
	var c:Dictionary=d
	c.type=type
	c.team=tm
	c.k=k
	c.x=best.x
	c.gz=best.y
	c.small=small
	c.atk=at
	c.ammo=40 if small else 26
	c.mode="he"
	c.hp=1.0
	c.gun=null
	c.rlt=0.0
	c.kick=0.0
	c.q=null
	c.th=rnd(0,2)
	c.cd=rnd(2,6)
	c.pit=0.0
	c.smk=0.0
	_turn(c,0.0 if fz>0 else PI)
	cans.append(c)
	if not small:
		_pit(c)
func _bad(x:float,z:float)->bool:
	var w:=g.w
	for a in 12:
		var q:=Vector2(x+cos(a*TAU/12)*2.3,z+sin(a*TAU/12)*2.3)
		if w.in_trench(q.x,q.y)>0 or absf(w.h(q.x,q.y)-w.h(x,z))>.55 or w.roofed(q.x,q.y):
			return true
	return w.in_trench(x,z)>0
# posizione e verso: il servente sta dietro
func _turn(c:Dictionary,dir:float)->void:
	var w:=g.w
	c.dir=dir
	c.yaw=dir
	var f:=Vector2(sin(dir),cos(dir))
	var b:float=.76 if c.small else 1.25
	c.px=c.x-f.x*b
	c.z=c.gz-f.y*b
	var gy:=w.h(c.x,c.gz)-(.04 if c.small else .06)
	c.n.position=Vector3(c.x,gy,c.gz)
	c.n.rotation=Vector3(0,dir,0)
	if not c.small:
		var bk:=w.h(c.x-f.x*2.3,c.gz-f.y*2.3)
		c.n.rotation.x=clampf(atan2(bk-gy,2.3),-.12,.12)
	c.y=gy+c.H
	_point(c)
# sacchi davanti ai pezzi da campagna
func _pit(c:Dictionary)->void:
	var w:=g.w
	if not w.meshes.has("bag"):
		return
	var b:=PackedFloat32Array()
	var n:=0
	var f:=Vector2(sin(c.dir),cos(c.dir))
	for l in 3:
		for i in range(-5,6):
			if absi(i)<2 and l>0:
				continue
			var a:=(i+(.5 if l%2 else 0.0))*.30
			var R:=1.85
			var px:float=c.x+sin(c.dir+a)*R
			var pz:float=c.gz+cos(c.dir+a)*R
			b.append_array(World._row(Transform3D(Basis(Vector3.UP,c.dir+a+rnd(-.1,.1)),Vector3(px,w.h(px,pz)+.10+l*.21,pz))))
			n+=1
	w._multi(w.meshes["bag"],w.mats_kind["bag"],b,n,{"cast":true,"far":110,"dyn":true,"k":.9,"kind":"bag","settle":0})
	w._pm("wooden_crate_02",Vector3(c.x-f.x*2.0+f.y*1.3,w.h(c.x-f.x*2.0+f.y*1.3,c.gz-f.y*2.0-f.x*1.3),c.gz-f.y*2.0-f.x*1.3),randf()*6,.85)
	w._flush()
func _point(c:Dictionary)->void:
	# l'affusto segue il terreno: l'alzo si conta dall'orizzonte
	c.arm.rotation=Vector3(-c.pit-c.n.rotation.x,wrapf(c.yaw-c.dir,-PI,PI),0)
	c.arm.position=Vector3(0,c.H,0)-c.arm.basis.z*float(c.kick)*(.10 if c.small else .42)
func lost(c:Dictionary)->void:
	if c.gun!=null:
		c.gun.cn=null
		c.gun=null
# --- ciclo
func update(dt:float)->void:
	_shells(dt)
	crT-=dt
	if crT<0:
		crT=1.6
		_crews()
	for c in cans:
		c.cd-=dt
		c.rlt=maxf(0,c.rlt-dt)
		if c.kick>0:
			c.kick=maxf(0,c.kick-dt*(1.6 if c.small else .85))
			_point(c)
		if c.smk>0:
			c.smk-=dt
			if randf()<dt*14 and g.fx.near(c.n.position,50):
				g.fx.add("smoke",c.arm.global_transform*Vector3(0,0,c.L),Vector3(rnd(-.1,.3),rnd(.3,.8),0),.05,rnd(.3,.7),rnd(.8,1.8),Color(.6,.59,.57),.22)
func _crews()->void:
	for c in cans:
		if c.gun!=null and (c.gun.hp<=0 or c.gun.st=="evac"):
			lost(c)
		if c.gun!=null or c.hp<=0 or g.pl.seat is Dictionary and is_same(g.pl.seat,c):
			continue
		var best:Sol=null
		var bd:=34.0
		for s in g.sol:
			if s.team!=c.team or s.mg!=null or s.cn!=null or s.med or s.fl or s.cmd or s.nogun or s.down>0 or s.st in ["evac","climb","storm","adv","out"]:
				continue
			var d:=Vector2(s.x-c.px,s.z-c.z).length()
			if d<bd:
				bd=d
				best=s
		if best!=null:
			c.gun=best
			best.cn=c
# servente: raggiunge il pezzo, sceglie il bersaglio, spara
func crew(s:Sol,dt:float)->void:
	var c:Dictionary=s.cn
	var F:=g._foe(s)
	if F[1]<3.5:
		g._melee(s,F[0],F[1])
		return
	var h:=Vector2(s.x-c.px,s.z-c.z).length()
	if h>.3:
		if h>1.5:
			g._trek(s,c.px,c.z,2.6)
		else:
			g._go(s,c.px,c.z,1.3)
		return
	s.want=c.yaw
	s.crouch=not c.small
	if g.t<g.zero+2 and s.team!=g.atk or g.t<g.zero-8 or s.supp>1.6:
		return
	c.th-=dt
	if c.th<0:
		c.th=rnd(.8,1.6)
		c.q=_target(c)
	var q=c.q
	if q==null or q is Tank and q.dead or q is Sol and q.hp<=0:
		return
	var p:=_at(q)
	var o:=Vector3(c.x,c.y,c.gz)
	var L:=Vector2(p.x-c.x,p.z-c.gz).length()
	var ty:=atan2(p.x-c.x,p.z-c.gz)
	c.yaw+=clampf(wrapf(ty-c.yaw,-PI,PI),-dt*.45,dt*.45)
	c.pit=lerpf(c.pit,atan2(p.y-o.y,L)+_drop(c,L),minf(1,dt*3))
	_point(c)
	if absf(wrapf(ty-c.yaw,-PI,PI))<.02 and c.rlt<=0 and c.cd<0:
		c.mode="case" if not c.small and not q is Tank and L<115 else "he"
		c.cd=rnd(.6,2.2)
		fire(c,s,.012 if q is Tank else .011)
func _drop(c:Dictionary,L:float)->float:
	var V:float=360.0 if c.small else 480.0
	return 4.9*L/(V*V)
func _at(q)->Vector3:
	if q is Tank:
		return q.position+Vector3(0,1.25,0)
	if q is Dictionary:
		return Vector3(q.x,q.y+.1,q.gz)
	return Vector3(q.x,g._aimh(q)-.35,q.z)
func _target(c:Dictionary)->Variant:
	var o:=Vector3(c.x,c.y,c.gz)
	var best=null
	var bd:=230.0
	for t in g.tanks:
		if t.team!=c.team and not t.dead:
			var d:float=o.distance_to(t.position)
			if d<bd and _arc(c,t.position,.62) and g.w.los(o,t.position+Vector3(0,1.6,0)):
				bd=d
				best=t
	if best!=null:
		return best
	bd=175.0
	if c.small:
		for m in g.mgs:
			if m.team!=c.team and m.gun!=null:
				var p:=Vector3(m.gx,m.y+.2,m.gz)
				if o.distance_to(p)<bd and _arc(c,p,.55) and g.w.los(o,p):
					bd=o.distance_to(p)
					best=m
	# il gruppo piu' fitto allo scoperto
	var bn:=0
	var tr:=0
	for i in 10:
		if g.sol.is_empty():
			break
		var s:Sol=g.sol[randi()%g.sol.size()]
		if s.team==c.team or s.st in ["wait","lad","evac","resa","pris"] or s.down>0:
			continue
		var p:=s.pos()+Vector3(0,1.2,0)
		if o.distance_to(p)>bd or not _arc(c,p,.55):
			continue
		tr+=1
		if tr>5:
			break
		if not _safe(c,p) or not g.w.los(o,p):
			continue
		var n:=0
		for e in g.sol:
			if e.team==s.team and absf(e.x-s.x)<9 and absf(e.z-s.z)<9:
				n+=1
		if n>bn:
			bn=n
			best=s
	if c.team==1 and best==null and g.pl.alive and g.pl.seat==null and (g.out(g.pl) or g.atk==1):
		var p:=g.pl.eye()
		if o.distance_to(p)<bd and _arc(c,p,.55) and randf()<.35 and g.w.los(o,p):
			best=g.pl
	return best
func _arc(c:Dictionary,p:Vector3,a:float)->bool:
	return absf(wrapf(atan2(p.x-c.x,p.z-c.gz)-c.dir,-PI,PI))<a
# nessuno dei propri sulla traiettoria
func _safe(c:Dictionary,p:Vector3)->bool:
	var d:=Vector2(p.x-c.x,p.z-c.gz)
	var L:=d.length()
	d/=L
	for s in g.sol:
		if s.team!=c.team or s==c.gun:
			continue
		var q:=Vector2(s.x-c.x,s.z-c.gz)
		var k:=q.dot(d)
		if k>1.5 and k<L+7 and absf(q.x*d.y-q.y*d.x)<1.4+k*.05 and g.w.in_trench(s.x,s.z)==0:
			return false
	if c.team==0 and g.pl.alive and g.pl.seat==null:
		var q:=Vector2(g.pl.x-c.x,g.pl.z-c.gz)
		var k:=q.dot(d)
		if k>1.5 and k<L+7 and absf(q.x*d.y-q.y*d.x)<1.6+k*.05:
			return false
	return true
func fire(c:Dictionary,who,spr:float)->bool:
	if c.rlt>0 or c.ammo<=0 or c.hp<=0:
		return false
	c.rlt=c.rl
	if not (who is Player and g.ui.ammo):
		c.ammo-=1
	c.kick=1.0
	c.smk=2.4
	var d:Vector3=c.arm.global_basis.z.normalized()
	d=(d+Vector3(randf()+randf()-1,(randf()+randf()-1)*.6,randf()+randf()-1)*spr).normalized()
	var o:Vector3=c.arm.global_position+d*(c.L+.1)
	if c.small: blast_muzzle(o,d,.7,who is Player)
	else: g.fx.sparo(o,d,1.15,who is Player)
	g.snd.play(c.snd,null if who is Player else o,1.0,1.0,26 if c.small else 40)
	_point(c)
	if c.mode=="case" and not c.small:
		# scatola di mitraglia: un cono di pallette, micidiale entro cento metri
		for i in 46:
			var u:=(d+Vector3(randf()+randf()-1,(randf()+randf()-1)*.55,randf()+randf()-1)*.085).normalized()
			g.palle.append([o,u,who,.8])
	else:
		shell(o,d,"he",who,null,1.0 if c.small else 1.7,360.0 if c.small else 480.0,.42 if c.small else .74)
	if who is Player:
		who.shake=maxf(who.shake,.7 if c.small else 1.15)
		who.shock=maxf(who.shock,.05 if c.small else .13)
	get_out(c,o-d*(c.L+.6))
	return true
func get_out(c:Dictionary,p:Vector3)->void:
	g.get_tree().create_timer(c.rl*.35,false).timeout.connect(func():
		if is_instance_valid(c.n):
			g.fx.casing(p,Vector3(rnd(-.6,.6),1.2,rnd(-.6,.6)),2.6 if c.small else 5.5,true)
			g.snd.play("metal",p,.35,.8,5)
			g.snd.play("bolt",p,.6,.62,6))
func blast_muzzle(o:Vector3,d:Vector3,k:float,own:bool)->void:
	var fx:=g.fx
	fx.add("flash",o+d*.2,d*3,.25*k,.75*k,.06,Color(1.4,1.1,.7))
	for i in 9:
		fx.add("vampa",o+d*rnd(.1,.8)*k,d*rnd(5,16)+FX.rv(2.2),.22*k,rnd(.5,1.1)*k,rnd(.08,.17),Color(1.5,1.15,.75),.95)
	for i in 10:
		fx.add("smoke",o+d*rnd(0,.8),d*rnd(2,9)*k+FX.rv(1.6),.2,rnd(1.0,2.2)*k,rnd(1.2,3.4),Color(.66,.64,.60),.42)
	# polvere sollevata dalla vampa
	var gy:=g.w.h(o.x+d.x,o.z+d.z)
	for i in 9:
		fx.add("smoke",Vector3(o.x+d.x+rnd(-.6,.6),gy+.1,o.z+d.z+rnd(-.6,.6)),Vector3(rnd(-2,2),rnd(.2,.8),rnd(-2,2))+d*1.5,.25,rnd(.9,1.8)*k,rnd(1.2,2.8),fx.dust,.35)
	if own or fx.near(o,90):
		fx.light(o,11*k,20,.09)
# --- proiettili: volano davvero, si vedono e si schivano
func shell(o:Vector3,d:Vector3,kind:String,own,skip=null,dmg:=1.0,V:=400.0,p:=.62)->void:
	fly.append({"p":o,"v":d*V,"own":own,"skip":skip,"dmg":dmg,"t":0.0,"pw":p})
func _shells(dt:float)->void:
	var i:=fly.size()
	while i>0:
		i-=1
		var s:Dictionary=fly[i]
		s.t+=dt
		var L:float=s.v.length()*dt
		var d:Vector3=s.v.normalized()
		g.tskip=s.skip if s.t<.2 else null
		var b=g.ray(s.p,d,L,s.own)
		g.tskip=null
		if b==null:
			s.p+=s.v*dt
			s.v.y-=9.8*dt
			if absf(s.p.x)<99 and absf(s.p.z)<199 and s.t<4:
				continue
		else:
			var p:Vector3=s.p+d*b.t
			if b.has("tk"):
				var q:Tank=b.tk
				# di sbieco rimbalza
				if absf(d.dot(b.n))<.34 and randf()<.6:
					g.snd.play("clang",p,1.2,.7,16)
					g.fx.impact(p,b.n,1.5)
				else:
					g.fx.explode(p,.42,0,true)
					g.snd.play("gren",p,1.0,1.1,18)
					q.damage(s.dmg,p,s.own)
			else:
				g.boom(p.x,p.z,s.pw,s.own if s.own is Player or s.own is Sol else null,-1.0,p.y+.2)
		fly[i]=fly[-1]
		fly.pop_back()
# esplosione vicina: il pezzo si rovescia
func hurt(p:Vector3,k:float)->void:
	for c in cans:
		if c.hp<=0:
			continue
		var d:=Vector2(p.x-c.x,p.z-c.gz).length()
		if d<1.2+k*1.5:
			c.hp-=k*(1.0 if d<1.5 else .5)
			if c.hp<=0:
				_smash(c)
func _smash(c:Dictionary)->void:
	lost(c)
	if g.pl.seat is Dictionary and is_same(g.pl.seat,c):
		g.pl.leave_seat()
	_relitto(c)
	for q in c.n.find_children("*","GeometryInstance3D",true,false):
		q.set_instance_shader_parameter("burnt",.75)
		var tw:Tween=q.create_tween()
		tw.tween_method(func(x:float): q.set_instance_shader_parameter("brace",x),1.0,0.0,rnd(18,30))
	g.fx.explode(c.n.position+Vector3(0,.5,0),.6,0,true)
	g.snd.play("bong",c.n.position,1.2,.9,14)
	if g.d_cam(c.n.position)<50:
		g.ui.sub("Cannone distrutto")
# il pezzo distrutto e' un corpo solido come gli altri: si rovescia, scivola nella buca, e se il suolo cede ricade
func _relitto(c:Dictionary)->void:
	var rb:=RigidBody3D.new()
	var sh:=[]
	var L:float=c.L
	if c.small:
		sh=[[Vector3(1.0,.24,.62) if c.type=="tak" else Vector3(.95,.20,1.0),Vector3(0,.13,0),Basis()],[Vector3(.60,.34,.10),Vector3(0,c.H+.02,.16),Basis()],[Vector3(.12,.14,L+.35),Vector3(0,c.H,L*.5-.18),Basis()]]
		if c.type=="tak": sh.append([Vector3(.40,.08,1.1),Vector3(0,.16,-.60),Basis(Vector3.RIGHT,-.22)])
	else:
		sh=[[Vector3(.30,.16,2.5),Vector3(0,.34,-1.28),Basis(Vector3.RIGHT,-.18)],[Vector3(1.32,1.15,.10),Vector3(0,.90,.14),Basis()],[Vector3(.20,.22,L+.5),Vector3(0,c.H,L*.5-.25),Basis()]]
		for s in [-1.0,1.0]:
			var cs:=CollisionShape3D.new()
			var cy:=CylinderShape3D.new()
			cy.radius=.69
			cy.height=.09
			cs.shape=cy
			cs.transform=Transform3D(Basis(Vector3.BACK,PI*.5),Vector3(s*.76,.69,0))
			rb.add_child(cs)
	for e in sh:
		var cs:=CollisionShape3D.new()
		var b:=BoxShape3D.new()
		b.size=e[0]
		cs.shape=b
		cs.transform=Transform3D(e[2],e[1])
		rb.add_child(cs)
	rb.mass=110.0 if c.small else 1200.0
	rb.set_meta("rel",true)
	g.add_child(rb)
	rb.global_transform=c.n.global_transform.orthonormalized()
	c.n.reparent(rb,true)
	c.rb=rb
	var u:=signf(randf()-.5)
	g._deb(rb,Vector3(rnd(-.5,.5),rnd(1.4,2.2),rnd(-.5,.5)),0.0,.95)
	rb.physics_material_override.bounce=0.0
	rb.angular_damp=.6
	rb.angular_velocity=rb.global_basis*Vector3(rnd(-.7,.3),rnd(-.6,.6),u*rnd(1.3,2.6))
	for a in [-2.4,2.4]:
		var q:=rb.global_transform*Vector3(0,0,a)
		g.w.need(q.x,q.z)
