extends Node
var m
var out:=""
func w(s:float): await get_tree().create_timer(s,true,false,true).timeout
func shot(n:String):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out+n+".jpg",.93)
func stat()->String:
	var g=m.g
	var st:={}
	for s in g.sol:
		var k:="%d%s"%[s.team,s.st]
		st[k]=st.get(k,0)+1
	return "t=%.0f corpi %d caduti %d/%d hp %.0f | %s | obj %s / %s | fps %.0f fis %.1f ms"%[g.t-g.zero,g.rag.size(),g.lost,g.killed,g.pl.hp,st,g.obj[0],g.obj[1],Engine.get_frames_per_second(),Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000]
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	var a:=OS.get_cmdline_user_args()
	out=a[0]
	seed(1916)
	m=(load("res://src/main.gd") as GDScript).new()
	m.test=true
	add_child(m)
	get_window().size=Vector2i(1600,900)
	await get_tree().process_frame
	for c in a.slice(1):
		var q:=c.split(":")
		var v:=q[1].split(",") if q.size()>1 else PackedStringArray()
		var p=m.g.pl if m.g else null
		match q[0]:
			"win": get_window().size=Vector2i(int(v[0]),int(v[1]))
			"q": m.qn=v[0]
			"cls":
				m.cls=v[0]
				m.arm=v[1] if v.size()>1 else m.arm
			"go":
				m.brief(v[0])
				await m.start()
				m.fade=1
				m.hintT=0
			"menu": m.show_(v[0])
			"w": await w(float(v[0]))
			"shot": await shot(v[0])
			"stat": print(stat())
			"gas1": m.g.gas.start(v[0],int(v[1]))
			"zero": m.g.zero=m.g.t+float(v[0])
			"speed":
				Engine.time_scale=float(v[0])
				Engine.max_physics_steps_per_frame=maxi(3,int(float(v[0])*4))
			"pos":
				p.x=float(v[0])
				p.z=m.g.w.tc(p.x,int(v[1].substr(1))) if v[1][0]=="L" else float(v[1])
				p.y=m.g.w.h(p.x,p.z)
				p.yaw=float(v[2])
				p.pitch=float(v[3])
				p.vel=Vector2.ZERO
			"room":
				var r=m.g.w.rooms.filter(func(r):return r.get("t","")==v[0])[int(v[1])]
				p.x=r.x+float(v[2])
				p.z=r.z+float(v[3])*r.s
				p.y=m.g.w.h(p.x,p.z)
				p.yaw=float(v[4])+(PI if r.s<0 else 0.0)
				p.pitch=float(v[5])
				print(r)
			"key": p.key[v[0]]=v[1]=="1"
			"in": p.input(v[0])
			"click": p.clickq=true
			"ev":
				var e:InputEvent
				if v[0][0]=="K":
					e=InputEventKey.new()
					e.physical_keycode=int(v[0].substr(1))
					e.keycode=e.physical_keycode
				else:
					e=InputEventMouseButton.new()
					e.button_index=int(v[0].substr(1))
				e.pressed=v[1]=="1"
				Input.parse_input_event(e)
			"near":
				var f:=Vector2(sin(p.yaw),cos(p.yaw))
				var s=m.g._mk(int(v[0]),p.x+f.x*float(v[1])+(float(v[2]) if v.size()>2 else 0.0),p.z+f.y*float(v[1]),p.yaw+PI)
				s.st="hold"
				s.slot=s.x
				s.gar={"x":s.x,"z":s.z,"t":1e9}
				s.cd=99
			"boom": m.g.boom(p.x+sin(p.yaw)*float(v[0]),p.z+cos(p.yaw)*float(v[0]),float(v[1]))
			"mg":
				var u=m.g.mgs[int(v[0])]
				p.x=u.x
				p.z=u.z
				p.y=m.g.w.h(p.x,p.z)
			"cam":
				p.set_process(false)
				p.vm.visible=false
				m.g.cam.position=Vector3(float(v[0]),m.g.w.h(float(v[0]),float(v[1]))+float(v[2]),float(v[1]))
				m.g.cam.rotation=Vector3(float(v[4]),float(v[3]),0)
				m.g.cam.fov=float(v[5]) if v.size()>5 else 60.0
			"bot":
				var g=m.g
				var W0=g.w
				var real:=Time.get_ticks_msec()
				var i:=0
				var last:=""
				var deaths:=0
				var downs:=0
				var saves:=0
				var wasd:=false
				while g.over==0 and Time.get_ticks_msec()-real<float(v[0])*1000:
					await get_tree().physics_frame
					i+=1
					if v.size()<2:
						p.hp=maxf(p.hp,60)
						p.pool=maxi(p.pool,60)
					p.stam=1
					if p.alive and p.gasc>.05 and not p.mask and i%60==0: p.input("mask")
					p.shock=0
					p.burn=minf(p.burn,.2)
					var tag:="%s atk%d %d->%d"%[g.stage,g.atk,g.own,g.tgt]+(" B" if g.breach else "")
					if tag!=last or i%900==0:
						last=tag
						print("  %.0f %s | %s / %s | vivi %d/%d perdite %d/%d morti %d a terra %d salvato %d"%[g.t,tag,g.obj[0],g.obj[1],g.count(0),g.count(1),g.lost,g.killed,deaths,downs,saves])
					if not p.alive:
						if p.dy!=null:
							if p.dy.t<.05: downs+=1
							if i%90==0: p.input("jump")
							if p.dy.t>22 and p.dy.end=="": p.input("endself")
						elif p.dead_shown:
							deaths+=1
							p.input("jump")
						wasd=p.dy!=null
						continue
					if wasd:
						wasd=false
						saves+=1
					if p.gr!=null:
						if i%6==0: p.input("melee")
						continue
					var b=null
					var bd:=1e9
					for s in g.sol:
						if s.team==1 and Vector2(s.x-p.x,s.z-p.z).length()<bd:
							bd=Vector2(s.x-p.x,s.z-p.z).length()
							b=s
					p.key={}
					var goal=null
					if b:
						var e=p.eye()
						var see:bool=bd<(60.0 if g.stage=="def" else 24.0) and W0.los(e,Vector3(b.x,b.y+1.2,b.z))
						if see:
							p.yaw=atan2(b.x-p.x,b.z-p.z)
							p.pitch=atan2(b.y+(.7 if b.crouch else 1.15)-e.y,bd)
							p.key.fire=true
							p.key.aim=true
							if i%9==0: p.clickq=true
							if p.mag==0: p.input("reload")
							if bd<1.9: p.input("melee")
						else: goal=Vector2(b.x,b.z)
					if g.stage=="def" and absf(p.z-W0.tc(p.x,g.tgt))>4: goal=Vector2(p.x,W0.tc(p.x,g.tgt))
					elif g.stage=="def" and goal!=null and bd>22: goal=null
					elif g.stage=="att" and g.t<g.zero: goal=Vector2(p.x,W0.tc(p.x,g.own))
					if goal!=null and goal.distance_to(Vector2(p.x,p.z))>1:
						var A:int=W0.node(p.x,p.z)
						var B:int=W0.node(goal.x,goal.y)
						var tx:Vector2=goal
						if A>=0 and B>=0 and A!=B and W0.in_trench(p.x,p.z)>0:
							var n1:int=W0.step_to(A,B)
							var n2:int=W0.step_to(n1,B)
							if n2>=0:
								var N2=W0.nodes[n2]
								var N1=W0.nodes[n1]
								tx=Vector2(N2.x,N2.z) if W0.walk(p.x,p.z,N2.x,N2.z) else Vector2(N1.x,N1.z)
						p.yaw=atan2(tx.x-p.x,tx.y-p.z)
						p.pitch=0
						p.key.fwd=true
						p.key.run=true
						if p.mv<.15 and i%40==0: p.input("jump")
				print("FINE ",g.obj," t %.0f over %d persa %s morti %d"%[g.t,g.over,g.lostg,deaths])
			"wipe": wipe()
			"run": await call(v[0],v.slice(1))
			"calm":
				for s in m.g.sol: s.hp=1e9
				m.g.zero=1e9
				m.g.art.bat=[]
			"die": p.hurt(999,Vector3(p.x,p.y,p.z+2),v[0]=="1")
			"x":
				var e:=Expression.new()
				e.parse(c.substr(2),["g","p","m","w"])
				print(c.substr(2)," = ",e.execute([m.g,p,m,m.g.w],self))
	get_tree().quit()
func wipe():
	for s in m.g.sol.duplicate():
		if s.team==1: m.g.kill(s,Vector3.ZERO)

func parade(v):
	var p=m.g.pl
	var g=m.g
	for s in g.sol.duplicate():
		g.sol.erase(s)
		s.b.queue_free()
	g.art.bat=[]
	g.zero=1e9
	p.x=0.0
	p.z=(g.w.tc(0,1)+g.w.tc(0,-1))*.5
	p.y=g.w.h(p.x,p.z)
	p.yaw=PI
	p.vm.visible=false
	p.set_process(false)
	var ks=v[0].split("+")
	for i in ks.size():
		var x=(i-(ks.size()-1)*.5)*.95
		var s=g._mk(0,x,p.z-2.3,0)
		s.b.queue_free()
		s.b=SBody.new()
		g.add_child(s.b)
		s.b.setup(ks[i],randf())
		s.b.st.y=.35
		s.b.push()
		s.b.gunat=s.b.gunat
		g._give(s,{"uk":"smle","fr":"lebel"}.get(ks[i],"g98"))
		s.b.position=s.pos()
		s.b.play("port" if i%2 else "aim",0)
		s.b.ap.advance(.1)
		g.sol.erase(s)
	g.cam.position=Vector3(0,p.y+float(v[1]),p.z-float(v[2]))
	g.cam.rotation=Vector3(float(v[3]),0,0)
	g.cam.fov=float(v[4])
func glb(v):
	var p=m.g.pl
	var g=m.g
	p.set_process(false)
	p.vm.visible=false
	var y:float=g.w.h(0,60)+1.0
	var i=0
	for n in v[0].split("+"):
		var d:=GLTFDocument.new()
		var s:=GLTFState.new()
		d.append_from_file(v[1].replace("|",":")+n+".glb",s)
		var o:Node3D=d.generate_scene(s)
		var bb:=AABB()
		add_child(o)
		var first:=true
		for q in o.find_children("*","MeshInstance3D",true,false):
			var b:AABB=q.global_transform*q.get_aabb()
			bb=b if first else bb.merge(b)
			first=false
		var k:=1.8/maxf(bb.size.y,.01) if v.size()<3 else float(v[2])/maxf(bb.size.x,maxf(bb.size.y,bb.size.z))
		o.scale=Vector3.ONE*k
		o.position=Vector3(i*1.5,y,58)-bb.position*k*Vector3(0,1,0)-bb.get_center()*k*Vector3(1,0,1)
		i+=1
	g.cam.position=Vector3((i-1)*.75,y+1.05,58+1.5+i*.75)
	g.cam.rotation=Vector3.ZERO
	g.cam.fov=50
func shootgal(v):
	# cinque bersagli in fila, ciascuno colpito in una zona diversa
	var p=m.g.pl
	var g=m.g
	for s in g.sol.duplicate():
		g.sol.erase(s)
		s.b.queue_free()
	for r in g.rag.duplicate():
		r.b.queue_free()
	g.rag.clear()
	g.art.bat=[]
	g.zero=g.t-3
	g.rd=1e9
	g.rt=1e9
	p.x=0.0
	p.z=(g.w.tc(0,1)+g.w.tc(0,-1))*.5
	p.y=g.w.h(p.x,p.z)
	p.yaw=PI
	p.pitch=-.2
	p.vm.visible=false
	var i=0
	for z in v:
		var x=(i-(v.size()-1)*.5)*1.3
		var s=g._mk(1,x,p.z-3.2,0)
		s.st="hold"
		s.nade=0
		s.b.ap.advance(.1)
		var bn=int(z)
		var pw=1.0
		if z.ends_with("x"):
			pw=3.0
		var o=Vector3(x,p.y+1.4,p.z)
		var c=s.b.bone(g._bone_of(bn)).origin+(Vector3(0,.08,0) if bn==2 else (Vector3(0,.12,0) if bn<2 else Vector3.ZERO))
		g.hit(s,bn,c-(c-o).normalized()*.1,(c-o).normalized(),p,false,pw)
		i+=1
func dyn(v):
	var g=m.g
	for r in g.rag:
		if not r.old: print("  corpo z%d agonia %.0f sim %s %s"%[r.bn,r.agony,r.b.sim!=null,r.keys().slice(16)])
	var md=g.sol.filter(func(s):return s.med)
	print("  medici ",md.map(func(s):return "%d %s pat %s d%.0f"%[s.team,s.st,s.pat!=null,Vector2(s.x-g.pl.x,s.z-g.pl.z).length()]))
func bk(v):
	# colpi ripetuti sul bunker piu' vicino alla camera
	var g=m.g
	var q=g.w.blocks[int(v[0])]
	var c=q.bb.get_center()
	print("bunker ",q.x," hp ",q.hp," mt ",q.mt)
	for i in int(v[1]):
		g.boom(c.x+randf_range(-1,1),c.z+randf_range(-1,1),1.05)
		await w(.25)
		print("  hp ",q.hp," blocchi ",g.w.blocks.size())
func col(v):
	var g=m.g
	var x=float(v[0])
	for i in int(v[2]):
		g.boom(x+randf_range(-.5,.5),g.w.tc(x,int(v[1])),1.2)
		await w(.2)
	print("logorio ",g.w.worn)
	print("fondo ",g.w.h(x,g.w.tc(x,int(v[1])))-g.w.floor_y(x,int(v[1]))," percorribile ",g.w.walk(x-4,g.w.tc(x-4,int(v[1])),x+4,g.w.tc(x+4,int(v[1]))))
func bkcam(v):
	var g=m.g
	var q=g.w.blocks[0]
	var c=q.bb.get_center()
	g.pl.set_process(false)
	g.pl.vm.visible=false
	g.cam.position=Vector3(c.x+6,g.w.h(c.x+6,c.z+8)+2.2,c.z+8)
	g.cam.look_at(c)
	g.cam.fov=60
func top(v):
	var g=m.g
	var x=float(v[0])
	var z=g.w.tc(x,int(v[1]))
	g.pl.set_process(false)
	g.pl.vm.visible=false
	g.cam.position=Vector3(x-4.5,g.w.h(x,z-3.5)+2.4,z+3)
	g.cam.look_at(Vector3(x,g.w.h(x,z)+.6,z))
	g.cam.fov=65
func alone(v):
	# campo vuoto, giocatore nella propria trincea, attacco gia' partito
	var g=m.g
	for s in g.sol.duplicate():
		g.sol.erase(s)
		s.b.queue_free()
	g.art.bat=[]
	g.mgs.clear()
	g.zero=g.t-6
	g.wh=3
	g.rd=1e9
	g.rt=1e9
func foe(v):
	var g=m.g
	var p=g.pl
	var s=g._mk(int(v[0]),p.x+float(v[1]),g.w.tc(p.x+float(v[1]),1),0)
	s.st="hold"
	s.ln=1
	s.slot=s.x
	s.gar={"x":s.x,"z":s.z,"t":1e9}
	s.cd=1
	if int(v[0])==0: s.st="storm"
	if v.size()>2: g.fer.medic(s)
	return

func till(v):
	# aspetta tempo di gioco, non reale
	var a=m.g.t
	var r=Time.get_ticks_msec()
	while m.g.t-a<float(v[0]) and Time.get_ticks_msec()-r<30000: await get_tree().physics_frame
func fin(v):
	# il nemico decide di finire il giocatore
	var g=m.g
	for s in g.sol: if s.team==1: s.ex=g.pl.body;s.ext=0.0
func fps(v):
	var n:=0
	var a:=[]
	while n<int(v[0]):
		await get_tree().process_frame
		n+=1
		a.append(get_process_delta_time()*1000)
	a.sort()
	print("ripari ",m.g.w.blocks.size()," frane ",m.g.w.worn.values().count(0.0))
	print("fps medio %.0f, peggior 5%% %.0f, disegni %d"%[1000.0/(a.reduce(func(x,y):return x+y)/a.size()),1000.0/a[int(a.size()*.95)],Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
func close(v):
	var g=m.g
	var r=g.rag[int(v[0])]
	var c=r.b.bone(int(v[1])).origin
	g.pl.set_process(false)
	g.pl.vm.visible=false
	g.cam.position=c+Vector3(float(v[2]),float(v[3]),float(v[4]))
	g.cam.look_at(c)
	g.cam.fov=48
func masks(v):
	var g=m.g
	var i=0
	for c in get_tree().get_nodes_in_group("x"): pass
	for b in g.get_children():
		if b is SBody and b.visible and b.global_position.distance_to(g.cam.global_position)<4:
			var a=BoneAttachment3D.new()
			a.bone_name="head"
			b.sk.add_child(a)
			a.add_child(Gas.mesh(b.kit))
			i+=1
	print("maschere ",i)
func gst(v):
	var g=m.g
	print("gas nubi ",g.gas.puffs.size()," granate ",g.gas.shells.size()," conc %.2f resp %.2f hp %.0f masch %s"%[g.pl.gasc,g.pl.gasd,g.pl.hp,g.pl.mask]," uomini con maschera ",g.sol.filter(func(s):return s.mask).size(),"/",g.sol.size()," fatti cadere ",g.rag.filter(func(r):return r.has("cough")).size())
func force(v):
	var g=m.g
	for i in 200:
		g.gas.plan()
		if g.gas.ev!=null: break
	print("piano ",g.gas.ev)
func rm(v):
	var g=m.g
	var L=g.w.rooms.filter(func(r):return r.get("t","")==v[0] and (r.k<0)==(v[1]=="-"))
	var r=L[int(v[2])] if L.size()>int(v[2]) else L[0]
	var p=g.pl
	p.x=r.x+float(v[3])
	p.z=r.z+float(v[4])*r.s
	p.y=r.f if r.has("f") else g.w.h(p.x,p.z)
	p.yaw=float(v[5])+(PI if r.s<0 else 0.0)
	p.pitch=float(v[6])
	print(r)
func ni(v):
	var g=m.g
	var q=g.w.J.nic[int(v[0])]
	var p=g.pl
	p.x=q.x+float(v[1])
	p.z=q.z+float(v[2])*q.s
	p.y=q.f
	p.yaw=float(v[3])+(PI if q.s<0 else 0.0)
	p.pitch=float(v[4])
	print(q)
func nich(v):
	var g=m.g
	var W0=g.w
	for i in W0.J.nic.size():
		var q=W0.J.nic[i]
		print("nicchia %d x %.1f z %.1f k %d f %.2f terreno %.2f fondo-trincea %.2f mask %d dietro %.2f"%[i,q.x,q.z,int(q.k),q.f,W0.h(q.x,q.z),W0.floor_y(q.x,int(q.k))-1.62,W0.in_trench(q.x,q.z),W0.h(q.x,q.z+q.s*.9)])
func top2(v):
	var g=m.g
	var q=g.w.J.nic[int(v[0])]
	g.pl.set_process(false)
	g.pl.vm.visible=false
	g.cam.position=Vector3(q.x,q.f+float(v[1]),q.z-q.s*float(v[2]))
	g.cam.look_at(Vector3(q.x,q.f+.7,q.z+q.s*.3))
	g.cam.fov=70
func fall2(v):
	# corpi uccisi a mezz'aria e a terra: controlla che si appoggino
	var g=m.g
	var p=g.pl
	for i in int(v[0]):
		var x=p.x+randf_range(-5,5)
		var z=p.z+randf_range(-4,4)
		var s=g._mk(1,x,z,randf()*6)
		s.st="hold"
		g.kill(s,Vector3(randf_range(-1,1),.2,randf_range(-1,1)),0,0,1)
func chk(v):
	var g=m.g
	var n=0
	var fl=0
	var sim=0
	for r in g.rag:
		if r.old or not is_instance_valid(r.b): continue
		n+=1
		var c=r.b.clearance(g.w)
		if r.b.sim: sim+=1
		if c.x>.3: fl+=1
	print("corpi %d sospesi %d ancora in moto %d | armi a terra %d"%[n,fl,sim,g.deb.filter(func(d):return is_instance_valid(d) and d.has_meta("gun")).size()])
func togun(v):
	var g=m.g
	var p=g.pl
	for d in g.deb:
		if is_instance_valid(d) and d.has_meta("gun"):
			p.x=d.global_position.x+.4
			p.z=d.global_position.z
			p.y=g.w.h(p.x,p.z)
			p.yaw=atan2(d.global_position.x-p.x,d.global_position.z-p.z)
			print("arma ",d.get_meta("gun")," carica ",d.get_meta("mag")," a ",p.y)
			return
func surr(v):
	var g=m.g
	var p=g.pl
	var f=Vector2(sin(p.yaw),cos(p.yaw))
	for i in int(v[0]):
		var s=g._mk(1,p.x+f.x*float(v[1])+i*1.2,p.z+f.y*float(v[1]),p.yaw+PI)
		s.st="hold"
		s.gar={"x":s.x,"z":s.z,"t":1e9}
		s.cd=99
func water(v):
	var g=m.g
	var P=g.w.J.get("pools",[])
	print("pozze ",P.size())
	if P.is_empty(): return
	var q=P[int(v[0])%P.size()]
	g.pl.set_process(false)
	g.pl.vm.visible=false
	g.cam.position=Vector3(q[0]+float(v[1]),g.w.h(q[0],q[1])+float(v[2]),q[1]+float(v[3]))
	g.cam.look_at(Vector3(q[0],g.w.h(q[0],q[1]),q[1]))
	g.cam.fov=55
	for i in 26:
		g.w.stain(q[0]+randf_range(-2,2),q[1]+randf_range(-2,2),randf_range(.4,1.2),0,randf_range(.5,1.0),randf_range(.3,1.0))
func sdbg(v):
	var g=m.g
	var p=g.pl
	for s in g.sol:
		if s.team!=1: continue
		var d=Vector2(p.x-s.x,p.z-s.z)
		var l=d.length()
		if l>20: continue
		print("nemico a %.1f m, guarda verso %.2f, vede %s, med %s, st %s"%[l,(sin(s.yaw)*d.x+cos(s.yaw)*d.y)/l,g.w.los(Vector3(s.x,s.y+1.4,s.z),p.eye()),s.med,s.st])
	print("tasto give ",p.key.get("give",false)," give ",p.give," gave ",p.gave)
func hold(v):
	var g=m.g
	var p=g.pl
	var t0=Time.get_ticks_msec()
	while Time.get_ticks_msec()-t0<float(v[0])*1000:
		await get_tree().physics_frame
		for s in g.sol:
			if s.team==1 and Vector2(s.x-p.x,s.z-p.z).length()<14:
				s.yaw=atan2(p.x-s.x,p.z-s.z)
				s.want=s.yaw
				s.aim=true
				s.cd=9
func mgt(v):
	var g=m.g
	var p=g.pl
	var u=g.mgs.filter(func(q):return q.k==int(v[0]))[0]
	p.x=u.x
	p.z=u.z
	p.y=g.w.h(p.x,p.z)
	p.yaw=u.dir
	p._use()
	print("montata ",u.type," mira ",p.mgaim)
func storm(v):
	var g=m.g
	var p=g.pl
	for i in int(v[0]):
		g.boom(p.x+randf_range(-9,9),p.z+randf_range(-9,9),randf_range(.8,1.5))
		await w(.12)
func cross(v):
	# puntino al centro esatto dello schermo, per giudicare la linea di mira
	var c=ColorRect.new()
	c.color=Color(1,0,0)
	c.size=Vector2(3,3)
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.position=Vector2(-1.5,-1.5)
	m.hud.add_child(c)
	var h=ColorRect.new()
	h.color=Color(1,0,0,.35)
	h.size=Vector2(2,220)
	h.set_anchors_preset(Control.PRESET_CENTER)
	h.position=Vector2(-1,-110)
	m.hud.add_child(h)
func sight(v):
	# dove finiscono sullo schermo tacca e mirino rispetto al centro
	var p=m.g.pl
	var cam=m.g.cam
	var sz=get_viewport().get_visible_rect().size
	var R=cam.unproject_position(p.gun.to_global(Vector3(float(v[0]),float(v[1]),float(v[2]))))
	var F=cam.unproject_position(p.gun.to_global(Vector3(float(v[3]),float(v[4]),float(v[5]))))
	print("tacca dx %.1f dy %.1f | mirino dx %.1f dy %.1f | pixel"%[R.x-sz.x/2,R.y-sz.y/2,F.x-sz.x/2,F.y-sz.y/2])
func mire(v):
	# cerca le mire vere nel modello montato: punti alti vicino alla canna
	var p=m.g.pl
	var inv=p.gun.global_transform.affine_inverse()
	var B={}
	for mi in p.gun.find_children("*","MeshInstance3D",true,false):
		var me=mi.mesh
		if me==null: continue
		var t=inv*mi.global_transform
		for si in me.get_surface_count():
			var A=me.surface_get_arrays(si)
			for q in A[Mesh.ARRAY_VERTEX]:
				var w=t*q
				if absf(w.x)>float(v[0]) or w.y<.015: continue
				var k=str(snappedf(w.z,.04))
				if not B.has(k) or w.y>B[k].y: B[k]=w
	var K=B.keys()
	K.sort_custom(func(a,b):return float(a)>float(b))
	var o=[]
	for k in K:
		var w=B[k]
		if w.y>.02: o.append("z%.2f y%.3f x%+.3f"%[w.z,w.y,w.x])
	print(" ".join(o))
func perf(v):
	var a=[]
	var n=0
	while n<int(v[0]):
		await get_tree().process_frame
		n+=1
		a.append([Performance.get_monitor(Performance.TIME_PROCESS)*1000,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000])
	var p=0.0
	var f=0.0
	for e in a:
		p+=e[0]
		f+=e[1]
	print("cpu gioco %.1f ms, fisica %.1f ms, fps %.0f, corpi vivi %d a terra %d"%[p/a.size(),f/a.size(),Engine.get_frames_per_second(),m.g.sol.size(),m.g.rag.size()])
func devmenu(v):
	m.pause()
	await get_tree().process_frame
	if v.size()>0 and v[0]=="1":
		m.god=true
		m._devtext()
func pile(v):
	# mucchio di corpi addosso al giocatore
	var g=m.g
	var p=g.pl
	for i in int(v[0]):
		var s=g._mk(1,p.x+randf_range(-1.2,1.2),p.z-1.2-randf()*1.4,randf()*6)
		s.st="hold"
		g.kill(s,Vector3(randf_range(-.5,.5),0,-.4),0,0,1)
func dev(v):
	# preme una voce del menu sviluppatore
	m.pause()
	await get_tree().process_frame
	for b in m.ui.find_children("*","Button",true,false):
		if v[0] in b.text:
			b.pressed.emit()
			print("premuto: ",b.text)
			await get_tree().process_frame
			return
	print("voce non trovata: ",v[0])
func devst(v):
	print("god %s munizioni %s fermi %s tempo x%.0f | mag %d/%d granate %d hp %.0f"%[m.god,m.ammo,m.frozen,m.tscale,m.g.pl.mag,m.g.pl.pool,m.g.pl.nades_,m.g.pl.hp])
func tscale(v):
	print("tempo del menu x%.0f, motore x%.2f, passi fisica %d"%[m.tscale,Engine.time_scale,Engine.max_physics_steps_per_frame])
func gap(q:Vector3)->float:
	# distanza dal suolo piu' vicino, anche di fianco (parete o ciglio)
	var g=m.g
	var b=q.y-g.w.hs(q.x,q.z)
	for i in 8:
		var a=i*PI/4
		for R in [.22,.42]:
			b=minf(b,sqrt(maxf(0,q.y-g.w.hs(q.x+cos(a)*R,q.z+sin(a)*R))**2+R*R*.5))
	return b
func hang(v):
	var g=m.g
	var n=0
	var bad=[]
	for r in g.rag:
		if not is_instance_valid(r.b) or r.b.sim!=null and r.t<6: continue
		n+=1
		var hp=gap(r.b.bone(0).origin)
		var ch=gap(r.b.bone(2).origin)
		var hd=0.0 if r.b.hide>>2&1 else gap(r.b.bone(4).origin)
		var kn=minf(gap(r.b.bone(SBody.SHL).origin),gap(r.b.bone(SBody.SHR).origin))
		if hp>.36 or ch>.5 or hd>.75:
			bad.append("  senzatesta "+str(r.b.hide>>2&1)+" bac %.2f bus %.2f testa %.2f gin %.2f | vecchio %s sim %s t %.0f ag %.0f dist %.0f trincea %d chiavi %s"%[hp,ch,hd,kn,r.old,r.b.sim!=null,r.t,r.agony,r.b.global_position.distance_to(g.cam.global_position),g.w.in_trench(r.b.bone(0).origin.x,r.b.bone(0).origin.z),r.keys().slice(16)])
	print("SOSPESI %d su %d"%[bad.size(),n])
	for b in bad.slice(0,14): print(b)
func hanglook(v):
	# inquadra il corpo sospeso peggiore
	var g=m.g
	var best=null
	var bv=0.0
	var k=int(v[0])
	var L=[]
	for r in g.rag:
		if not is_instance_valid(r.b) or r.b.sim!=null: continue
		L.append([gap(r.b.bone(0).origin)+.5*gap(r.b.bone(2).origin),r])
	L.sort_custom(func(a,b):return a[0]>b[0])
	if L.size()<=k: return
	var c=L[k][1].b.bone(0).origin
	g.pl.set_process(false)
	g.pl.vm.visible=false
	g.cam.position=Vector3(c.x+2.2,maxf(c.y+1.3,g.w.h(c.x+2.2,c.z+2.2)+.8),c.z+2.2)
	g.cam.look_at(c)
	g.cam.fov=60
	print("peggiore ",k," = %.2f"%L[k][0])
func bake(v):
	# terreno piano, uomini uccisi in pose e direzioni diverse: si salvano le pose distese buone
	var g=m.g
	var W0=g.w
	g.art.bat=[]
	g.zero=1e9
	var cz=(W0.tc(0,1)+W0.tc(0,-1))*.5
	var Y=W0.h(0,cz)
	for s in g.sol.duplicate():
		g.sol.erase(s)
		s.b.queue_free()
	for r in g.rag: r.b.queue_free()
	g.rag.clear()
	for j in range(int((cz-26+200)*4),int((cz+26+200)*4)):
		for i in range(int((-26+100)*4),int((26+100)*4)): W0.H[j*801+i]=Y
	for k in W0.tiles: W0._tile_shape(k,W0.tiles[k])
	g.pl.set_physics_process(false)
	g.pl.set_process(false)
	SBody.rests=[]
	g.cam.position=Vector3(0,Y+3,cz)
	var out=[]
	var an=["idle","sprint","jog","crouch","aim","port"]
	for rd in int(v[0]):
		var L=[]
		for i in 12:
			var x=(i%4-1.5)*4.0
			var z=cz+(i/4-1)*4.0
			var s=g._mk(i%2,x,z,randf()*6.28)
			s.st="hold"
			s.b.play(an[(i+rd)%an.size()],0)
			s.b.ap.advance(randf())
			var a=randf()*6.28
			var d=Vector3(cos(a),0,sin(a))
			var r=g.kill(s,d*randf_range(.3,2.2)+Vector3(0,.2,0),0,0,1,d*randf_range(10,60))
			L.append(r)
		await till([6])
		if v.size()>1:
			g.pl.vm.visible=false
			g.pl.set_process(false)
			g.cam.position=Vector3(0,Y+5.5,cz+9)
			g.cam.look_at(Vector3(0,Y,cz))
			g.cam.fov=65
			await shot("bk%d"%rd)
		for r in L:
			if not is_instance_valid(r.b): continue
			var was=r.b.sim!=null
			if r.b.sim: r.b.freeze()
			if not r.b.lay_.is_empty(): continue
			var mx=0.0
			for b in SBody.RP: mx=maxf(mx,r.b.bone(b).origin.y-Y)
			var hp=r.b.bone(0).origin.y-Y
			var ch=r.b.bone(2).origin.y-Y
			var mn=9.0
			for b in SBody.RP: mn=minf(mn,r.b.bone(b).origin.y-Y)
			if v.size()>1: print("   sim %s bac %.2f bus %.2f testa %.2f max %.2f min %.2f gin %.2f %.2f"%[was,hp,ch,r.b.bone(4).origin.y-Y,mx,mn,r.b.bone(SBody.SHL).origin.y-Y,r.b.bone(SBody.SHR).origin.y-Y])
			if hp>.05 and hp<.24 and ch>.05 and ch<.26 and mx<.44 and mn>-.06: out.append(r.b.rest_data(Y))
			r.b.queue_free()
		g.rag.clear()
		for q in g.deb: q.queue_free()
		g.deb.clear()
		print("giro ",rd," pose buone ",out.size())
	var f=FileAccess.open("res://res/rests.bin",FileAccess.WRITE)
	f.store_var(out)
	f.close()
func med(v):
	# quota di medici nella squadra, seguita per tutta la battaglia
	var g=m.g
	var lo=1.0
	var su=0.0
	var n=0
	var t0=Time.get_ticks_msec()
	while Time.get_ticks_msec()-t0<float(v[0])*1000:
		await get_tree().physics_frame
		if g.pl.alive: g.pl.hp=100
		if Engine.get_physics_frames()%30: continue
		var a=g.sol.filter(func(s):return s.team==0)
		if a.size()<4: continue
		var q=float(a.filter(func(s):return s.med).size())/a.size()
		lo=minf(lo,q)
		su+=q
		n+=1
	print("medici: media %.0f%%, minimo %.0f%%, ora %d su %d, salvati in cura %d, fasciati %d | %s"%[su/n*100,lo*100,g.sol.filter(func(s):return s.team==0 and s.med).size(),g.sol.filter(func(s):return s.team==0).size(),g.sol.filter(func(s):return s.pat!=null).size(),g.rag.filter(func(r):return r.has("stable") and not r.has("bed")).size(),stat()])
func inv(v):
	var seen={}
	for i in m.g.w.J.inst:
		if seen.has(i.kind+str(i.mat.c)): continue
		seen[i.kind+str(i.mat.c)]=1
		var a=null
		print("inst ",i.kind,"|g",i.g,"|n",i.n,"|",i.mat.map," c",i.mat.c," r",i.mat.r," m",i.mat.m," rep",i.mat.rep,"|k",i.k," far",i.far," set",i.settle)
	for x in m.g.w.J.models: print("mod ",x.m," ",x.n)
	for k in m.g.w.meshes: print("mesh ",k," ",m.g.w.meshes[k].get_aabb()," v",m.g.w.meshes[k].surface_get_arrays(0)[0].size())
func face(v):
	# primo piano di un soldato della sfilata
	var g=m.g
	g.cam.position=Vector3(float(v[0]),g.pl.y+float(v[1]),g.pl.z-2.3+float(v[2]))
	g.cam.rotation=Vector3(float(v[3]),float(v[4]) if v.size()>4 else 0.0,0)
	g.cam.fov=float(v[5]) if v.size()>5 else 40.0
	m.hud.visible=false
func inv2(v):
	var W0=m.g.w
	for k in W0.meshes:
		var A=W0.meshes[k].surface_get_arrays(0)
		var U=A[Mesh.ARRAY_TEX_UV]
		print("mesh ",k," ",W0.meshes[k].get_aabb()," v",A[0].size()," uv ",U.slice(0,4) if U else null)
	for K in ["plank","wattle","iron","bag"]:
		for i in W0.J.inst:
			if i.kind!=K: continue
			print(K," far",i.far," cast",i.cast," k",i.k," tot ",W0.J.inst.filter(func(q):return q.kind==K).reduce(func(a,q):return a+q.n,0))
			for d in W0.dyn:
				if d.kind==K:
					for j in 5:
						var t=d.mm.get_instance_transform(j)
						var n=t.basis.z.normalized()
						print("   ",t.origin," scala ",t.basis.get_scale()," n ",n," h dav ",W0.h(t.origin.x+n.x*.5,t.origin.z+n.z*.5)," h die ",W0.h(t.origin.x-n.x*.5,t.origin.z-n.z*.5)," h ",W0.h(t.origin.x,t.origin.z))
					break
			break
func hud0(v): m.hud.visible=false
func boomg(v):
	# granata in mezzo a un gruppo, vista da vicino
	var g=m.g
	var p=g.pl
	p.x=20.0
	p.z=(g.w.tc(20,1)+g.w.tc(20,-1))*.5
	p.y=g.w.h(p.x,p.z)
	m.god=true
	var c=Vector3(p.x,0,p.z-7)
	for i in 5:
		var s=g._mk(1,c.x+(i-2)*1.1,c.z+randf_range(-1,1),0)
		s.st="hold"
		s.nade=0
	g.boom(c.x,c.z,.9)
	g.cam.position=Vector3(c.x+3,g.w.h(c.x+3,c.z+4.5)+1.9,c.z+4.5)
	g.cam.look_at(Vector3(c.x,g.w.h(c.x,c.z)+.2,c.z))
	p.set_process(false)
	p.vm.visible=false
	g.cam.fov=60
func ammot(v):
	# munizioni infinite: conta gli spari veri, non solo il caricatore
	var p=m.g.pl
	m.ammo=v[0]=="1"
	p.mag=5
	var n=0
	for i in 3:
		p.clickq=true
		p.key["fire"]=true
		await till([.1])
		p.key["fire"]=false
		if p.cd>0: n+=1
		await till([1.9])
	print("munizioni infinite %s: spari %d, caricatore da 5 a %d"%[m.ammo,n,p.mag])
func quitspeed(v):
	m.tscale=4.0
	m._devtext()
	var a=Engine.time_scale
	m.quit_()
	print("tempo prima x%.0f, dopo aver lasciato il fronte x%.0f"%[a,Engine.time_scale])
func stamp(v): print("finito ",Time.get_ticks_msec()/1000," s, fps ",Engine.get_frames_per_second())
func weps(v):
	# armi appese davanti alla camera, di profilo
	var g=m.g
	var p=g.pl
	p.set_process(false)
	p.set_physics_process(false)
	p.vm.visible=false
	m.hud.visible=false
	var c=Vector3(0,g.w.h(0,60)+40,60)
	g.cam.position=c
	g.cam.rotation=Vector3(0,PI,0)
	g.cam.fov=40
	for q in get_tree().get_nodes_in_group("wp"): q.queue_free()
	var n=v[0].split("+")
	for i in n.size():
		var o=Game.weapon_node(n[i])
		add_child(o)
		o.add_to_group("wp")
		var bb=Game._gun_box(o)
		var L=maxf(bb.size.z,.3)
		var k=float(v[1])/L
		o.scale=Vector3.ONE*k
		o.rotation=Vector3(.12,PI/2+.18,0)
		o.position=c+Vector3(0,(i-(n.size()-1)*.5)*-float(v[2]),2.0)-o.basis*bb.get_center()
func mats(v):
	for n in v[0].split("+"):
		var o=Game.weapon_node(n)
		for mi in o.find_children("*","MeshInstance3D",true,false):
			for i in mi.mesh.get_surface_count():
				var a=mi.get_active_material(i)
				if a is StandardMaterial3D: print(n," ",mi.name," met %.2f r %.2f "%[a.metallic,a.roughness]," alb ",a.albedo_texture.get_size() if a.albedo_texture else a.albedo_color," nor ",a.normal_texture.get_size() if a.normal_texture else null," orm ",a.roughness_texture!=null,a.metallic_texture!=null," tri ",mi.mesh.surface_get_array_index_len(i)/3," ",mi.mesh.surface_get_primitive_type(i))
				else: print(n," ",mi.name," ",a)
func flt(v):
	# lanciafiamme: colpo al serbatoio da vivo, da morto, granata vicina a un morto
	var g=m.g
	var p=g.pl
	m.god=true
	var z=p.z-9.0
	for k in range(int(v[0]),int(v[0])+1):
		var s=g._mk(1,p.x+(k-1)*9.0,z,PI if k==0 else 0.0)
		s.st="hold"
		s.nade=0
		g._flamer(s)
		s.yaw=PI
		s.want=PI
		s.b.rotation.y=PI
		s.b.ap.advance(.1)
		var r=null
		if k>0:
			r=g.kill(s,Vector3(0,0,-1),0,0,1)
		await till([4.5 if k else .2])
		var q=s if k==0 else r
		var tk=null
		for e in g._tanks(): if is_same(e[1],q): tk=e
		print("caso %d serbatoio presente %s"%[k,tk!=null])
		if tk==null: continue
		if k<2:
			var o=tk[0]+Vector3(0,2.0,2.5)
			g.fire(o,(tk[0]-o).normalized(),p)
		else: g.boom(tk[0].x+1.2,tk[0].z,.5)
		await till([.6])
		if k<2: await shot("fl%d"%k)
		var still=false
		for e in g._tanks(): if is_same(e[1],q): still=true
		print("  dopo il colpo: ancora intero %s, brucia %s"%[still,r!=null and r.burn>0 or g.rag.any(func(x):return x.burn>0)])
func dep(v):
	# deposito: colpi ripetuti fino allo scoppio
	var g=m.g
	var p=g.pl
	m.god=true
	var D=g.w.inter.filter(func(q):return q.t=="deposito" and q.k==1)
	var q=D[0]
	g.pl.set_process(false)
	g.pl.vm.visible=false
	m.hud.visible=false
	p.x=q.x+26
	p.z=q.z+16
	p.y=g.w.h(p.x,p.z)
	g.cam.position=Vector3(q.x+19,g.w.h(q.x+19,q.z+9)+3.5,q.z+9)
	g.cam.look_at(Vector3(q.x,q.y+2.5,q.z))
	g.cam.fov=70
	var n=0
	while not q.has("doom") and n<12:
		g.boom(q.x+randf_range(-1,1),q.z+randf_range(-1,1),.72)
		n+=1
		print("  colpo %d da campagna, resistenza %.2f"%[n,q.hp])
		await till([.5])
	print("in fiamme dopo %d colpi"%n)
	await till([1.2])
	await shot("dp0")
	var a=g.w.inter.size()
	await till([3.2])
	await shot("dp1")
	await till([1.2])
	await shot("dp2")
	await till([5])
	await shot("dp3")
	print("depositi prima %d, dopo %d"%[a,g.w.inter.size()])
func model(v):
	# mostra un modello di carro o cannone sul terreno
	var g=m.g
	g.pl.set_process(false)
	g.pl.set_physics_process(false)
	g.pl.vm.visible=false
	m.hud.visible=false
	for q in get_tree().get_nodes_in_group("wp"): q.queue_free()
	var z=(g.w.tc(0,1)+g.w.tc(0,-1))*.5+float(v[4]) if v.size()>4 else (g.w.tc(0,1)+g.w.tc(0,-1))*.5
	var y=g.w.h(0,z)
	var d=Forge.tank(v[0],g.sc) if v[0] in ["mk1","ca1","a7v"] else Forge.cannon(v[0],g.sc)
	var o=d.root if d.has("root") else d.n
	add_child(o)
	o.add_to_group("wp")
	o.position=Vector3(0,y,z)
	var a=float(v[1])
	var R=float(v[2])
	g.cam.position=Vector3(sin(a)*R,y+float(v[3]),z+cos(a)*R)
	g.cam.look_at(Vector3(0,y+(1.2 if d.has("root") else .7),z))
	g.cam.fov=50
func tk(v):
	# segue un carro: v0 squadra, v1.. angolo, distanza, altezza
	var g=m.g
	for k in g.tanks:
		if k.team==int(v[0]):
			g.pl.set_process(false)
			g.pl.vm.visible=false
			m.hud.visible=false
			var a=k.yaw+float(v[1])
			var R=float(v[2])
			var p=Vector3(k.x+sin(a)*R,0,k.z+cos(a)*R)
			p.y=maxf(g.w.h(p.x,p.z)+1.2,k.y+float(v[3]))
			g.cam.position=p
			g.cam.look_at(Vector3(k.x,k.y+1.1,k.z))
			g.cam.fov=52
			return
func tks(v):
	var g=m.g
	for k in g.tanks: print("carro %s sq %d pos %.0f %.0f linea %.0f vel %.2f hp %.1f/%.1f guasto %s cingoli %s morto %s inclin %.2f"%[k.kind,k.team,k.x,k.z,g.w.tc(k.x,g.tgt),k.v,k.hp,k.D.hp,k.broke,k.trk,k.dead,k.pit])
	for c in g.gn.cans: print("pezzo %s sq %d x %.0f gz %.0f servente %s colpi %d hp %.1f bersaglio %s"%[c.type,c.team,c.x,c.gz,c.gun!=null,c.ammo,c.hp,"carro" if c.q is Tank else ("uomo" if c.q is Sol else str(c.q!=null))])
func cn(v):
	# inquadra un cannone
	var g=m.g
	var c=g.gn.cans[int(v[0])]
	g.pl.set_process(false)
	g.pl.vm.visible=false
	m.hud.visible=false
	var a=c.dir+float(v[1])
	var R=float(v[2])
	var p=Vector3(c.x+sin(a)*R,0,c.gz+cos(a)*R)
	p.y=maxf(g.w.h(p.x,p.z)+.8,c.y+float(v[3]))
	g.cam.position=p
	g.cam.look_at(Vector3(c.x,c.y-.2,c.gz))
	g.cam.fov=52
func offs(v): print("comandanti: miei %d, loro %d, medici %d su %d"%[m.g.cm.count(0),m.g.cm.count(1),m.g.sol.filter(func(s):return s.team==0 and s.med).size(),m.g.count(0)])
func cmt(v):
	# comandante: conta, apre la carta, chiede il tiro, misura dove cade
	var g=m.g
	var p=g.pl
	m.god=true
	print("comandanti: miei %d, loro %d"%[g.cm.count(0),g.cm.count(1)])
	p.input("map")
	g.cm.sel=1
	p.sheet.c=Vector2(10,g.w.tc(10,-1))
	await till([.4])
	await shot("cm1")
	var n0=0
	p.input("fire")
	await till([.2])
	p.input("fire")
	print("restano ",g.cm.stock[0]," linea occupata %.0f s"%g.cm.wait[0])
	p.input("fire")
	await till([1])
	await shot("cm2")
	p.input("map")
	print("carta chiusa ",p.sheet==null)
	var hit=[]
	var seen={}
	var t0=g.t
	while g.t-t0<26:
		await get_tree().physics_frame
		for s in g.art.sh:
			if s.t<.1 and absf(s.p.x-10)<30 and absf(s.p.z-g.w.tc(10,-1))<30 and not seen.has(s.p):
				seen[s.p]=1
				hit.append(Vector2(s.p.x-10,s.p.z-g.w.tc(10,-1)).length())
	print("colpi caduti entro 30 m: %d, distanza media %.0f m"%[hit.size(),hit.reduce(func(a,b):return a+b,0.0)/maxf(1,hit.size())])
func cant(v):
	# il giocatore usa il cannone contro un carro
	var g=m.g
	var p=g.pl
	m.god=true
	var c=g.gn.cans.filter(func(c):return c.team==0 and c.small==(v[0]=="1"))[0]
	p.x=c.px
	p.z=c.z
	p.y=g.w.h(p.x,p.z)
	await till([.2])
	print("invito: ",p.prompt)
	p.input("use")
	var f=Vector2(sin(c.dir),cos(c.dir))
	var k=g.tanks.filter(func(k):return k.team==1)[0]
	k.x=c.x+f.x*60
	k.z=c.gz+f.y*60
	k.yaw=c.dir+PI
	k._support(1,true)
	p.input("aim")
	var n=0
	await till([.4])
	while not k.dead and n<16:
		var t=k.position+Vector3(0,1.3,0)
		var L=Vector2(t.x-c.x,t.z-c.gz).length()
		p.yaw=atan2(t.x-c.x,t.z-c.gz)
		p.pitch=atan2(t.y-c.y,L)+g.gn._drop(c,L)
		await till([.5])
		if c.rlt<=0:
			p.key["fire"]=true
			await till([.12])
			p.key["fire"]=false
			n+=1
			if n==1: await shot("cn%s"%v[0])
			await till([.5])
			if n==2: await shot("ck%s"%v[0])
	print("%s: carro %s dopo %d colpi, corazza %.1f"%[c.name,"distrutto" if k.dead else "ancora vivo",n,k.hp])
	await till([1.2])
	await shot("cd%s"%v[0])
	p.input("use")
	await till([.2])
	print("sceso ",p.seat==null," mano ",p.vm.visible)
func drive(v):
	var g=m.g
	var p=g.pl
	m.god=true
	g.zero=g.t-3
	var k=g.tanks.filter(func(k):return k.team==0)[0]
	var e=k.global_transform*k.D.door
	p.x=e.x
	p.z=e.z
	p.y=g.w.h(p.x,p.z)
	await till([.2])
	print("invito: ",p.prompt)
	p.input("use")
	var a=Vector2(k.x,k.z)
	p.key["fwd"]=true
	await till([1])
	await shot("dr1")
	p.key["fire"]=true
	await till([.35])
	await shot("dr2")
	p.key["fire"]=false
	await till([12])
	print("percorsi %.1f m in 13 s, arma %s"%[Vector2(k.x,k.z).distance_to(a),k.D.guns[k.sel].name])
	p.key["fwd"]=false
	p.input("knife")
	p.input("knife")
	p.key["fire"]=true
	await till([.5])
	await shot("dr3")
	p.key["fire"]=false
	print("arma ",k.D.guns[k.sel].name," hud ",p.hud())
	p.input("use")
	await till([.6])
	await shot("dr4")
	print("sceso ",p.seat==null," distanza dallo scafo %.1f"%k.dist(Vector3(p.x,p.y+1,p.z)))
func menu2(v):
	m.quit_()
	m.brief(v[0])
	await get_tree().process_frame
func shl(v):
	var g=m.g
	var p=g.pl
	m.god=true
	var c=g.gn.cans.filter(func(c):return c.team==0 and not c.small)[0]
	var f=Vector2(sin(c.dir),cos(c.dir))
	var k=g.tanks.filter(func(k):return k.team==1)[0]
	k.x=c.x+f.x*60
	k.z=c.gz+f.y*60
	k.yaw=c.dir+PI
	k._support(1,true)
	var o=c.arm.global_position
	var t=k.position+Vector3(0,1.3,0)
	print("canna ",o," carro ",t," avanti canna ",c.arm.global_basis.z," y dichiarata ",c.y)
	for a in [-.02,-.01,0.0,.01,.02]:
		c.yaw=c.dir
		c.pit=atan2(t.y-o.y,60.0)+a
		c.kick=0
		g.gn._point(c)
		var d=c.arm.global_basis.z.normalized()
		var b=g.ray(o+d*2.2,d,200,p)
		print("  alzo %.3f dir %s -> "%[c.pit,d],{} if b==null else {"t":b.t,"carro":b.has("tk"),"terra":b.has("g"),"uomo":b.has("s"),"dep":b.has("dep")})
func usec(f:Callable,n:int)->float:
	var t=Time.get_ticks_usec()
	for i in n: f.call()
	return float(Time.get_ticks_usec()-t)/n
func prof(v):
	var g=m.g
	var W0=g.w
	for k in g.tanks:
		if k.dead: continue
		print("carro %s: passo %.0f us, appoggio %.0f, pattini %.0f, schiaccia %.0f, armi %.0f"%[k.kind,usec(func():k.step(.0001),20),usec(func():k._support(.001),20),usec(func():k._shoes(0),20)*2,usec(func():k._crush(),4),usec(func():k._arms(.0001),20)])
	print("cannoni %.0f us, serventi %.0f, comandanti %.0f, depositi %.0f, artiglieria %.0f"%[usec(func():g.gn.update(.0001),30),usec(func():g.gn._crews(),10),usec(func():g.cm.update(.0001),30),usec(func():g._depots(.0001),30),usec(func():g.art.update(.0001),30)])
	var a=Vector3(5,W0.h(5,20)+1.5,20)
	var b=Vector3(-20,W0.h(-20,-40)+1.5,-40)
	var d=(b-a).normalized()
	print("vista %.0f us, raggio %.0f us, carri per raggio %.0f"%[usec(func():W0.los(a,b),100),usec(func():g.ray(a,d,70,null),100),usec(func():
		for k in g.tanks: k.hit_ray(a,d,70),100)])
	var s=0.0
	for q in g.sol.slice(0,40): s+=usec(func():g._think(q,.0001),3)
	print("pensiero di un soldato in media %.0f us; corpi %.0f us; fuoco %.0f"%[s/minf(40,g.sol.size()),usec(func():g._bodies(.0001),5),usec(func():g.fire_.update(.0001),5)])
	print("schegge %d, dyn %d, inter %d"%[g.deb.size(),W0.dyn.size(),W0.inter.size()])
func offp(v):
	var g=m.g
	var s=g.sol.filter(func(s):return s.team==0 and s.cmd)[0]
	g.pl.set_process(false)
	g.pl.vm.visible=false
	m.hud.visible=false
	s.yaw=0.0
	s.want=0.0
	s.b.rotation.y=0
	m.frozen=true
	g.cam.position=Vector3(s.x+.5,s.y+1.5,s.z+1.5)
	g.cam.look_at(Vector3(s.x,s.y+1.25,s.z))
	g.cam.fov=60
# ---------------- banco per la grafica: inquadrature ripetibili e misure
func rng(v): seed(int(v[0]))
func still(v):
	# scena immobile e ripetibile: niente artiglieria, nemici fermi, nessuna interfaccia
	var g=m.g
	m.frozen=true
	g.zero=1e9
	g.art.bat=[]
	g.art.sh.clear()
	g.farT=1e9
	for s in g.sol: s.hp=1e9
	m.hud.visible=false
	g.pl.lens=0
	g.pl.dirt=0
	g.pl.shake=0
	g.pl.shock=0
func view(v):
	# x, z (L1 = linea), altezza sul suolo, direzione, inclinazione, campo
	var g=m.g
	var p=g.pl
	p.set_process(false)
	p.set_physics_process(false)
	p.vm.visible=false
	var x=float(v[0])
	var z=g.w.tc(x,int(v[1].substr(1))) if v[1][0]=="L" else float(v[1])
	p.x=x
	p.z=z
	p.y=g.w.h(x,z)
	g.cam.position=Vector3(x,g.w.h(x,z)+float(v[2]),z)
	g.cam.rotation=Vector3(float(v[4]),float(v[3])+PI,0)
	g.cam.fov=float(v[5]) if v.size()>5 else 62.0
func mates(v):
	# un gruppo di compagni in posa davanti alla camera
	var g=m.g
	var c=g.cam.global_position
	var f=-g.cam.global_basis.z
	f.y=0
	f=f.normalized()
	var r=Vector3(-f.z,0,f.x)
	var A=["port","aim","idle","crouch"]
	for i in 4:
		var q=c+f*(2.1+i*.75)+r*((i-1.4)*.95)
		var s=g._mk(0 if i!=2 else 1,q.x,q.z,atan2(-f.x,-f.z)+(i-1.5)*.35)
		s.b.st.x=[.12,.55,.83,.30][i]
		s.b.push()
		s.b.position=Vector3(q.x,g.w.h(q.x,q.z),q.z)
		s.b.rotation.y=s.yaw
		s.b.play(A[i],0)
		s.b.ap.advance(.3)
		g.sol.erase(s)
func boomt(v):
	# esplosione vista a tempi fissi: potenza, prefisso
	var g=m.g
	var c=g.cam.global_position-g.cam.global_basis.z*float(v[2])
	var y=g.w.h(c.x,c.z)
	g.boom(c.x,c.z,float(v[0]))
	var t0=g.t
	for e in [.07,.30,.9,2.4,6.0]:
		while g.t-t0<e: await get_tree().physics_frame
		await shot("%s_%03d"%[v[1],int(e*100)])
func bench(v):
	# fotogrammi, tempo CPU, tempo GPU, memoria video
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var r=get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(r,true)
	for i in 40: await get_tree().process_frame
	var a=[]
	var gpu=0.0
	var cpu=0.0
	var n=int(v[1])
	for i in n:
		await get_tree().process_frame
		a.append(get_process_delta_time()*1000)
		gpu+=RenderingServer.viewport_get_measured_render_time_gpu(r)
		cpu+=RenderingServer.viewport_get_measured_render_time_cpu(r)
	var su=0.0
	for e in a: su+=e
	a.sort()
	print("MISURA %s fps %.1f p5 %.1f gpu %.2f cpur %.2f fisica %.1f vram %d disegni %d vivi %d corpi %d"%[v[0],1000.0*n/su,1000.0/a[int(n*.95)],gpu/n,cpu/n,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),m.g.sol.size(),m.g.rag.size()])
func out3(v):
	# muore il giocatore, vista da fuori: v0 modo, v1 prefisso
	var g=m.g
	var p=g.pl
	m.terza=true
	p.hp=100
	if v[0]=="fin": p._down(Vector3(p.x,p.y,p.z-6),false,1,0)
	elif v[0]=="gran": g.boom(p.x+1.2,p.z,.9)
	else: p.hurt(400,Vector3(p.x,p.y,p.z-6),false,1,1.0)
	for t in [.4,1.5,4.0]:
		await till([t if t<1 else t-.4])
		await shot(v[1]+str(int(t*10)))
	print("vivo %s in fin di vita %s da fuori %s camera a %.1f m"%[p.alive,p.dy!=null,p.outside(),g.cam.global_position.distance_to(p.body.b.bone(2).origin) if p.body!=null else -1.0])
func gpu(n:int)->float:
	var r=get_viewport().get_viewport_rid()
	for i in 24: await get_tree().process_frame
	var s=0.0
	for i in n:
		await get_tree().process_frame
		s+=RenderingServer.viewport_get_measured_render_time_gpu(r)
	return s/n
func sw(v):
	# costo di ogni effetto tolto da solo dalla scena completa
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	var g=m.g
	var e:Environment=g.env.env
	var s:DirectionalLight3D=g.env.sun
	var vp=get_viewport()
	var gr=[]
	var cl=[]
	var bags=[]
	var wat=[]
	for q in g.w.carpets: gr.append(q)
	for c in g.w.get_children():
		if c is MultiMeshInstance3D and c.material_override==g.w.mats_kind.get("bag"): bags.append(c)
		if c is MultiMeshInstance3D and c.material_override is ShaderMaterial and c.material_override.get_meta("kind",-1)==6: wat.append(c)
		if c is MultiMeshInstance3D and c.material_override is ShaderMaterial:
			var p=c.material_override.shader.resource_path
			if "grass" in p: gr.append(c)
			if "clod" in p: cl.append(c)
	var ter=g.w.get_children().filter(func(c):return c is MeshInstance3D and c.material_override==g.w.tmat)
	var flat=StandardMaterial3D.new()
	var b0=await gpu(60)
	print("COSTO %s completo %.2f ms"%[v[0],b0])
	var ad=s.light_angular_distance
	var T=[
		["ombre_contatto",func(on):s.shadow_contact_shadows_allow=on],
		["foschia_bassa",func(on):
			if g.mist: g.mist.visible=on],
		["ssr",func(on):e.ssr_enabled=on],
		["ssao",func(on):e.ssao_enabled=on],
		["nebbia_vol",func(on):e.volumetric_fog_enabled=on],
		["glow",func(on):e.glow_enabled=on],
		["taa",func(on):vp.use_taa=on],
		["penombra_pcss",func(on):s.light_angular_distance=ad if on else 0.0],
		["ombre_sole",func(on):s.shadow_enabled=on],
		["erba",func(on):
			for c in gr: c.visible=on],
		["sacchi",func(on):
			for c in bags: c.visible=on],
		["graticcio",func(on):
			for c in wat: c.visible=on],
		["zolle",func(on):
			for c in cl: c.visible=on],
		["shader_terreno",func(on):
			for c in ter: c.material_override=g.w.tmat if on else flat],
		["soldati",func(on):
			for q in g.sol: q.b.visible=on],
		["passaggio_finale",func(on):m.post.visible=on],
		["terreno_senza_ombra",func(on):
			for c in ter: c.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF],
		["scala_077_fsr2",func(on):
			vp.use_taa=on
			vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR if on else Viewport.SCALING_3D_MODE_FSR2
			vp.scaling_3d_scale=1.0 if on else .77]]
	for q in T:
		q[1].call(false)
		var a=await gpu(50)
		q[1].call(true)
		print("COSTO %s %s %.2f ms"%[v[0],q[0],b0-a])
func fire2(v):
	# lanciafiamme del giocatore e pozze di fuoco
	var p=m.g.pl
	m.god=true
	p.key["fire"]=true
	await till([1.4])
	await shot(v[0]+"a")
	p.key["fire"]=false
	await till([1.6])
	await shot(v[0]+"b")
func stress(v):
	# dieci esplosioni vicine: quanto pesa sulla scheda
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var r=get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(r,true)
	var c=m.g.cam.global_position-m.g.cam.global_basis.z*14
	var mx=0.0
	var su=0.0
	var n=0
	for i in 10:
		m.g.boom(c.x+randf_range(-6,6),c.z+randf_range(-6,6),.75)
		for k in 14:
			await get_tree().process_frame
			var q=RenderingServer.viewport_get_measured_render_time_gpu(r)
			mx=maxf(mx,q)
			su+=q
			n+=1
	await shot(v[0])
	print("BOMBARDAMENTO gpu media %.1f massima %.1f ms"%[su/n,mx])
func onlyme(v):
	var g=m.g
	m.god=true
	m.frozen=true
	g.zero=1e9
	g.art.bat=[]
	g.farT=1e9
	for s in g.sol.duplicate():
		g.sol.erase(s)
		s.b.queue_free()
	for c in g.gn.cans: c.hp=0
	for k in g.tanks: k.dead=true
func flash(v):
	m.g.pl.clickq=true
	await get_tree().physics_frame
	await get_tree().process_frame
	await shot(v[0]+"0")
	await get_tree().process_frame
	await shot(v[0]+"1")
	await till([.25])
	await shot(v[0]+"2")
func pan(v):
	# camera che gira a 40 gradi al secondo: v0 file, v1 antialiasing (taa, fsr, msaa, smaa)
	var vp=get_viewport()
	var c=m.g.cam
	vp.use_taa=v[1] in ["taa","msaa"]
	vp.msaa_3d=Viewport.MSAA_2X if v[1]=="msaa" else Viewport.MSAA_DISABLED
	vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_SMAA if v[1]=="smaa" else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR2 if v[1]=="fsr" else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale=float(v[2]) if v.size()>2 else 1.0
	for i in 30: await get_tree().process_frame
	await shot(v[0]+"_f")
	var y=c.rotation.y
	for i in 30:
		c.rotation.y=y-.35+i*.0117
		await get_tree().process_frame
	await shot(v[0]+"_m")
	c.rotation.y=y
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),true)
	print("AA %s %.2f ms"%[v[1],await gpu(60)])
func corsa(v):
	# soldati che attraversano la vista di corsa davanti al fumo di una granata
	var g=m.g
	m.god=true
	var c=g.cam.global_position-g.cam.global_basis.z*7.0
	var L=[]
	for i in 4:
		var s=g._mk(1,c.x-3.5+i*1.6,c.z+randf_range(-1,1),0)
		s.b.play("sprint")
		L.append(s.b)
		g.sol.erase(s)
	g.boom(c.x+2,c.z-9,.75)
	for i in 50:
		for b in L: b.global_position+=g.cam.global_basis.x*.075
		await get_tree().process_frame
	await shot(v[0])
func gi(v):
	# SDFGI: prima e dopo, con costo, e dopo un cratere nuovo
	var e:Environment=m.g.env.env
	var r=get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(r,true)
	await shot(v[0]+"0")
	print("GI spenta %.2f ms"%[await gpu(60)])
	e.sdfgi_enabled=true
	e.sdfgi_use_occlusion=true
	e.sdfgi_min_cell_size=.2
	e.sdfgi_bounce_feedback=.4
	for i in 160: await get_tree().process_frame
	await shot(v[0]+"1")
	print("GI accesa %.2f ms"%[await gpu(60)])
func albero(v):
	# primo piano del tronco alto piu' vicino
	var b=null
	for c in m.g.w.get_children():
		if c is MultiMeshInstance3D and c.material_override is ShaderMaterial and c.material_override.get_meta("kind",-1)==5: 
			var t=c.multimesh.get_instance_transform(0)
			var h=c.multimesh.mesh.get_aabb().size.y
			if b==null or h>b[1]: b=[t.origin,h,c.multimesh.mesh.get_aabb()]
	print("ALBERO ",b)
	var cam=m.g.cam
	m.g.pl.set_process(false)
	m.g.pl.set_physics_process(false)
	m.g.pl.vm.visible=false
	cam.position=b[0]+Vector3(3,b[1]*.55,b[1]*1.3)
	cam.look_at(b[0]+Vector3(0,b[1]*.5,0))
	cam.fov=60
	await till([1.0])
	await shot(v[0])
func scatto(v):
	# fotogramma peggiore prima e durante la prima esplosione
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var a=0.0
	for i in 60:
		var t=Time.get_ticks_usec()
		await get_tree().process_frame
		a=maxf(a,(Time.get_ticks_usec()-t)/1000.0)
	for k in 3:
		var c=m.g.cam.global_position-m.g.cam.global_basis.z*(16+k*3)
		var b=0.0
		m.g.boom(c.x,c.z,.75)
		for i in 60:
			var t=Time.get_ticks_usec()
			await get_tree().process_frame
			b=maxf(b,(Time.get_ticks_usec()-t)/1000.0)
		print("SCATTO esplosione %d: %.1f ms, a riposo %.1f"%[k+1,b,a])
func avvio(v):
	var p=ProjectSettings.globalize_path("res://override.cfg")
	m.test=false
	var q=m.qn
	for k in ["bassa","massima","media","alta"]:
		m.qn=k
		m._avvio()
		print("AVVIO %s override %s"%[k,FileAccess.file_exists(p)])
	m.qn=q
	m.test=true
func vista(v):
	# quanto stacca dallo sfondo un nemico in piedi: differenza di luminosita' con e senza di lui, per pixel di sagoma
	var g=m.g
	var cam=g.cam
	var out=""
	m.hud.visible=false
	var x0=float(v[0])
	var z0=float(v[1])
	var dirz=float(v[2])
	g.pl.set_process(false)
	g.pl.set_physics_process(false)
	g.pl.vm.visible=false
	for D in [40.0,70.0,100.0,130.0]:
		var best=0.0
		var acc=0.0
		var n=0
		for dx in [-12.0,0.0,12.0]:
			var c=Vector3(x0,g.w.h(x0,z0)+6.0,z0)
			var p=Vector3(x0+dx,0,z0+dirz*D)
			p.y=g.w.h(p.x,p.z)
			cam.position=c
			cam.look_at(p+Vector3(0,.9,0))
			cam.fov=20.0
			var s=g._mk(1,p.x,p.z,0)
			g.sol.erase(s)
			s.b.global_position=p
			await till([.9])
			var a=get_viewport().get_texture().get_image()
			if OS.get_environment("VOUT")!="" and dx==0.0 and D in [70.0,100.0]: a.save_jpg("%s/%s_%d.jpg"%[OS.get_environment("VOUT"),v[3],int(D)])
			s.b.visible=false
			await till([.9])
			var b=get_viewport().get_texture().get_image()
			await till([.3])
			var b2=get_viewport().get_texture().get_image()
			var top=cam.unproject_position(p+Vector3(0,1.75,0))
			var bot=cam.unproject_position(p)
			var h=bot.y-top.y
			var sm=0.0
			var ns=0.0
			for yy in range(int(top.y-h*.1),int(bot.y)):
				for xx in range(int(top.x-h*.3),int(top.x+h*.3)):
					var l=a.get_pixel(xx,yy).get_luminance()
					var q=b.get_pixel(xx,yy).get_luminance()
					sm+=absf(l-q)
					ns+=absf(b2.get_pixel(xx,yy).get_luminance()-q)
			acc+=(sm-ns)/(h*h*.22)
			n+=1
			s.b.queue_free()
		out+=" %dm %.3f"%[int(D),acc/n]
	print("VISTA "+v[3]+out)
func vistab(v):
	# quale effetto toglie contrasto a un nemico a 70 metri
	var g=m.g
	var cam=g.cam
	var e:Environment=g.env.env
	m.hud.visible=false
	g.pl.set_process(false)
	g.pl.set_physics_process(false)
	g.pl.vm.visible=false
	var p=Vector3(0,0,-40)
	p.y=g.w.h(p.x,p.z)
	cam.position=Vector3(0,g.w.h(0,30)+6.0,30)
	cam.look_at(p+Vector3(0,.9,0))
	cam.fov=20.0
	var s=g._mk(1,p.x,p.z,0)
	g.sol.erase(s)
	s.b.global_position=p
	g.set_process(false)
	var dn=e.fog_density
	var ex=e.tonemap_exposure
	var su=g.env.sun.light_energy
	for T in [["niente",func(_o):pass],["nebbia",func(o):e.fog_density=dn if o else 0.0],["volumetrica",func(o):e.volumetric_fog_enabled=o],["bagliore",func(o):e.glow_enabled=o],["aerea",func(o):e.fog_aerial_perspective=.22 if o else 0.0],["scatter",func(o):e.fog_sun_scatter=.05*1.0 if o else 0.0],["espos_-20%",func(o):e.tonemap_exposure=ex*(1.0 if o else .8)],["foschia",func(o):g.mist.visible=o],["sole_-25%",func(o):g.env.sun.light_energy=su*(1.0 if o else .75)]]:
		T[1].call(false)
		s.b.visible=true
		await till([.8])
		var a=get_viewport().get_texture().get_image()
		s.b.visible=false
		await till([.8])
		var b=get_viewport().get_texture().get_image()
		var top=cam.unproject_position(p+Vector3(0,1.75,0))
		var bot=cam.unproject_position(p)
		var h=bot.y-top.y
		var sm=0.0
		var gr=0.0
		var n=0
		for yy in range(int(top.y),int(bot.y)):
			for xx in range(int(top.x-h*.25),int(top.x+h*.25)):
				var q=b.get_pixel(xx,yy).get_luminance()
				sm+=absf(a.get_pixel(xx,yy).get_luminance()-q)
				gr+=q
				n+=1
		print("SENZA %s contrasto %.3f sfondo %.2f"%[T[0],sm/(h*h*.22),gr/n])
		T[1].call(true)
func audio(v):
	# registra davvero l'uscita: livello di ogni arma, vicina, a 100 e a 250 metri, piu' cannoni e granate
	var g=m.g
	var sn=g.snd
	var rec=AudioEffectRecord.new()
	AudioServer.add_bus_effect(0,rec)
	AudioServer.set_bus_volume_db(0,0)
	for k in sn.loops: sn.loops[k].stop()
	g.set_process(false)
	g.set_physics_process(false)
	g.pl.set_process(false)
	g.pl.set_physics_process(false)
	sn.deaf(0)
	await get_tree().create_timer(.6).timeout
	var c=g.cam.global_position
	var L=[]
	for w0 in (sn.GUN if v.size()<1 else []): L.append([w0,sn.GUN[w0],.86])
	for n in (["bma","bmb","bmc","c37","c57","c77","rack","bolt"] if v.size()>0 else []): L.append([n,n,1.0])
	for e in L:
		var o=""
		for D in [0,8,100,250]:
			for p in sn.pool: p.stop()
			for p in sn.pp: p.stop()
			await get_tree().create_timer(.12).timeout
			rec.set_recording_active(true)
			sn.play(e[1],null if D==0 else c+Vector3(0,0,-D),e[2],1.0,20)
			await get_tree().create_timer(.5+D/343.0).timeout
			rec.set_recording_active(false)
			var r=rec.get_recording()
			var pk=0.0
			if r:
				var d=r.data
				for i in range(0,d.size()-1,2): pk=maxf(pk,absf(d.decode_s16(i))/32768.0)
			o+=" %s %.3f"%[["prima persona","8 m","100 m","250 m"][[0,8,100,250].find(D)],pk]
		print("AUDIO %-10s%s"%[e[0],o])
func gara(v):
	# il giocatore spara: il suono parte?
	var p=m.g.pl
	var a=m.g.snd.played.duplicate()
	p.gate=0
	p.clickq=true
	for i in 6: await get_tree().physics_frame
	for k in m.g.snd.played:
		if m.g.snd.played[k]!=a.get(k,0): print("SPARO suono ",k)
func ferite(v):
	var g=m.g
	var p=g.pl
	m.god=false
	for t in [["leg_",2],["arm_",2]]:
		p.leg_=0
		p.arm_=0
		p.hp=60
		p.set(t[0],t[1])
		p.key["fwd"]=true
		var lo=1e9
		var hi=-1e9
		var sl=1e9
		var sh=-1e9
		for i in 150:
			await get_tree().process_frame
			lo=minf(lo,g.cam.rotation.z)
			hi=maxf(hi,g.cam.rotation.z)
			sl=minf(sl,p.swy.x)
			sh=maxf(sh,p.swy.x)
			if i==90: await shot(v[0]+t[0])
		p.key["fwd"]=false
		print("FERITA %s rollio %.3f rad, fucile %.3f rad, arma %s, sdraiato %s, fasce %d"%[t[0],hi-lo,sh-sl,p.wpn,p.wp,p.fasce])
		p.input("heal")
		await get_tree().create_timer(3.0).timeout
		print("   dopo la fascia: gamba %d braccio %d vita %d fasce %d"%[p.leg_,p.arm_,p.hp,p.fasce])
	p.hp=40
	p.arm_=2
	p.fasce=0
	p.input("heal")
	await get_tree().create_timer(3.0).timeout
	print("   senza fasce: braccio %d vita %d"%[p.arm_,p.hp])
func testa(v):
	# visibilita' della testa: occhi, fuori, corpo rimasto
	var g=m.g
	var p=g.pl
	m.god=false
	m.terza=false
	p._down(Vector3(p.x,p.y,p.z-6),false,1,0)
	await till([1.0])
	var r=p.body
	print("TESTA dagli occhi %s"%r.b.heads[0].visible)
	m.terza=true
	await till([2.5])
	print("TESTA da fuori %s elmo %s"%[r.b.heads[0].visible,r.b.helmet.visible])
	m.hud.visible=false
	await shot(v[0])
	p._final("Morto per le ferite")
	m.terza=false
	await till([.5])
	p.spawn()
	await till([.3])
	print("TESTA corpo rimasto %s, giocatore vivo %s"%[r.b.heads[0].visible,p.alive])
func campagna(v):
	# tutta la campagna: v0 = vinci oppure perdi. Le ondate combattono davvero, le fasi si forzano solo alla fine
	var g=m.g
	var p=g.pl
	m.god=true
	var st=func(): return "%s atk %d da %d a %d, nemici %d, riserva %d, t %d"%[g.stage,g.atk,g.own,g.tgt,g.count(1),int(g.res),int(g.t)]
	var clear=func():
		g.breach=true
		p.x=0.0
		p.z=g.w.tc(0,g.tgt)
		p.y=g.w.h(p.x,p.z)
		g.dev_wipe()
	print("CAMP inizio ",st.call())
	g.t=maxf(g.t,g.zero+5)
	var n=0
	while g.stage=="att" and n<600:
		clear.call()
		n+=1
		await get_tree().physics_frame
	print("CAMP presa ",st.call())
	var K=g.tgt
	var mind=1e9
	var inv=0
	var mw=0
	var t0=g.t
	var T1=g.zero+(130 if v[0]=="vinci" else 40)
	while g.stage=="def" and g.tgt==K and g.t<T1:
		p.x=0.0
		p.z=g.w.tc(0,g.tgt)
		p.y=g.w.h(p.x,p.z)
		await get_tree().physics_frame
		mw=maxi(mw,g.wave)
		for s in g.sol:
			if s.team==1:
				mind=minf(mind,absf(s.z-g.w.tc(s.x,K)))
				if absf(s.z-g.w.tc(s.x,K))<3: inv=maxi(inv,1)
	print("CAMP contrattacco linea %d: ondate %d, arrivati a %.1f m, entrati %s, tenuta %.2f, %s"%[K,mw,mind,inv>0,g.grip,st.call()])
	if v[0]=="vinci":
		n=0
		while g.stage=="def" and n<4000:
			g.wave=g.waves.size()
			g.aq=0
			g.dev_wipe()
			n+=1
			await get_tree().physics_frame
		print("CAMP respinto ",st.call())
		var far=0.0
		for s in g.sol:
			if s.team==1: far=maxf(far,absf(s.z-g.w.tc(s.x,g.tgt)))
		print("CAMP difensori appostati %d, il piu' lontano dalla linea %.1f m"%[g.count(1),far])
		g.t=maxf(g.t,g.zero+5)
		n=0
		while g.over==0 and n<900:
			clear.call()
			n+=1
			await get_tree().physics_frame
		print("CAMP fine: vinta %s, %s"%[not g.lostg,g.obj[0]])
	else:
		for giro in 2:
			var k0=g.tgt
			n=0
			while g.over==0 and g.tgt==k0 and n<4000:
				p.z=g.w.tc(0,2)
				p.x=0.0
				p.y=g.w.h(p.x,p.z)
				if g.t>g.zero+1 and g.wave==0: g.wave=1
				g.grip=0.0
				if g.t>g.zero+1:
					for s in g.sol.duplicate():
						if s.team==0: g.kill(s,Vector3.UP,0,0,1)
				if k0==1: p.z=g.w.tc(0,1)+30
				n+=1
				await get_tree().physics_frame
			print("CAMP caduta la %d: "%k0,st.call()," finita ",g.over," persa ",g.lostg)
	m.end() if g.over==0 else g.ui.end()
	print("CAMP testo: ",m.L.at.text," | ",m.L.af.text.left(120))
func lamenti(v):
	if v.size()>1: seed(int(v[1]))
	# battaglia vera per v0 secondi di gioco: voci di dolore al minuto e durata dell'agonia
	var g=m.g
	m.god=true
	g.t=maxf(g.t,g.zero+20)
	var a=g.snd.played.duplicate()
	var t0=g.t
	var on={}
	var L=[]
	var tot=0
	var kk=g.killed+g.lost
	var ph={}
	while g.t<t0+float(v[0]) and g.over==0:
		await get_tree().physics_frame
		for r in g.rag:
			if r.old or r.has("pl") or r.has("stable"): continue
			var id=r.b.get_instance_id()
			if r.agony>0 and not on.has(id): on[id]=g.t
			elif r.agony<=0 and on.has(id) and on[id]>0:
				L.append(g.t-on[id])
				on[id]=-1.0
	for k in ["scream","pain","agony","hurt","gurg"]: ph[k]=int(g.snd.played.get(k,0))-int(a.get(k,0))
	var s=0.0
	var mx=0.0
	for x in L:
		s+=x
		mx=maxf(mx,x)
	var vv=0
	for k in ph: vv+=ph[k]
	print("LAMENTI caduti %d, agonie finite %d, durata media %.1f s, massima %.1f, voci al minuto %.0f, voci per caduto %.2f %s"%[g.killed+g.lost-kk,L.size(),s/maxf(1,L.size()),mx,vv/((g.t-t0)/60.0),float(vv)/maxf(1,g.killed+g.lost-kk),ph])
func medico(v):
	# abbattuto, chiama e aspetta: il medico arriva e rialza?
	var g=m.g
	var p=g.pl
	m.god=false
	p._down(Vector3(p.x,p.y,p.z-6),false,1,0)
	g.farT=1e9
	g.art.bat=[]
	var t0=g.t
	while p.dy!=null and g.t<t0+75:
		m.god=false
		if fmod(g.t,8.0)<.02: p.input("jump")
		await get_tree().physics_frame
	print("MEDICO vivo %s dopo %.0f s, in piedi %s, vita %d, fasce %d"%[p.alive,g.t-t0,not p.wp,p.hp,p.fasce])
