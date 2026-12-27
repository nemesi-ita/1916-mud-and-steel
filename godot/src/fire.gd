class_name Fire
# Fuoco liquido: gocce che volano, ricadono, si spargono e restano a bruciare
var g:Game
var go:Array=[]
var pat:Array=[]
var lit:=0.0
static func rnd(a:float,b:float)->float:
	return a+randf()*(b-a)
func jet(o:Vector3,d:Vector3,own,dt:float)->void:
	own.fa+=dt*32.0
	while own.fa>1.0:
		own.fa-=1.0
		var v:=rnd(18.5,22)
		go.append({"p":o,"v":(d+FX.rv(.045))*v,"t":randf()*.02,"own":own})
	# la vampa si schiaccia contro il primo ostacolo
	var mx:=11.0
	var gr:=g.w.ground_ray(o-d*.5,d,11.5)
	if gr>0: mx=maxf(.3,gr-.5)
	for i in maxi(3,roundi(dt*230)):
		var t:=pow(randf(),.85)*.52
		var L:=t*20
		if L>mx: L=mx-randf()*.4;t=L/20.0
		var z:=.022+t*.55
		g.fx.add("flame",o+d*L+Vector3(0,-3.1*t*t,0)+FX.rv(z*.35),d*11,z*.7,z*1.6,rnd(.07,.15),Color(1.5,1.25,.9),.95)
	own.fl2-=dt
	if own.fl2<0:
		own.fl2=.09
		g.fx.light(o+d*4+Vector3(0,.8,0),7*rnd(.8,1.2),17,.16)
func burst(p:Vector3,own)->void:
	for i in 40:
		var a:=randf()*6.28
		var v:=rnd(3,9.5)
		go.append({"p":p,"v":Vector3(cos(a)*v,rnd(1,8),sin(a)*v),"t":.05,"own":null})
	for i in 16:
		g.fx.add("flame",p+FX.rv(.3),FX.rv(5)+Vector3(0,2,0),.5,rnd(1.4,2.6),rnd(.25,.6),Color(1.5,1.2,.9))
	g.fx.light(p+Vector3(0,1,0),26,24,.5)
	g.snd.play("gren",p,.9,.8,16)
	for s in g.sol.duplicate():
		if s.hp>0 and Vector2(s.x-p.x,s.z-p.z).length()<2.6 and g.w.los(p+Vector3(0,.2,0),Vector3(s.x,s.y+1.2,s.z)):
			ignite(s,own)
	var q:=g.pl
	if q.alive and Vector2(q.x-p.x,q.z-p.z).length()<2.6 and g.w.los(p+Vector3(0,.2,0),q.eye()):
		ignite_p(3)
func patch(x:float,z:float,k:=1.0)->void:
	for q in pat:
		if (q.x-x)*(q.x-x)+(q.z-z)*(q.z-z)<.42:
			q.t=minf(q.t,q.life*.35)
			q.r=minf(1.15,q.r+.05)
			return
	if pat.size()>70:
		pat.pop_front()
	pat.append({"x":x,"z":z,"y":g.w.h(x,z),"t":0.0,"life":rnd(6,12)*(1-.35*g.sc.ground.wet)*k,"r":rnd(.45,.75)})
	g.w.stain(x,z,rnd(.7,1.2),.45,0)
func ignite(s,own)->void:
	if s.hp<=0 or s.burn>0:
		return
	s.burn=rnd(3.2,6.5)
	s.bown=own
	s.cd=99
	g.snd.play("scream",Vector3(s.x,s.y+1.5,s.z),1.2,rnd(.9,1.1),12)
	if s.mg!=null:
		s.mg.gun=null
		s.mg=null
	if s.fl:
		s.burn=0
		g.blow_tank(s,own)
		return
	g.drop_gun(s,Vector3(0,1,0))
func ignite_p(t:float)->void:
	var p:=g.pl
	if not p.alive or p.burn>0 or p.seat is Tank:
		return
	p.burn=t
	g.ui.sub("Stai bruciando. Buttati a terra!")
	g.snd.play("hurt",null,.9)
func burning(s,dt:float)->void:
	s.burn-=dt
	s.bt+=dt
	var b:SBody=s.b
	b.st.w=minf(.95,b.st.w+dt*.22)
	if fmod(s.bt,.25)<dt:
		b.push()
		b.face(1,.6)
	if randf()<dt*2.2:
		s.want=s.yaw+rnd(-1.4,1.4)
	s.tsp=4.4
	s.dx=sin(s.yaw)
	s.dz=cos(s.yaw)
	flames(b.bone(SBody.CHEST).origin,b.bone(SBody.HIPS).origin,dt,1.0)
	if randf()<dt*1.1:
		g.snd.play("scream",Vector3(s.x,s.y+1.5,s.z),1.1,rnd(.9,1.15),11)
	for q in g.sol:
		if q!=s and q.burn<=0 and absf(q.x-s.x)<.7 and absf(q.z-s.z)<.7 and randf()<dt*.7:
			ignite(q,s.bown)
	if s.burn<=0:
		var r=g.kill(s,Vector3(sin(s.yaw),.2,cos(s.yaw))*2.0,rnd(3,9),0,1)
		if r:
			r.burn=rnd(12,22)
			b.st.w=.95
			b.push()
func flames(a:Vector3,b:Vector3,dt:float,k:float)->void:
	if not g.fx.near(a,90):
		return
	if randf()<dt*52*k:
		var p:=a.lerp(b,rnd(-.25,1.6))
		g.fx.add("flame",p+FX.rv(.13),FX.rv(.3)+Vector3(0,rnd(.4,1.4),0),.12,rnd(.28,.55),rnd(.25,.55),Color(1.2,1.0,.75),.9)
	if randf()<dt*7*k:
		g.fx.add("smoke",a+Vector3(0,.7,0),Vector3(rnd(-.2,.5),rnd(1.2,2.4),0),.2,rnd(1.0,2.0),rnd(2,4.5),Color(.045,.04,.038),.6)
func update(dt:float)->void:
	var n:=[]
	for q in go:
		q.t+=dt
		q.v.y-=9.8*dt
		q.v*=1.0-dt*.5
		var pp:Vector3=q.p
		q.p+=q.v*dt
		var p:Vector3=q.p
		var s:float=clampf(.09+q.t*.62,.1,.75)
		if randf()<.8:
			g.fx.add("flame",p,q.v*.35,s,s*1.5,rnd(.12,.28),Color(1.35,1.1,.8),.9)
		if randf()<.10:
			g.fx.add("smoke",p+Vector3(0,.4,0),Vector3(0,1.6,0),.3,rnd(1,2),rnd(1.5,3.5),Color(.05,.045,.04),.45)
		var hit:=false
		# sotto quale tetto si trova la goccia: non passa solai ne' pareti
		var ro:=0
		var hp:=g.w.h(p.x,p.z)
		if g.w.rfi(p.x,p.z)>0:
			ro=absi(g.w.sotto(p.x,p.z,p.y-.5))
			if p.y>=hp and g.w.clr(p.x,p.z,p.y)<0: hit=true
		if not hit and p.y>=hp and not g.w.blocks.is_empty() and g.w.box_ray(pp,p)!=null: hit=true
		if q.t>.06 and not hit:
			for e in g.sol:
				if e.hp>0 and e!=q.own and absi(e.rm)==ro and absf(e.x-p.x)<.55+s*.3 and absf(e.z-p.z)<.55+s*.3 and p.y>e.y-.1 and p.y<e.y+2.0 and (q.own==null or e.team!=q.own.team or randf()<.35):
					ignite(e,q.own)
					hit=randf()<.5
					break
			var u:=g.pl
			if u.alive and q.own!=u and absi(u.rm)==ro and absf(u.x-p.x)<.6 and absf(u.z-p.z)<.6 and p.y>u.y and p.y<u.y+1.9:
				ignite_p(3.2)
		if q.t>.1 and not hit:
			for e in g._tanks():
				if not is_same(e[1],q.own) and e[0].distance_to(p)<.7:
					g.blow_tank.call_deferred(e[1],q.own)
					hit=true
			for k in g.tanks:
				if not k.dead and k!=q.own and k.dist(p)<.45:
					k.damage(.013,p,q.own)
					hit=true
			for e in g.w.inter:
				if e.t=="deposito" and absf(e.x-p.x)<1.0 and absf(e.z-p.z)<1.0:
					g._hurt_depot(e,.05)
		if p.y<hp:
			if randf()<.55 and hp-p.y<.8:
				patch(p.x,p.z)
			hit=true
		if not hit and q.t<2.6:
			n.append(q)
	go=n
	var m:=[]
	var near:=0.0
	for q in pat:
		q.t+=dt
		var k:float=1.0-q.t/q.life
		if k<=0:
			continue
		m.append(q)
		var c:=Vector3(q.x,q.y,q.z)
		var d:=c.distance_to(g.cam.global_position)
		near=maxf(near,clampf(1-d/16,0,1)*k)
		if d<100 and randf()<dt*24*k:
			var a:=randf()*6.28
			var r:float=sqrt(randf())*q.r
			g.fx.add("flame",c+Vector3(cos(a)*r,.05,sin(a)*r),Vector3(0,rnd(.3,1.1),0),.10,rnd(.25,.6)*(.5+k*.6),rnd(.3,.65),Color(1.1,.95,.7),.85)
		if randf()<dt*1.8:
			g.fx.add("smoke",c+Vector3(0,.8,0),Vector3(rnd(0,.5),rnd(1,2),0),.25,rnd(1.2,2.4),rnd(2.5,5),Color(.05,.045,.042),.42)
		if randf()<dt*.8 and d<40:
			g.fx.light(c+Vector3(0,.5,0),2.6*k,8,.9)
		for e in g.sol:
			if e.hp>0 and e.burn<=0 and absf(e.x-q.x)<q.r and absf(e.z-q.z)<q.r and absf(e.y-q.y)<1 and randf()<dt*1.6:
				ignite(e,null)
		var u:=g.pl
		if u.alive and u.burn<=0 and Vector2(u.x-q.x,u.z-q.z).length()<q.r*.8 and u.y<q.y+.8:
			ignite_p(2)
	pat=m
	g.snd.lv("fire",near*.8)
