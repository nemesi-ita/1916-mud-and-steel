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
	DisplayServer.window_set_position(Vector2i(-8000,0)) # subito, prima del caricamento: vedi tools/godot/nascosto.sh
	process_mode=Node.PROCESS_MODE_ALWAYS
	var a:=OS.get_cmdline_user_args()
	out=a[0]
	seed(1916)
	m=(load("res://src/main.gd") as GDScript).new()
	m.test=true
	add_child(m)
	m.meteo=false # prove ripetibili: il tempo cambia solo su richiesta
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
			"par": call(v[0],v.slice(1))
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
			var mx=-1e9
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
						var t=m.g.w.it(d,j)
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
	print("restano ",g.cm.batt[0].shells," linea occupata %.0f s"%g.cm.wait[0])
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
func scheda(v): m.brief(v[0])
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
func scorri(v):
	# foto con la camera in corsa di lato, e vento forte: qui si vedono le scie. v0 nome, v1 metri al secondo
	var g=m.g
	var c=g.cam
	var p0=c.position
	for i in 3:
		var t=Time.get_ticks_msec()
		var d=0.0
		while d<1.0:
			await get_tree().process_frame
			d=(Time.get_ticks_msec()-t)/1000.0
			c.position=p0+c.global_basis.x*d*float(v[1])
		if i==2: await shot(v[0])
	c.position=p0
func sole(v):
	# verso il sole: quanta immagine e' bianca bruciata. v0 prefisso, poi coppie ginocchio/tetto ("-" = come nel gioco)
	var g=m.g
	var p=g.pl
	p.set_process(false)
	p.set_physics_process(false)
	p.vm.visible=false
	g.cam.position=Vector3(0,g.w.h(0,40)+1.7,40)
	var d:Vector3=g.env.d
	g.cam.fov=72
	# il bagliore del panorama si cerca guardando attorno: puo' non stare dalla parte della luce
	var mg=-1.0
	var ag=0.0
	for i in 24:
		var an=i*TAU/24
		g.cam.look_at(g.cam.position+Vector3(sin(an),.16,-cos(an)).normalized())
		await w(.12)
		var q0:Image=get_viewport().get_texture().get_image()
		q0.resize(16,9,Image.INTERPOLATE_TRILINEAR)
		var l=0.0
		for y in 4: for x in range(5,11): l+=q0.get_pixel(x,y).get_luminance()
		if l>mg:
			mg=l
			ag=an
	print("SOLE bagliore a %.0f gradi, luce a %.0f gradi"%[rad_to_deg(ag),fposmod(rad_to_deg(atan2(d.x,-d.z)),360)])
	g.cam.look_at(g.cam.position+Vector3(sin(ag),.16,-cos(ag)).normalized())
	print("SOLE direzione %s alt %.0f gradi, esposizione %.2f sole %.2f"%[d,rad_to_deg(asin(d.y)),g.env.exp,g.env.sun.light_energy])
	for i in v.size():
		if i==0: continue
		if v[i]!="-":
			var q=v[i].split("/")
			g.env.cielo.set_shader_parameter("ginocchio",float(q[0]))
			g.env.cielo.set_shader_parameter("tetto",float(q[1]))
			if q.size()>2: g.env.env.volumetric_fog_density*=float(q[2])
			if q.size()>3: g.env.env.fog_sun_scatter*=float(q[3])
		await w(1.0)
		await shot(v[0]+str(i))
		var im:Image=get_viewport().get_texture().get_image()
		im.resize(320,180,Image.INTERPOLATE_TRILINEAR)
		var b=0
		var s2=0.0
		for y in 180: for x in 320:
			var l=im.get_pixel(x,y).get_luminance()
			s2+=l
			if l>.93: b+=1
		print("SOLE %s bruciato %.1f%% luce media %.3f"%[v[i],b/576.0,s2/57600.0])
func cielo(v):
	# solo per prova: gira il panorama di v0 gradi
	m.g.env.env.sky_rotation.y+=deg_to_rad(float(v[0]))
	await w(.6)
func girato(v):
	# stessa scena congelata con il cielo di prima (sfasato di mezzo giro) e quello del gioco: assalto, e di fronte alla luce per vedere le ombre
	var g=m.g
	var e:Environment=g.env.env
	var d:Vector3=g.env.d
	await view(["10","45","1.7","3.14","-.02","66"])
	for q in [[4.0,22.0],[13.0,30.0],[8.5,42.0],[17.0,55.0]]:
		var s=g._mk(1,q[0],45.0-q[1],0)
		s.b.position=Vector3(s.x,g.w.h(s.x,s.z),s.z)
		s.b.play("aim",0)
		s.b.ap.advance(.3)
		g.sol.erase(s)
	await w(1.2)
	var r0:Vector3=e.sky_rotation
	for i in 2:
		if i==1:
			await view(["-14","42","1.75",str(-atan2(d.x,-d.z)-PI),"-.06","66"])
			mates([])
			await w(1.2)
		Engine.time_scale=.0001
		e.sky_rotation=r0+Vector3(0,PI,0)
		await w(1.6)
		await shot("%s_%s_prima"%[v[0],["assalto","ombre"][i]])
		e.sky_rotation=r0
		await w(1.6)
		await shot("%s_%s_dopo"%[v[0],["assalto","ombre"][i]])
		Engine.time_scale=1.0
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
	var fsm=0.0
	var fpk=0.0
	for i in n:
		await get_tree().process_frame
		var fq=Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000
		fsm+=fq
		fpk=maxf(fpk,fq)
		a.append(get_process_delta_time()*1000)
		gpu+=RenderingServer.viewport_get_measured_render_time_gpu(r)
		cpu+=RenderingServer.viewport_get_measured_render_time_cpu(r)
	var su=0.0
	for e in a: su+=e
	a.sort()
	print("MISURA %s fps %.1f p5 %.1f gpu %.2f cpur %.2f fisica %.1f vram %d disegni %d vivi %d corpi %d"%[v[0],1000.0*n/su,1000.0/a[int(n*.95)],gpu/n,cpu/n,fsm/n,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),m.g.sol.size(),m.g.rag.size()])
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
func gpu(n:int,prima:=24)->float:
	var r=get_viewport().get_viewport_rid()
	for i in prima: await get_tree().process_frame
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
		["ssil",func(on):e.ssil_enabled=on],
		["orizzonte",func(on):g.oz.visible=on],
		["fumi",func(on):
			for c in g.oz.get_children(): if c is MeshInstance3D and c.material_override is ShaderMaterial and "colonna" in c.material_override.shader.resource_path: c.visible=on],
		["boschi",func(on):
			for c in g.oz.get_children(): if c is MultiMeshInstance3D and c!=g.oz.prec: c.visible=on],
		["fiori",func(on):
			if g.w.carpets.size()>3: g.w.carpets[-1].visible=on],
		["ombra_60m",func(on):s.directional_shadow_max_distance=95.0 if on else 60.0],
		["due_ombre",func(on):s.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if on else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS],
		["nebbia_64",func(on):RenderingServer.environment_set_volumetric_fog_volume_size(72 if on else 56,72 if on else 64)],
		["ssr_24_passi",func(on):e.ssr_max_steps=40 if on else 24],
		["scala_077_fsr2",func(on):
			vp.use_taa=on
			vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR if on else Viewport.SCALING_3D_MODE_FSR2
			vp.scaling_3d_scale=1.0 if on else .77]]
	for q in T:
		q[1].call(false)
		var a=await gpu(50)
		q[1].call(true)
		print("COSTO %s %s %.2f ms"%[v[0],q[0],b0-a])
func varianti(v):
	# tempo del fotogramma con lo shader del terreno modificato al volo, sempre a confronto con quello vero
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	var t:ShaderMaterial=m.g.w.tmat
	var o:Shader=t.shader
	var L:=[
		["senza_aniso_m",[["uniform sampler2D ma : repeat_enable, filter_linear_mipmap_anisotropic","uniform sampler2D ma : repeat_enable, filter_linear_mipmap"],["mb : repeat_enable, filter_linear_mipmap_anisotropic","mb : repeat_enable, filter_linear_mipmap"],["mw : repeat_enable, filter_linear_mipmap_anisotropic","mw : repeat_enable, filter_linear_mipmap"],["mc3 : repeat_enable, filter_linear_mipmap_anisotropic","mc3 : repeat_enable, filter_linear_mipmap"]]],
		["senza_aniso",[["filter_linear_mipmap_anisotropic","filter_linear_mipmap"]]],
		["senza_parallasse",[["dst<8.0&&slope<.4","dst<0.0"]]],
		["senza_orme",[["dst<11.0&&slope<.12","dst<0.0"]]],
		["senza_grana",[["if(dst<9.0)","if(dst<0.0)"]]],
		["senza_pareti",[["if(wl>.01){vec3 an","if(wl>9.0){vec3 an"]]],
		["senza_sassi",[["if(pb>.01)","if(pb>9.0)"]]],
		["burley_lambert",[["cull_back, diffuse_burley","cull_back"]]]]
	for q in L:
		var s:=Shader.new()
		s.code=o.code
		for r in q[1]: s.code=s.code.replace(r[0],r[1])
		var a:=0.0
		var b:=0.0
		for k in 2:
			t.shader=s
			await w(3.0 if k==0 else .1) # finche' compila Godot usa uno shader generico, piu' lento
			a+=await gpu(40)
			t.shader=o
			await w(.1)
			b+=await gpu(40)
		print("VARIANTE %s %.2f contro %.2f: %+.2f ms"%[q[0],a/2,b/2,(a-b)/2])
func lampada(v):
	# chi c'e' attorno alla lampada accesa: modelli, triangoli, ombre
	var g=m.g
	print("PESI lampada %s a %s maschera %x dentro %.2f"%[g.lamp.visible,g.lamp.position,g.lamp.shadow_caster_mask,g.env["in"]])
	var D={}
	for q in g.find_children("*","MeshInstance3D",true,false):
		if q.global_position.distance_to(g.lamp.global_position)>8.5 or not q.is_visible_in_tree() or q.mesh==null or q.cast_shadow==0: continue
		var t=0
		for i in q.mesh.get_surface_count(): t+=q.mesh.surface_get_array_index_len(i)/3 if q.mesh is ArrayMesh else 0
		var k="%s strato %d fino %d"%[q.mesh.resource_path.get_file() if q.mesh.resource_path!="" else q.name,q.layers,q.visibility_range_end]
		if not D.has(k): D[k]=[0,t]
		D[k][0]+=1
	for k in D: print("PESI ",k," x",D[k][0]," tri ",D[k][1])
func _imposta()->Dictionary:
	var vp=get_viewport()
	var g=m.g
	var e:Environment=g.env.env
	var s:DirectionalLight3D=g.env.sun
	var sc0=vp.scaling_3d_scale
	var fd=s.directional_shadow_max_distance
	var an=vp.anisotropic_filtering_level
	var at=vp.positional_shadow_atlas_size
	var ad=s.light_angular_distance
	var st=e.ssr_max_steps
	return {
		"aniso4":func(on): vp.anisotropic_filtering_level=2 if on else an,
		"atlante2048":func(on): vp.positional_shadow_atlas_size=2048 if on else at,
		"candela_parab":func(on): g.lamp.omni_shadow_mode=0 if on else 1,
		"candela_senza_ombra":func(on): g.lamp.shadow_enabled=not on,
		"scala80":func(on): vp.scaling_3d_scale=.80 if on else sc0,
		"scala77":func(on): vp.scaling_3d_scale=.77 if on else sc0,
		"scala72":func(on): vp.scaling_3d_scale=.72 if on else sc0,
		"ssil_no":func(on): e.ssil_enabled=not on and g.qi>2,
		"ssr_no":func(on): e.ssr_enabled=not on,
		"ssr_12":func(on): e.ssr_max_steps=12 if on else st,
		"sscs_no":func(on): s.shadow_contact_shadows_allow=not on,
		"sfuma_no":func(on): s.directional_shadow_blend_splits=not on,
		"pcss_no":func(on): s.light_angular_distance=0.0 if on else ad,
		"filtro_basso":func(on): RenderingServer.directional_soft_shadow_filter_set_quality(1 if on else 2),
		"dof_no":func(on): e.glow_enabled=not on,
		"finale_no":func(on): m.post.visible=not on}
func impo(v):
	# impostazioni alternate a quella vera nella stessa sessione: v0 etichetta, poi i nomi da provare (nessuno = tutte)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	var T=_imposta()
	for k in T:
		if v.size()>1 and not k in v.slice(1): continue
		var a:=0.0
		var b:=0.0
		for i in 2:
			T[k].call(true)
			await w(1.0 if i==0 else .05)
			a+=await gpu(20,10)
			T[k].call(false)
			await w(.05)
			b+=await gpu(20,10)
		print("IMPO %s %s %.2f contro %.2f: %+.2f ms"%[v[0],k,a/2,b/2,(a-b)/2])
func abfoto(v):
	# stessa scena congelata con e senza ogni impostazione: v0 prefisso, poi i nomi
	var T=_imposta()
	m.g.t=round(m.g.t)
	Engine.time_scale=0.0001
	await w(1.2)
	await shot(v[0]+"_rif")
	await w(.6)
	await shot(v[0]+"_rif2") # quanto cambia da solo
	for k in v.slice(1):
		T[k].call(true)
		await w(1.3)
		await shot(v[0]+"_"+k)
		T[k].call(false)
		await w(.4)
	Engine.time_scale=1.0
func candele(v):
	# da punti a caso delle trincee: quante volte la candela resta accesa, e se spegnerla cambia l'immagine. v0 prefisso
	var g=m.g
	var on=0
	var n=0
	var worst=0.0
	for i in int(v[1]):
		var q=g.w.lamps[randi()%g.w.lamps.size()]
		var x=q.x+randf_range(-20,20)
		var k=1
		var bd=1e9
		for l in [-3,-2,-1,1,2,3]:
			if g.w.tr.has(l) and absf(g.w.tc(x,l)-q.z)<bd:
				bd=absf(g.w.tc(x,l)-q.z)
				k=l
		var z=g.w.tc(x,k)
		if bd>12 or absf(x)>95: continue
		g.pl.x=x
		g.pl.z=z
		g.cam.position=Vector3(x,g.w.h(x,z)+1.62,z)
		g.cam.look_at(Vector3(q.x,g.cam.position.y-.2,q.z))
		g.cam.fov=75
		await w(1.0)
		var c0=g.lamp.visible
		var dq=Vector2(q.x-x,q.z-z).length()
		if g.env["in"]<=0 and dq<26 and (not c0 or dq>12 and g.lamp.position.distance_to(q)<.1):
			Engine.time_scale=0.0001
			await w(.5)
			var a=get_viewport().get_texture().get_image()
			var a1=a.duplicate()
			await w(.2)
			var r=get_viewport().get_texture().get_image()
			g.lt=9.0
			g.lumev=true
			g.lume=1.0
			g.lamp.position=q
			g.lamp.visible=true
			await w(.05)
			g.lamp.light_energy=2.4
			await w(.7)
			var b=get_viewport().get_texture().get_image()
			var b1=b.duplicate()
			for im in [a,b,r]: im.resize(96,54,Image.INTERPOLATE_TRILINEAR)
			var mx=0.0
			var fo=0.0
			for yy in 54: for xx in 96:
				mx=maxf(mx,absf(b.get_pixel(xx,yy).get_luminance()-a.get_pixel(xx,yy).get_luminance()))
				fo=maxf(fo,absf(r.get_pixel(xx,yy).get_luminance()-a.get_pixel(xx,yy).get_luminance()))
			if mx>worst:
				worst=mx
				a1.save_jpg(out+v[0]+"_senza.jpg",.93)
				b1.save_jpg(out+v[0]+"_con.jpg",.93)
			print("CANDELA %s a %.1f m, differenza %.3f, fondo %.3f in %.1f %.1f"%["sfumata" if c0 else "spenta",dq,mx,fo,x,z])
			Engine.time_scale=1.0
			g.lt=0.0
		elif c0: on+=1
		n+=1
	print("CANDELE prove %d accese %d differenza peggiore %.3f"%[n,on,worst])
func mucchi(v):
	# da lanciare con par: durante bot. Gruppi di vivi appiccicati e fermi da piu' di otto secondi in trincea: chi sono
	var R:={}
	var C:={}
	var es:=[]
	var fine:float=m.g.t+float(v[0])
	var u:float=m.g.t
	var n:=0
	while m.g!=null and m.g.t<fine and m.g.over==0:
		await get_tree().physics_frame
		var g=m.g
		if g.t-u<1.0: continue
		u=g.t
		for s in g.sol:
			var id:=(s as Object).get_instance_id()
			if not R.has(id) or Vector2(R[id][0]-s.x,R[id][1]-s.z).length()>.6: R[id]=[s.x,s.z,g.t,false]
		for s in g.sol:
			n+=1
			if g.w.in_trench(s.x,s.z)==0: continue
			var r:Array=R[(s as Object).get_instance_id()]
			if g.t-r[2]<8.0: continue
			var vic:=[]
			for q in g.sol: if q!=s and q.team==s.team and Vector2(q.x-s.x,q.z-s.z).length()<.75 and absf(q.y-s.y)<1.0 and g.t-R[(q as Object).get_instance_id()][2]>8.0: vic.append(q)
			if vic.is_empty(): continue
			var k:="%s%s giu%d arma%s | accanto %s"%[s.st," medico" if s.med else "",int(s.down>0),"mg" if s.mg!=null else ("cn" if s.cn!=null else "-"),vic[0].st+(" medico" if vic[0].med else "")]
			C[k]=C.get(k,0)+1
			if not r[3] and vic.size()>1:
				r[3]=true
				es.append("t %.0f %d insieme a %.1f %.1f: %s meta %s | %s meta %s"%[g.t-g.zero,vic.size()+1,s.x,s.z,s.st,s.get_meta_list(),vic.map(func(q):return q.st),vic[0].get_meta_list()])
	var K:=C.keys()
	K.sort_custom(func(a,b):return C[a]>C[b])
	print("MUCCHI secondi-uomo %d su %d"%[C.values().reduce(func(a,b):return a+b,0),n])
	for k in K.slice(0,10): print("MUCCHI   ",k," x",C[k])
	for e in es.slice(0,10): print("MUCCHI      ",e)
var tracce:=0
func _traccia(s)->void:
	# trenta passi di chi non avanza: dove va e quale nodo insegue
	var g=m.g
	var W=g.w
	var o:=""
	for i in 26:
		for q in 4: await get_tree().physics_frame
		var a:int=W.node(s.x,s.z)
		o+="\n TRACCIA   %.3f %.3f y %.2f dir %.2f %.2f v %.1f sp %.2f nodo %d (%.1f %.1f) stuck %.2f vault %.2f rm %d"%[s.x,s.z,s.y,s.dx,s.dz,s.tsp,s.sp,a,W.nodes[a].x if a>=0 else 0.0,W.nodes[a].z if a>=0 else 0.0,s.stuck,s.vault,s.rm]
	print(" TRACCIA %s med %s meta %s lad %s slot %.1f ln %d hole %s"%[s.st,s.med,s.get_meta_list(),s.lad,s.slot,s.ln,s.hole],o)
func impigliati(v):
	# da lanciare con par: durante bot. Chi vuole camminare ma in tre secondi non avanza, dove e perche'
	var R:={}
	var C:={}
	var es:=[]
	var tot:=0.0
	var blo:=0.0
	var mucchi:=0
	var camp:=0
	var u:float=m.g.t
	var fine:float=m.g.t+float(v[0])
	while m.g!=null and m.g.t<fine and m.g.over==0:
		await get_tree().physics_frame
		var g=m.g
		var dt:float=g.t-u
		if dt<.1: continue
		u=g.t
		for s in g.sol:
			if s.down>0 or s.st in ["climb","resa","pris"] or not s.b.visible: continue
			var id:=(s as Object).get_instance_id()
			if not R.has(id): R[id]=[g.t,s.x,s.z,0.0,0]
			var r:Array=R[id]
			if s.tsp>.3 and s.gu<=0 and s.burn<=0: r[3]+=s.tsp*dt
			if g.t-r[0]<3.0: continue
			tot+=3.0
			var d:=Vector2(s.x-r[1],s.z-r[2]).length()
			if r[3]>1.8 and d<.45:
				blo+=3.0
				r[4]+=1
				var W=g.w
				var av:float=W.gy(s.x+s.dx*.35,s.z+s.dz*.35,s.y+.25)-s.y
				var sc:=0
				for i in 8: if W.gy(s.x+cos(i*TAU/8)*.34,s.z+sin(i*TAU/8)*.34,s.y+.25)-s.y>.75: sc+=1
				var k:="%s fosso%d rm%d %s %s"%[s.st,int(W.in_trench(s.x,s.z)>0),signi(s.rm),"parete" if av>.8 else ("gradino" if av>.35 else "libero"),"stretto" if sc>=3 else "largo"]
				C[k]=C.get(k,0)+1
				if r[4]==3 and tracce<3: tracce+=1;_traccia(s)
				if r[4] in [3,8,20]: es.append("%s da %d s a %.1f %.1f y %.2f suolo %.2f avanti %.2f lati %d dir %.1f %.1f v %.2f stuck %.1f nodo %d ln %d med %s"%[k,r[4]*3,s.x,s.z,s.y,W.h(s.x,s.z),av,sc,s.dx,s.dz,s.tsp,s.stuck,W.node(s.x,s.z),s.ln,s.med])
			else: r[4]=0
			r[0]=g.t;r[1]=s.x;r[2]=s.z;r[3]=0.0
		# mucchi: due vivi in piedi dentro lo stesso mezzo metro
		if randf()<.1:
			for i in g.sol.size():
				camp+=1
				for j in i:
					var a=g.sol[i]
					var b=g.sol[j]
					if absf(a.x-b.x)<.4 and absf(a.z-b.z)<.4 and absf(a.y-b.y)<1 and a.down<=0 and b.down<=0:
						mucchi+=1
						break
	print("IMPIGLIATI %.0f s su %.0f (%.2f%%), sovrapposti %.2f%%"%[blo,tot,100*blo/maxf(1,tot),100.0*mucchi/maxf(1,camp)])
	var K:=C.keys()
	K.sort_custom(func(a,b):return C[a]>C[b])
	for k in K.slice(0,9): print("IMPIGLIATI   %s x%d"%[k,C[k]])
	for e in es.slice(0,14): print("IMPIGLIATI     ",e)
func passi(v):
	# quanto pesa ogni gruppo di oggetti in ciascun passaggio del motore: serve PROFILO=1 (vedi tools/godot/passi.sh)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var g=m.g
	var vp=get_viewport()
	var e:Environment=g.env.env
	var kinds={}
	for c in g.w.get_children():
		if c is MultiMeshInstance3D and c.material_override is ShaderMaterial:
			var k=c.material_override.get_meta("kind",-1)
			var nm="oggetti%d"%k if k>=0 else "mm_"+c.material_override.shader.resource_path.get_file().get_basename()
			if not kinds.has(nm): kinds[nm]=[]
			kinds[nm].append(c)
	var ter=g.w.get_children().filter(func(c):return c is MeshInstance3D and c.material_override==g.w.tmat)
	var T={"completo":[]}
	for i in g.w.carpets.size(): T["tappeto%d"%i]=[g.w.carpets[i]]
	for k in kinds: T[k]=kinds[k]
	T["terreno"]=ter
	T["soldati"]=g.sol.map(func(q):return q.b)
	T["corpi"]=g.rag.map(func(q):return q.b if q is Dictionary or "b" in q else q)
	T["orizzonte"]=[g.oz]
	T["lampada"]=[g.lamp]
	T["mondo"]=g.w.get_children()
	T["mondo_meno_terreno"]=g.w.get_children().filter(func(c):return not c in ter)
	T["mesh"]=g.w.get_children().filter(func(c):return c is MeshInstance3D and not c in ter)
	T["mm_std"]=g.w.get_children().filter(func(c):return c is MultiMeshInstance3D and not c.material_override is ShaderMaterial)
	T["sonde"]=g.find_children("*","ReflectionProbe",true,false)
	T["decal"]=g.find_children("*","Decal",true,false)
	T["luci"]=g.find_children("*","OmniLight3D",true,false)
	T["foschia"]=[g.mist] if g.mist else []
	T["completo2"]=[]
	var solo=v.slice(1)
	for k in T:
		if solo.size()>0 and not k in solo: continue
		var A=T[k].filter(func(c):return c is Node3D and c.visible)
		for c in A: c.visible=false
		var pr=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		for i in 6: await get_tree().process_frame
		print("PASSO %s primitive %d disegni %d nodi %d"%[k,Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),A.size()])
		await w(2.25)
		for c in A: c.visible=true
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

func dati(v):
	# geometria di ricoveri, tetti e linee, per progettare gli scavi
	var w=m.g.w
	print("LINEE ",w.ln.keys())
	for k in w.ln: print("  linea %d z %s fondo %s"%[k,[-60,-30,0,30,60].map(func(x):return snappedf(w.tc(x,k),.1)),[-60,0,60].map(func(x):return snappedf(w.h(x,w.tc(x,k)),.1))])
	for r in w.rooms: print("STANZA ",r)
	for r in w.roofs: print("TETTO ",r," suolo sopra ",snappedf(w.h(r.x+r.w*.5+1.0,r.z),.01)," dentro ",snappedf(w.h(r.x,r.z),.01))
	print("SCALE ",w.ladders.size()," ",w.ladders.slice(0,4)," BUNKER ",w.bunk," NODI ",w.nodes.size())
	var c={}
	for n in w.nodes: c[int(n.y)]=c.get(int(n.y),0)+1
	print("TIPI NODO ",c)
	print("CANNONI ",m.g.gn.cans.map(func(q):return [q.type,q.team,snappedf(q.x,.1),snappedf(q.gz,.1)]))
	# oggetti sospesi: quota del punto piu' basso sopra il terreno
	var sus={}
	for e in w.dyn:
		var bb=e.mm.mesh.get_aabb()
		for i in e.p.size():
			var p=e.p[i]
			if p.y<-50: continue
			var t=m.g.w.it(e,i)
			var lo=1e9
			for c2 in 8:
				var q=t*bb.get_endpoint(c2)
				lo=minf(lo,q.y-w.h(q.x,q.z))
			var k=e.kind if e.kind!="" else "altro%d"%e.mm.mesh.get_rid().get_id() if false else (e.kind if e.kind!="" else "altro")
			if not sus.has(k): sus[k]=[0,0,0.0]
			sus[k][0]+=1
			if lo>.12:
				sus[k][1]+=1
				sus[k][2]=maxf(sus[k][2],lo)
	print("SOSPESI (totale, staccati oltre 12 cm, massimo) ",sus)

func sosp(v):
	# elenco di cio' che resta staccato da terra, con forma e posizione
	var w=m.g.w
	var R=[]
	for e in w.dyn:
		var bb=e.mm.mesh.get_aabb()
		var c={}
		for i in e.p.size():
			var p=e.p[i]
			if p.y<-50: continue
			var t=m.g.w.it(e,i)
			var a=t*bb.get_center()
			if w.roofed(a.x,a.z): continue
			var lo=1e9
			for c2 in 9:
				var q=t*(bb.get_endpoint(c2) if c2<8 else bb.get_center()-Vector3(0,bb.size.y*.5,0))
				lo=minf(lo,q.y-w.h(q.x,q.z))
			if lo>.12: R.append([snappedf(lo,.01),e.kind,(bb.size*t.basis.get_scale()).snappedf(.01),snappedf(a.x,.1),snappedf(a.z,.1),w.in_trench(a.x,a.z)])
	R.sort_custom(func(a,b): return a[0]>b[0])
	var G={}
	for r in R:
		var k="%s %s"%[r[1],r[2].snappedf(.1)]
		if not G.has(k): G[k]=[0,r]
		G[k][0]+=1
	for k in G: if G[k][0]>0 and not k.begins_with("plank"): print("SOSP ",k," n ",G[k][0]," es ",G[k][1])

func tetto(v):
	# il tetto regge da sopra e chiude da sotto: passi, salti, colpi, granate, crollo
	var g=m.g
	var w=g.w
	var p=g.pl
	for x in g.sol: x.hp=1e9
	var bad=0
	var passo=int(v[0]) if v.size()>0 and v[0]!="" else 1
	for i in range(0,w.rfs.size(),passo):
		var r=w.rfs[i]
		var top=w.rtop(i,r.x,r.z)
		# da sopra
		p.x=r.x;p.z=r.z;p.y=top+.4;p.vy=0;p.key={}
		await till([.35])
		var su=p.y>r.und+.1
		# da sotto, saltando e provando a issarsi
		p.x=r.x;p.z=r.z;p.y=w.h(r.x,r.z);p.vy=0
		await till([.1])
		var mx=-1e9
		for k in 14:
			p.input("jump")
			await till([.05])
			mx=maxf(mx,p.eye().y)
		var giu=p.y<r.und and mx<r.und
		var col=w.ground_ray(Vector3(r.x,top+20,r.z),Vector3(0,-1,0),40)
		var fer=absf(col-20)<.6
		var cie=not w.los(Vector3(r.x,top+12,r.z+(6.0 if r.main and not r.room.has("nicchia") else .3)),Vector3(r.x,w.h(r.x,r.z)+1,r.z))
		if not (su and giu and fer and cie): bad+=1;print("TETTO %d main %s nicchia %s sopra %s sotto %s (occhi %.2f, travi %.2f) colpi %s vista chiusa %s"%[i,r.main,r.room.has("nicchia"),su,giu,mx,r.und,fer,cie])
	print("TETTI %d, difettosi %d"%[w.rfs.size(),bad])
	# corsa sul tetto da una parte all'altra
	var r0=w.rfs[0]
	p.x=r0.x-5;p.z=r0.z;p.y=w.gy(p.x,p.z,1e9);p.yaw=PI*.5;p.key={"fwd":true}
	var lo=1e9
	for k in 60:
		await till([.05])
		p.hp=100
		lo=minf(lo,p.y-w.gy(p.x,p.z,1e9))
	print("CORSA fino a x %.1f (tetto %.1f), scarto minimo %.2f"%[p.x,r0.x,lo])
	p.key={}
	# bombardamento
	var n0=w.rfs.filter(func(q):return not q.get("gone",false)).size()
	for k in 5:
		g.boom(r0.x+.4,r0.z,1.05)
		await till([.25])
	print("CROLLO tetti %d -> %d, travi in caduta %d, oggetti in caduta %d"%[n0,w.rfs.filter(func(q):return not q.get("gone",false)).size(),g.deb.size(),g.posa.size()])
	await till([6])
	print("DOPO in caduta %d, sospesi:"%g.posa.size())
	dati([])

func hqc(v):
	# rifugio del comandante: 0 stanza, 1 osservatorio, 2 dall'alto, 3 dal periscopio
	var g=m.g
	var w=g.w
	var q=w.hq[int(v[1]) if v.size()>1 else 0]
	var r=q.r
	print("COMANDO ",w.hq.size()," x ",r.x," z ",r.z," linea ",q.k)
	g.pl.set_process(false)
	g.pl.vm.visible=false
	g.pl.x=r.x
	g.pl.z=r.z
	g.pl.y=r.f
	var c=g.cam
	c.fov=72
	match int(v[0]):
		0:
			c.position=Vector3(r.x-1.6,r.f+1.62,r.z-r.s*1.15)
			c.look_at(Vector3(r.x+1.1,r.f+.85,r.z+r.s*1.2))
		1:
			c.position=Vector3(q.x-.35,w.h(q.x,q.z+q.s*.6)+1.62,q.z+q.s*.6)
			c.look_at(Vector3(q.peri.x,q.peri.y-.3,q.peri.z))
		2:
			c.position=Vector3(r.x+6,r.y+5,r.z+r.s*5)
			c.look_at(Vector3(q.x,r.y,q.z+q.s*3))
		3:
			c.position=q.eye
			q.node.visible=false
			c.rotation=Vector3(-.02,0.0 if q.s>0 else PI,0)
			c.fov=14
func via(v):
	# controlla che ogni punto nuovo si raggiunga dalla linea e viceversa
	var w=m.g.w
	var n=w.nodes.size()
	var bad=0
	for a in [n-1,n-3,n-6,n-8]:
		for b in [0,int(n*.3),int(n*.6),n-2]:
			for e in [[a,b],[b,a]]:
				var c=e[0]
				var k=0
				while c!=e[1] and k<400:
					c=w.step_to(c,e[1])
					k+=1
					if c<0: break
				if c!=e[1]: bad+=1;print("VIA rotta ",e," tipo ",w.nodes[e[0]].y," ",w.nodes[e[1]].y)
	print("VIE provate, rotte ",bad," nodi ",n)

func pzo(v):
	# batteria: 0 dal posto, 1 di lato, 2 dall'alto, 3 dietro la culatta
	var g=m.g
	var b=g.pl.bt
	var q=b.gun[v[1] if v.size()>1 else "how"]
	g.pl.set_process(false)
	g.pl.vm.visible=false
	b.panel.set_process(false)
	b.panel.visible=v.size()>2
	var c=g.cam
	c.fov=60
	var o=q.home+Vector3(0,1.0,0)
	var r=Vector3(-b.fw.z,0,b.fw.x)
	match int(v[0]):
		1: c.position=o+r*5.2+Vector3(0,.8,0)-b.fw*.8
		2: c.position=o-b.fw*9.0+r*7.0+Vector3(0,6.0,0)
		3: c.position=o-b.fw*5.5+r*2.4+Vector3(0,1.0,0)
		4: c.position=o+b.fw*7.0+r*4.5+Vector3(0,.6,0)
	c.look_at(o if int(v[0])!=2 else b.at(0,-1.5))
func bmb(v):
	# tiro della batteria: ordine, puntamento esatto, colpo, osservazione, correzione
	var g=m.g
	var p=g.pl
	var b=p.bt.b
	g.zero=g.t-10
	b.queue.clear()
	b.order(10.0,g.w.tc(10,-1),1,6,"Prova")
	var L=b.lay(10.0,g.w.tc(10,-1),1)
	b.k=1
	b.az=L[0]
	b.el=L[1]
	print("NOTA dati ",b.t_az(L[0])," ",b.t_el(L[1])," ",b.t_d(L[2])," durata %.1f s errore costante %.0f %.0f"%[b.tof(L[1],b.pz().V),b.bL,b.bD])
	for i in int(v[0]):
		b.ready=0
		var n=b.shells[1]
		p.bt.shoot()
		var t0=g.t
		b.last=null
		while b.last==null and g.t-t0<40: await get_tree().physics_frame
		var d=b.last-Vector2(10.0,g.w.tc(10,-1)) if b.last!=null else Vector2.ZERO
		print("NOTA colpo %d colpi %d->%d caduto dopo %.1f s a dx %.0f dz %.0f | %s"%[i,n,b.shells[1],g.t-t0,d.x,d.y,b.log[-1][0]])
		# correzione come farebbe un puntatore
		var A=b._axes()
		b.el-=d.dot(A[0])/(2.0*b.pz().V*b.pz().V*cos(2.0*b.el)/9.81)
		b.az-=d.dot(A[1])/3200.0

func _campo():
	# spiazzo vuoto davanti alla camera, senza nessuno
	var g=m.g
	var p=g.pl
	for s in g.sol.duplicate():
		g.sol.erase(s)
		s.b.queue_free()
	for r in g.rag.duplicate(): r.b.queue_free()
	g.rag.clear()
	g.art.bat=[]
	g.art.mis.clear()
	g.art.obsT=1e9
	g.art.sosT=1e9
	g.cm.wait=[1e9,1e9]
	g.cm.solT=[1e9,1e9]
	for k in g.tanks: k.queue_free()
	g.tanks.clear()
	g.queue=0
	g.zero=g.t-3
	g.rd=1e9
	g.rt=1e9
	p.x=0.0
	p.z=(g.w.tc(0,1)+g.w.tc(0,-1))*.5
	p.y=g.w.h(p.x,p.z)
	p.yaw=PI
	p.set_process(false)
	p.vm.visible=false
	m.hud.visible=false
	return p
func gesti(v):
	# feriti a terra, uno per modo: v0 = prefisso foto
	var p=_campo()
	var g=m.g
	var K=[[10,"stringe",0],[7,"chiama",1<<8|1<<9],[1,"striscia",0],[0,"stringe",1<<16],[5,"striscia",1<<15],[11,"chiama",0]]
	for i in K.size():
		var x=(i-2.5)*1.5
		var s=g._mk(0 if i%2 else 1,x,p.z-3.0-.5*(i%2),randf()*6)
		s.nade=0
		s.b.ap.advance(.1)
		var r=g.kill(s,Vector3(0,.2,0),60.0,K[i][2],K[i][0],Vector3.ZERO)
		r.agony=60.0
		if K[i][0]==0: r.belly=true
		if K[i][0]==10: r.lame=true
		r.modo=K[i][1]
	g.cam.position=Vector3(0,p.y+2.3,p.z+.6)
	g.cam.rotation=Vector3(-.52,0,0)
	g.cam.fov=70
	for k in 3:
		await till([3.0 if k==0 else 1.4])
		for r in g.rag:
			if r.has("ge") and r.has("modo"):
				if r.ge.m!=r.modo: g.um._next(r,r.ge)
				var n=0
				while r.ge.m!=r.modo and n<60: g.um._next(r,r.ge);n+=1
				r.ge.nx=9.0
	await till([1.6])
	for k in 2:
		await shot(v[0]+str(k))
		await till([1.3])
	for r in g.rag: print("NOTA ferito zona %d modo %s ge %s agonia %.0f"%[r.bn,r.get("modo"),r.get("ge",{}).get("m","-"),r.agony])
func porta(v):
	var p=_campo()
	var g=m.g
	var S=[]
	var R2=[]
	for i in 2:
		var x=-1.4+i*2.8
		var s=g._mk(0,x,p.z-3.4,0)
		s.b.ap.advance(.1)
		R2.append(g.kill(s,Vector3(0,.2,0),0.0,(1<<8|1<<9|1<<11|1<<12) if i==0 else 0,1,Vector3.ZERO))
		var c=g._mk(0,x-1.2,p.z-3.0,0)
		c.st="storm"
		c.ln=1
		S.append(c)
	await till([5.0])
	g.um.jt=[1e9,1e9]
	for i in 2:
		R2[i].carried=true
		S[i].set_meta("job",true)
		g.um.jobs.append({"s":S[i],"r":R2[i],"m":["trascina","spalla"][i],"ph":"va","t":0.0,"w":0.0})
	for k in 5:
		await till([1.5])
		var c=S[k%2].pos()
		g.cam.position=c+Vector3(2.1,1.35,1.9)
		g.cam.look_at(c+Vector3(0,.75,0))
		g.cam.fov=58
		await get_tree().process_frame
		await get_tree().process_frame
		if k>0: await shot(v[0]+str(k))
	print("NOTA porta ",g.um.jobs.map(func(j):return [j.m,j.ph,snappedf(j.w,.1),j.s.pose_]))
func resa2(v):
	var p=_campo()
	var g=m.g
	for i in 3:
		var s=g._mk(1,-1.2+i*1.2,p.z-3.2,0)
		s.b.ap.advance(.1)
		g.um.give_up(s)
		s.set_meta("knee",i==1)
		s.set_meta("rt",0.0)
	g.cam.position=Vector3(.6,p.y+1.6,p.z+.2)
	g.cam.rotation=Vector3(-.12,.12,0)
	g.cam.fov=62
	await till([2.4])
	await shot(v[0])
	print("NOTA vivi nemici contati ",g.count(1)," arresi ",g.sol.filter(func(s):return s.st=="resa").size())
	g.um.capture(g.sol[0],0)
	await till([1.5])
	print("NOTA stato ",g.sol.map(func(s):return s.st)," presi ",g.um.presi)
func carica(v):
	var p=_campo()
	var g=m.g
	p.set_process(true)
	p.vm.visible=true
	var s=g._mk(1,0.0,p.z-15.0,0)
	s.st="hold"
	s.cd=99
	s.gar={"x":0.0,"z":p.z-15.0,"t":1e9}
	p.stam=1.0
	p.pitch=-.03
	p.key={"fwd":true,"run":true}
	await till([.9])
	p.input("melee")
	print("NOTA carica %.1f s, velocita %.1f"%[p.chg,p.vel.length()])
	await till([.7])
	await shot(v[0]+"0")
	var t0=g.t
	while p.imp==null and g.t-t0<4:
		await get_tree().physics_frame
		if Engine.get_physics_frames()%20==0 and v.size()>2: print("NOTA   z %.1f nemico %.1f,%.1f chg %.1f v %.1f stam %.2f lotta %s vivo %s filo %s y %.2f"%[p.z,s.x,s.z,p.chg,p.vel.length(),p.stam,p.gr!=null,p.alive,g.w.wire_at(p.x,p.z)!=null,p.y])
	print("NOTA infilzato ",p.imp!=null," dopo %.1f s, velocita %.1f"%[g.t-t0,p.vel.length()])
	await till([.18])
	await shot(v[0]+"1")
	if v.size()>1: p.input("fire")
	await till([.12])
	await shot(v[0]+"2")
	await till([1.2])
	print("NOTA nemico hp ",s.hp," munizioni ",p.mag)

func scia(v):
	# proietti in arrivo, visti dal campo: v1 = tipo
	var p=_campo()
	var g=m.g
	for k in 2:
		var kd=["how","field"][k]
		var b=Art.GUN[kd].duplicate()
		b.side=0
		b.k=kd
		b.brg=.2
		g.cam.position=Vector3(p.x,p.y+1.7,p.z)
		g.cam.rotation=Vector3(.42 if k==0 else .30,.05,0)
		g.cam.fov=70
		g.art.fire(b,p.x-6,p.z-46,0.0,k)
		var e=g.art.sh[-1]
		e.dud=false
		e.shr=k==1
		g.cam.look_at(e.p-e.V*(70 if k==0 else 60))
		g.cam.fov=42
		while e.t>.24: await get_tree().physics_frame
		print("NOTA colpo a t %.2f in %s verso %s"%[e.t,str((e.p-e.V*240*e.t).snappedf(1)),str(e.V.snappedf(.01))])
		await shot(v[0]+str(k)+"a")
		while e.t>.09: await get_tree().physics_frame
		await shot(v[0]+str(k)+"b")
		await till([3.0])
func tuono(v):
	# lo sparo: istanti dopo la partenza
	var g=m.g
	var b=g.pl.bt
	pzo([1,"how"])
	g.cam.position+=Vector3(b.fw.x,0,b.fw.z)*2.5+Vector3(-b.fw.z,.4,b.fw.x)*2.5
	g.cam.look_at(b.gun.how.home+Vector3(0,1.4,0)+b.fw*1.5)
	await till([.5])
	b.b.ready=0
	b.b.k=1
	b.shoot()
	for e in [.04,.22,.8,2.2]:
		await till([e if e<.1 else [.18,.58,1.4][[.22,.8,2.2].find(e)]])
		await shot("%s_%03d"%[v[0],int(e*100)])

func buca(v):
	# due scoppi nell'erba, poi il cratere visto da vicino; tronchi e sacchi attorno alla prima linea
	var p=_campo()
	var g=m.g
	for i in 2: g.boom(-2.0+i*5.0,p.z-7.0-i,[1.05,.72][i])
	await till([9.0])
	g.cam.position=Vector3(-.5,p.y+3.0,p.z-1.0)
	g.cam.look_at(Vector3(0,p.y-.6,p.z-8))
	g.cam.fov=62
	await till([.6])
	await shot(v[0]+"0")
	var r=g.w.rfs[0]
	g.cam.position=Vector3(r.x+4.5,r.top+2.6,r.z+4.0)
	g.cam.look_at(Vector3(r.x,r.top-.4,r.z))
	await till([.8])
	await shot(v[0]+"1")
	for k in 4:
		g.boom(r.x+.3,r.z,1.05)
		await till([.2])
	await till([.5])
	await shot(v[0]+"2")
	await till([7.0])
	await shot(v[0]+"3")
	print("NOTA in caduta ",g.posa.size())

func osserva(v):
	# il giocatore al periscopio chiede un tiro
	var g=m.g
	var p=g.pl
	var q=g.w.hq[0] if g.w.hq[0].tm==0 else g.w.hq[1]
	g.zero=g.t-10
	p.x=q.peri.x-.3*q.s
	p.z=q.peri.z+.3*q.s
	p.y=g.w.h(p.x,p.z)
	await till([.3])
	print("NOTA prompt ",p.prompt)
	p.input("use")
	await till([1.0])
	p.pitch=-.012
	await till([.5])
	await shot(v[0]+"0")
	p.input("aim")
	await till([.6])
	await shot(v[0]+"1")
	p.pitch=-.05
	await till([.3])
	var n=g.cm.batt[0].shells.duplicate()
	p.input("fire")
	print("NOTA missioni ",g.art.mis.filter(func(x):return x.k=="cmd").map(func(x):return [x.side,snappedf(x.x,1),snappedf(x.z,1),x.n])," avviso ",m.L.sub.text)
	await till([26.0])
	print("NOTA colpi prima ",n," dopo ",g.cm.batt[0].shells)
	p.input("use")
	await till([.3])
	print("NOTA uscito ",p.peri==null)

func superst(v):
	# trincea quasi presa: restano cinque nemici contro una decina dei nostri, il giocatore guarda da lontano
	var g=m.g
	var p=g.pl
	m.god=true
	g.zero=g.t-20
	g.res=0
	g.breach=true
	for s in g.sol.duplicate():
		g.sol.erase(s)
		s.b.queue_free()
	for i in 5:
		var x=-20.0+i*10
		var s=g._mk(1,x,g.w.tc(x,-1),0)
		s.st="hold"
		s.ln=-1
		s.slot=x
		s.brave=.5
		s.gar={"x":x,"z":s.z,"t":1e9}
	for i in 10:
		var x=-25.0+i*5
		var s=g._mk(0,x,g.w.tc(x,-1)+.3,0)
		s.st="storm"
	g.queue=0
	g.rt=1e9
	p.x=0.0
	p.z=g.w.tc(0,-1)+14
	p.y=g.w.h(p.x,p.z)
	var t0=g.t
	var st={}
	while g.t-t0<float(v[0]):
		await get_tree().physics_frame
		for s in g.sol: if s.st in ["resa","pris"]: st[s.b.get_instance_id()]=s.st
	print("NOTA arresi in tutto %d, presi %s, uccisi dopo la resa %s, nemici in armi %d, fase %s"%[st.size(),g.um.presi,g.um.fucilati,g.count(1),g.obj])

func nicc(v):
	# deposito nella parete della trincea
	var g=m.g
	var w=g.w
	var q=w.J.nic[int(v[0])%w.J.nic.size()]
	g.pl.set_process(false)
	g.pl.vm.visible=false
	g.pl.x=q.x
	g.pl.z=q.z
	g.pl.y=q.f
	g.cam.position=Vector3(q.x+1.1,q.f+1.5,q.z-q.s*2.0)
	g.cam.look_at(Vector3(q.x-.2,q.f+.6,q.z+q.s*.5))
	g.cam.fov=70

func cambio(v):
	# artigliere che muore, torna fante, poi di nuovo artigliere, poi si esce al menu
	var g=m.g
	var p=g.pl
	print("NOTA inizio batteria ",p.bt!=null," uomo ",g.cm.batt[0].man!=null," z %.0f"%p.z)
	g.boom(p.x+6,p.z+3,1.05)
	await till([.5])
	p.bt.hit(Vector3(p.x+3,p.y,p.z+2),1.05)
	print("NOTA serventi vivi ",p.bt.crew.filter(func(q):return q.hp>0).size()," su ",p.bt.crew.size()," hp %.0f"%p.hp)
	p.set_class("fante","shotgun")
	if p.alive or p.dy!=null: p._final("prova") if p.dy!=null else p.hurt(999,Vector3(p.x,p.y,p.z+2))
	await till([1.0])
	if p.dy!=null: p._final("prova")
	await till([6.5])
	print("NOTA morto ",not p.alive," epitaffio ",p.dead_shown)
	p._respawn()
	await till([.6])
	print("NOTA fante: batteria ",p.bt!=null," uomo ",g.cm.batt[0].man!=null," z %.0f arma %s"%[p.z,p.W.name])
	p.set_class("artigliere","shotgun")
	p.hurt(999,Vector3(p.x,p.y,p.z+2))
	await till([1.0])
	if p.dy!=null: p._final("prova")
	await till([6.5])
	p._respawn()
	await till([.6])
	print("NOTA di nuovo artigliere ",p.bt!=null," z %.0f"%p.z)
	p.input("use")
	await till([.4])
	print("NOTA in piedi, seduto ",p.bt.sit," prompt ",p.prompt)
	p.key={"fwd":true}
	await till([4.0])
	p.key={}
	print("NOTA distanza dal centro %.1f y sul suolo %.2f"%[Vector2(p.x-p.bt.c.x,p.z-p.bt.c.z).length(),p.y-g.w.h(p.x,p.z)])
	m.quit_()
	await get_tree().process_frame
	await get_tree().process_frame
	print("NOTA menu, figli hud ",m.hud.get_child_count())

func _tasto(c,giu):
	var e
	if c<10:
		e=InputEventMouseButton.new()
		e.button_index=c
	else:
		e=InputEventKey.new()
		e.physical_keycode=c
		e.keycode=c
	e.pressed=giu
	Input.parse_input_event(e)
func _batti(id):
	var c=int(Keys.map[id].substr(1))
	_tasto(c,true)
	await till([.08])
	_tasto(c,false)
	await till([.08])
func tastiera(v):
	# tutta la sequenza dell'artigliere premendo tasti veri
	var g=m.g
	var p=g.pl
	var b=p.bt.b
	g.zero=g.t+60
	await till([1.2])
	var a0=b.az
	var e0=b.el
	for k in ["right","fwd"]:
		var c=int(Keys.map[k].substr(1))
		_tasto(c,true)
		await till([.6])
		_tasto(c,false)
	await till([.1])
	print("NOTA direzione %s -> %s, alzo %s -> %s"%[b.t_az(a0),b.t_az(b.az),b.t_el(e0),b.t_el(b.el)])
	var n=b.shells.duplicate()
	await _batti("fire")
	print("NOTA fuoco: ",n," -> ",b.shells," in caricamento %.1f s"%b.ready)
	print("NOTA segue il proietto ",p.bt.seg!=null)
	await _batti("jump")
	await _batti("melee")
	print("NOTA singolo ",b.single)
	await _batti("knife")
	print("NOTA proietto ",b.SH[b.k].n)
	await _batti("knife")
	await _batti("map")
	print("NOTA carta aperta ",p.sheet!=null)
	p.sheet.c=Vector2(5,g.w.tc(5,-1))
	await _batti("fire")
	await till([.3])
	print("NOTA ordine ",b.queue.map(func(q):return [q.who,q.k,q.n])," carta ",p.sheet!=null)
	await _batti("jump")
	await till([9.0])
	var L=b.lay(b.queue[0].x,b.queue[0].z,b.k) if not b.queue.is_empty() else null
	print("NOTA la squadra punta ",b.auto," scarto direzione %.5f alzo %.5f"%[b.az-L[0],b.el-L[1]] if L!=null else "")
	await _batti("use")
	await till([.3])
	print("NOTA in piedi ",not p.bt.sit)
	var c=int(Keys.map["fwd"].substr(1))
	_tasto(c,true)
	await till([1.5])
	_tasto(c,false)
	await till([.2])
	print("NOTA spostato a %.1f m dal centro, prompt %s"%[Vector2(p.x-p.bt.c.x,p.z-p.bt.c.z).length(),p.prompt])
	var q=p.bt.at(p.bt.gun.how.px.x-1.0,p.bt.gun.how.px.z-2.2)
	p.x=q.x
	p.z=q.z
	await till([.2])
	print("NOTA prompt al pezzo ",p.prompt)
	await _batti("use")
	print("NOTA di nuovo al pezzo ",p.bt.sit)

func sacchi(v):
	var w=m.g.w
	var B=w._bagh()
	var c={"tetto bunker":0,"sopra altri sacchi":0,"a mezz'aria":0}
	for e in w.dyn:
		if e.kind!="bag": continue
		for i in e.p.size():
			var p=e.p[i]
			if p.y<-50: continue
			var t=m.g.w.it(e,i)
			var bb=e.mm.mesh.get_aabb()
			var lo=1e9
			for k in 8:
				var q=t*bb.get_endpoint(k)
				lo=minf(lo,q.y-w.gy(q.x,q.z,q.y+.4))
			if lo<=.12: continue
			if w.roofed(p.x,p.z): c["tetto bunker"]+=1
			elif w._on_bag(B,p): c["sopra altri sacchi"]+=1
			else:
				c["a mezz'aria"]+=1
				if c["a mezz'aria"]<7: print("NOTA sacco %.1f %.1f quota %.2f sul suolo %.2f stacco %.2f trincea %d tetto ricovero %d"%[p.x,p.z,p.y,p.y-w.h(p.x,p.z),lo,w.in_trench(p.x,p.z),w.rfi(p.x,p.z)])
	print("NOTA ",c)

# ingresso di un ricovero: tipo, segno della linea, n-esimo, vista (c corridoio, a alto, d dentro, l lato)
func ing(v):
	var w=m.g.w
	var L=w.rooms.filter(func(r):return r.t==v[0] and (int(r.k)<0)==(v[1]=="-")) if v[0]!="nicchia" else w.J.nic.filter(func(q):return (int(q.k)<0)==(v[1]=="-"))
	if L.is_empty(): print("NOTA nessun ",v);return
	var r=L[mini(int(v[2]),L.size()-1)]
	var s=float(r.s)
	var c=m.g.cam
	var p=Vector3.ZERO
	var to=Vector3.ZERO
	if v[0]=="nicchia":
		p=Vector3(r.x-1.9,r.f+1.62,r.z-s*2.3)
		to=Vector3(r.x,r.f+1.0,r.z)
		if v[3]=="a": p=Vector3(r.x-2.5,r.f+4.2,r.z-s*4.0)
	else:
		match v[3]:
			"c": p=Vector3(r.x-1.7,r.f0+1.62,r.z0-s*1.9);to=Vector3(r.x,r.f0+.9,r.z0+s*1.0)
			"a": p=Vector3(r.x-4.0,r.f0+5.2,r.z0-s*3.8);to=Vector3(r.x,r.f0+1.4,(r.z+r.z0)*.5)
			"d": p=Vector3(r.x,r.f+1.55,r.z-s*(r.d*.5+.5));to=Vector3(r.x,r.f+.75,r.z+s*.8)
			"i": p=Vector3(r.x+r.w*.5-.3,r.f+1.45,r.z+s*(r.d*.5-.3));to=Vector3(r.x-.4,r.f+.95,r.z-s*r.d*.5)
			"g": p=Vector3(r.x,r.f0+1.60,r.z0-s*1.3);to=Vector3(r.x,r.f+.6,r.z)
	still([])
	m.g.pl.set_process(false)
	m.g.pl.set_physics_process(false)
	m.g.pl.vm.visible=false
	c.position=p
	c.look_at(to)
	c.fov=72
	m.g.w.update(c.position)
func scala(v):
	var w=m.g.w
	var l=w.ladders[int(v[0])]
	still([])
	m.g.pl.set_process(false);m.g.pl.set_physics_process(false);m.g.pl.vm.visible=false;m.g.cam.position=Vector3(l[0]-1.6,w.h(l[0],l[1]-.9)+1.6,l[1]+1.9)
	m.g.cam.look_at(Vector3(l[0],w.h(l[0],l[1])+.7,l[1]))
	w.update(m.g.cam.position)
func cart(v):
	var w=m.g.w
	print("NOTA cartelli ",w.boards.size()," imbocchi ",w.J.signs.size())
	if w.boards.is_empty(): return
	var b=w.boards[int(v[0])%w.boards.size()]
	still([])
	var d=b.n.global_basis.z
	m.g.pl.set_process(false);m.g.pl.set_physics_process(false);m.g.pl.vm.visible=false;m.g.cam.position=b.p+d*1.5+Vector3(d.z*.6,.15,0)
	m.g.cam.look_at(b.p)
	w.update(m.g.cam.position)
func scoppio(v):
	# granate in un ricovero, in un deposito, poi artiglieria: conta che cosa resta
	var g=m.g
	var w=g.w
	still([])
	m.god=true
	g.pl.set_process(false)
	g.pl.set_physics_process(false)
	g.pl.vm.visible=false
	var r=w.rooms.filter(func(q):return q.t=="brande")[0]
	ing(["brande","+","0","d"])
	await till([.5])
	await shot(v[0]+"a")
	g.mine_dugout([r.x,r.zt,r.k])
	await till([5.0])
	ing(["brande","+","0","d"])
	await till([.4])
	await shot(v[0]+"b")
	print("NOTA ricovero colpito %d volte, crollato %s"%[r.get("rotto",0),r.get("gone",false)])
	var D=w.inter.filter(func(q):return q.t=="deposito" and int(q.k)==1)
	var q=D[0]
	var s=float(q.rm.s)
	g.cam.position=Vector3(q.x-6,q.y+4.6,q.z-s*8)
	g.cam.look_at(Vector3(q.x,q.y+1.2,q.z))
	var n=0
	while not q.has("doom") and not q.has("smk") and n<9:
		g.boom(q.x+.3,q.z-.1,.48,null,150.0,q.y+.4)
		n+=1
		await till([.5])
	print("NOTA in fiamme o saltato dopo %d granate"%n)
	await till([1.0])
	await shot(v[0]+"c")
	var t0=g.t
	while w.inter.has(q) and g.t-t0<20: await till([.05])
	print("NOTA saltato %.1f s dopo; tetto via %s"%[g.t-t0,q.rm.get("gone",false)])
	await till([.45])
	await shot(v[0]+"d")
	await till([6.0])
	await shot(v[0]+"e")
	# artiglieria in pieno sul secondo deposito
	q=D[1]
	n=0
	while w.inter.has(q) and not q.has("doom") and not q.has("smk") and n<9:
		g.boom(q.x,q.z,1.05)
		n+=1
		await till([.4])
	print("NOTA secondo deposito: %d obici, crollato %s in fiamme %s"%[n,q.rm.get("gone",false),q.has("smk")])

func _giu(id): _tasto(int(Keys.map[id].substr(1)),true)
func _su(id): _tasto(int(Keys.map[id].substr(1)),false)
func mani(v):
	# granata tenuta, colpi contati, ferita e barra, HUD spento: con tasti veri
	var g=m.g
	var p=g.pl
	g.zero=g.t+99
	g.farT=1e9
	m.hud.visible=true
	p.x=6
	p.z=g.w.tc(6,1)-9
	p.y=g.w.h(p.x,p.z)
	p.yaw=PI
	p.pitch=.02
	p.gate=0
	await till([1.0])
	_giu("nade")
	await till([.9])
	print("NOTA granata in mano ",p.held," mano che mira ",p.mhF.visible)
	await shot(v[0]+"1")
	_su("nade")
	await till([.8])
	print("NOTA lanciata, restano ",p.nades_)
	await till([1.2])
	p.mag=3
	_giu("reload")
	await till([.7])
	print("NOTA conta colpi ",p.chk," ricarica ",p.rel)
	await shot(v[0]+"2")
	_su("reload")
	await till([.2])
	print("NOTA rilasciato: ricarica ",p.rel," conta ",p.chk)
	await _batti("reload")
	print("NOTA pressione breve: ricarica %.1f"%p.rel)
	await till([3.0])
	p.hp=48
	p.arm_=1
	p.leg_=2
	p.bleed=.4
	p.hitT=0
	await till([.6])
	await shot(v[0]+"3")
	await _batti("hud")
	await till([.5])
	print("NOTA scritte ",m.hudon," obiettivo visibile ",m.L.ot.visible)
	await _batti("hud")
	print("NOTA scritte ",m.hudon)
func mira2(v):
	# mirino dell'arma scelta; cannone da campagna tedesco
	var g=m.g
	var p=g.pl
	g.zero=g.t+99
	p.x=6
	p.z=g.w.tc(6,1)-9
	p.y=g.w.h(p.x,p.z)
	p.yaw=PI
	p.pitch=0
	p.gate=0
	p.W=Cls.weapon(g.sc,"assalto","lmg")
	p._view()
	p.mag=p.W.mag
	await till([.8])
	await shot(v[0]+"1")
	p.key={"aim":true}
	await till([.8])
	await shot(v[0]+"2")
	p.key={}
func pist(v):
	# medico in piedi, che mira, che cura; infermiere al suo posto
	var g=m.g
	still([])
	_campo()
	var x=6.0
	var z=g.w.tc(x,1)-12.0
	var L=[]
	for i in 3:
		var s=g._mk(0,x+i*1.5,z,PI if i!=1 else PI*.5)
		g.fer.medic(s)
		s.hp=1e9
		L.append(s)
	g.pl.set_process(false)
	g.pl.set_physics_process(false)
	g.pl.vm.visible=false
	g.cam.position=Vector3(x+1.6,g.w.h(x,z)+1.5,z-3.4)
	g.cam.look_at(Vector3(x+1.6,g.w.h(x,z)+1.1,z))
	g.cam.fov=50
	for k in 40:
		await get_tree().physics_frame
		for s in L: s.acc=-9
		L[0].tsp=0
		L[1].aim=true
		L[1].tsp=0
		L[2].aim=true
		L[2].want=PI
		L[1].want=PI*.5
	await shot(v[0]+"1")
	for k in 60:
		await get_tree().physics_frame
		for s in L: s.acc=-9
		L[0].tsp=1.35
		L[0].dx=-1.0
		L[0].dz=0.0
		L[0].want=-PI*.5
		L[1].aim=true
		L[2].aim=true
		L[2].fire_t=1.2
	await shot(v[0]+"2")
	print("NOTA infermieri ",g.sol.filter(func(s):return s.has_meta("inf")).size())
func assalto(v):
	# come si muovono gli assaltatori: quanto stanno fermi o accovacciati allo scoperto, quando arrivano
	var g=m.g
	m.god=true
	Engine.time_scale=3.0
	Engine.max_physics_steps_per_frame=24
	g.zero=g.t+1
	var n=0
	var cr=0
	var crb=0
	var fermi=0
	var sp=0.0
	var t0=g.t+1
	var arr=[]
	var port=0
	var portf=0
	var seen={}
	var mind=999.0
	while g.t-t0<float(v[0]):
		await get_tree().create_timer(.25,true,true).timeout
		for s in g.sol:
			if s.team==g.atk and s.st=="adv" and not s.med and not s.cmd:
				n+=1
				var buca=g.um._conca(g.w,s.x,s.z)>.22
				if s.crouch: crb+=int(buca);cr+=int(not buca)
				if s.tsp<.1 and not buca: fermi+=1
				sp+=s.sp
				mind=minf(mind,g.todo(s))
			if s.team==g.atk and s.st=="storm" and not seen.has(s.get_instance_id()): seen[s.get_instance_id()]=true;arr.append(g.t-t0)
		for j in g.um.jobs:
			if j.ph=="porta":
				port+=1
				portf+=int(g.w.in_trench(j.s.x,j.s.z)==0)
	arr.sort()
	print("NOTA campioni %d: in buca accovacciati %d%%, allo scoperto accovacciati %d%%, fermi allo scoperto %d%%, velocita' media %.1f"%[n,crb*100/maxi(1,n),cr*100/maxi(1,n),fermi*100/maxi(1,n),sp/maxi(1,n)])
	print("NOTA distanza minima %.0f m"%mind)
	print("NOTA arrivati in trincea %d, primo dopo %.0f s, meta' entro %.0f s; caduti %d/%d; breccia %s"%[arr.size(),arr[0] if arr else -1,arr[arr.size()/2] if arr else -1,g.lost,g.killed,g.breach])
	print("NOTA resi %s fucilati %s fuggiti %s trasportati %d; trasporto fuori trincea %d su %d campioni"%[g.um.presi,g.um.fucilati,g.um.fuggiti,g.um.fatti,portf,port])
	var ap=0
	for r in g.rag:
		if is_instance_valid(r.b) and r.b.sim==null and r.b.lay_.is_empty() and not r.has("carried") and r.t>4:
			var c=r.b.bone(0).origin
			if c.y-g.w.hb(c.x,c.z,c.y)>.65: ap+=1
	print("NOTA corpi %d, appesi a mezz'aria %d"%[g.rag.size(),ap])
	Engine.time_scale=1.0
func resa3(v):
	# un nemico si arrende a sei metri: si avvicina, viene risparmiato, resta in ginocchio; l'altro riprende la missione
	var g=m.g
	var p=_campo()
	p.x=60
	p.z+=30
	g.over=0
	var x=0.0
	var z=(g.w.tc(0,1)+g.w.tc(0,-1))*.5
	var a=g._mk(0,x,z+3,PI)
	a.st="storm"
	var e=g._mk(1,x,z-4,0.0)
	e.st="hold"
	seed(5)
	g.um.give_up(e)
	g.cam.position=Vector3(x+4.5,g.w.h(x,z)+1.8,z+1)
	var d0=Vector2(a.x-e.x,a.z-e.z).length()
	for i in 14:
		await till([.8])
		g.cam.look_at(Vector3((a.x+e.x)*.5,e.y+1.0,(a.z+e.z)*.5))
		if i==2: await shot(v[0]+"1")
		if e.st=="pris" and not e.has_meta("ft"): e.set_meta("ft",true);await till([1.6]);g.cam.look_at(Vector3(e.x,e.y+.8,e.z));await shot(v[0]+"2");break
		if e.hp<=0: print("NOTA fucilato");break
	print("NOTA distanza %.1f -> %.1f, stato %s, in ginocchio %.1f"%[d0,Vector2(a.x-e.x,a.z-e.z).length(),e.st,e.hd])
	# fuga
	var f=g._mk(1,x+6,g.w.tc(x+6,-1)+12,0.0)
	f.st="adv"
	g.atk=1
	g.own=-1
	g.tgt=1
	var ok=g.um.flee(f)
	var z0=f.z
	await till([3.0])
	print("NOTA fugge %s: da %.0f a %.0f (linea %.0f), velocita' %.1f, disarmato %s"%[ok,z0,f.z,g.w.tc(x+6,-1),f.sp,f.nogun])
func lama(v):
	# corpo a corpo: colpi necessari per zona, reazioni, danni del nemico
	var g=m.g
	var p=_campo()
	p.set_process(true)
	p.vm.visible=true
	p.set_physics_process(false)
	var f=Vector3(0,0,-1)
	for K in [[2,false],[1,false],[7,false],[2,true],[1,true],[7,true],[3,true]]:
		var e=g._mk(1,p.x,p.z-1.4,0.0)
		e.st="hold"
		await get_tree().physics_frame
		var n=0
		while e.hp>0 and n<12:
			p._blade(e,f,K[0],K[1])
			n+=1
			if K[1] and K[0]>2: break
		print("NOTA %s zona %d: %d colpi, vita %.0f, in ginocchio %s, agonia %s"%["baionetta" if K[1] else "coltello",K[0],n,e.hp,e.has_meta("gin"),("%.0f"%g.rag[-1].agony) if e.hp<=0 and g.rag else "-"])
		if e.hp>0: g.sol.erase(e);e.b.queue_free()
	# due nemici addosso: quanto dura il giocatore
	p.set_physics_process(true)
	p.hp=100
	p.gate=0
	for i in 2:
		var e=g._mk(1,p.x-1+i*2,p.z-3,0.0)
		e.st="storm"
		e.hp=1e9
		e.brave=1
	g.atk=1
	var t0=g.t
	var h0=p.hp
	while p.alive and g.t-t0<14:
		await till([.5])
		if p.hp<h0-1: print("NOTA %.1f s vita %.0f braccio %d gamba %d%s"%[g.t-t0,p.hp,p.arm_,p.leg_," stretta" if p.gr!=null else ""]);h0=p.hp
	print("NOTA vivo ",p.alive," a terra ",p.dy!=null)
func segui(v):
	var g=m.g
	var p=g.pl
	var b=p.bt.b
	g.zero=g.t+99
	var L=b.lay(5,g.w.tc(5,-1),b.k)
	b.az=L[0]
	b.el=L[1]
	b.ready=0
	p.gate=0
	await till([.5])
	await _batti("fire")
	var s=p.bt.seg
	print("NOTA segue ",s!=null," durata %.1f s"%s.T if s!=null else "")
	if s==null: return
	for e in [[.03,"1"],[.45,"2"],[.9,"3"]]:
		while p.bt.seg!=null and p.bt.seg.t<e[0]*s.T: await get_tree().process_frame
		await shot(v[0]+e[1])
	while p.bt.seg!=null and p.bt.seg.fine<.35: await get_tree().process_frame
	await shot(v[0]+"4")
	var d=g.cam.position.distance_to(s.P)
	print("NOTA scoppio a %.0f m dalla camera, bersaglio mancato di %.0f m"%[d,Vector2(s.P.x-5,s.P.z-g.w.tc(5,-1)).length()])
	await till([2.6])
	print("NOTA tornato al pezzo ",p.bt.seg==null)
func volti(v):
	# primo piano di sei facce per divisa: kit, seme, distanza
	var g=m.g
	_campo()
	var p=g.pl
	p.set_physics_process(false)
	still([])
	var kits=v[0].split("+")
	var n=int(v[1])
	for q in get_tree().get_nodes_in_group("volti"): q.free()
	for i in n:
		var k=kits[i%kits.size()]
		var s=g._mk(0,p.x+(i-(n-1)*.5)*.36,p.z-3,0)
		s.b.queue_free()
		s.b=SBody.new()
		g.add_child(s.b)
		s.b.add_to_group("volti")
		s.b.setup(k,fposmod(.071+i*.1618034*float(v[2]),1.0))
		s.b.st.y=.25
		s.b.push()
		s.y=p.y
		s.b.position=Vector3(s.x,p.y,s.z)
		s.b.play("idle",0)
		s.b.ap.advance(.1+i*.3)
		g.um.rot(s.b.sk,SBody.HEAD,-.12)
		g.um.rot(s.b.sk,SBody.NECK,-.05)
		if v.size()>3 and s.b.helmet: s.b.helmet.visible=false;s.b.hide|=1<<13;s.b.push()
		g.sol.erase(s)
	g.cam.position=Vector3(p.x,p.y+1.60,p.z-3+1.0)
	g.cam.look_at(Vector3(p.x,p.y+1.60,p.z-3))
	g.cam.fov=30
	g.w.update(g.cam.position)

func tempo(v):
	# porta subito il tempo nello stato voluto
	var g=m.g
	g.mt.on=true
	g.mt.vai(v[0],.01)
	g.mt.prox=1e9
	if v.size()>1: g.mt.bag=float(v[1]);g.mt.nev=float(v[1])
	g.mt.last=-1
func tempi(v):
	# sequenza simulata di venti minuti: stati attraversati e durata
	var M=load("res://src/meteo.gd").new(m.g,true)
	var L=[M.st]
	var c=M.st
	for i in 1200*4:
		M.update(.25)
		if M.st!=c: c=M.st;L.append(c)
	print("NOTA cieli in venti minuti: ",L," suolo bagnato %.2f"%M.bag)
func nasce(v):
	# capitano accanto al rifugio, segno col tasto, rinascita nella trincea da tenere in ogni difesa
	var g=m.g
	var p=g.pl
	p.set_class("comandante","shotgun")
	p.spawn()
	var q=g.w.hq.filter(func(e):return e.tm==0)
	if q.is_empty(): print("NOTA nessun rifugio");return
	print("NOTA capitano a %.1f m dal periscopio, dentro la trincea %s"%[Vector2(p.x-q[0].peri.x,p.z-q[0].peri.z).length(),g.w.in_trench(p.x,p.z)>0])
	_giu("look")
	await till([.4])
	var L=g.marks.get_children().filter(func(c):return c is Label3D and c.visible).map(func(c):return c.text)
	print("NOTA segni ",L)
	_su("look")
	p.set_class("fante","shotgun")
	p.spawn()
	for e in [["def",1,g.rear(),g.keep()],["def",1,-1,1],["att",0,1,-1],["att",0,g.keep(),g.last()]]:
		g._begin(e[0],e[1],e[2],e[3],30)
		p.spawn()
		var k=0
		var bd=1e9
		for l in g.w.tr:
			var d=absf(p.z-g.w.tc(p.x,l))
			if d<bd: bd=d;k=l
		print("NOTA fase %s, linea contesa %d, di partenza %d: rinasce nella linea %d (a %.1f m)"%[e[0],e[3],e[2],k,bd])
func hqart(v):
	# quanti colpi nemici cadono vicino al rifugio del comando, su mille mirati li'
	var g=m.g
	var q=g.w.hq.filter(func(e):return e.tm==0)[0]
	var b=g.art.bat.filter(func(e):return e.side==1)[0]
	var n=0
	for i in 1000:
		g.art.sh.clear()
		g.art.fire(b,q.x,q.z+6)
		if Vector2(g.art.sh[-1].p.x-q.x,g.art.sh[-1].p.z-q.z-6).length()<12: n+=1
	g.art.sh.clear()
	print("NOTA colpi entro 12 m dal comando, mirandolo: %d su 1000"%n)
func can96(v):
	var g=m.g
	var p=g.pl
	g.zero=g.t+99
	for c in g.gn.cans:
		if c.hp>0 and c.team==0:
			p._sit(c)
			await till([1.0])
			await shot(v[0]+"1")
			await _batti("aim")
			await till([.8])
			await shot(v[0]+"2")
			print("NOTA cannone ",c.name)
			return
	print("NOTA nessun cannone mio")
# --- ricoveri: chi entra senza passare dalla porta, chi sta dentro la terra, danni da fuori
func porte(v):
	var g=m.g
	var W=g.w
	var T:float=float(v[0])
	var bad:=0
	var good:=0
	var earth:=0
	var eg:={}
	var tot:=0
	var prev:={}
	var t0:float=g.t
	while g.t-t0<T:
		await get_tree().physics_frame
		for s in g.sol:
			if s.down>0: prev.erase(s);continue
			tot+=1
			var a:int=s.rm
			var b:int=prev.get(s,a)
			if a>0 and b==0: bad+=1
			if a>0 and b==-a: good+=1
			prev[s]=a
			var i:int=W.rfi(s.x,s.z)
			if i>0 and a==0 and s.y<W.rfs[i-1].und-.45 and not W.rfs[i-1].room.has("nicchia"):
				var rm=W.rfs[i-1].room
				var u:float=(s.z-rm.z0)*rm.dr
				if u>.05: earth+=1;eg[s]="%s dx %.2f u %.2f y-f0 %.2f %s"%[rm.t,s.x-rm.x,u,s.y-rm.f0,s.st]
	print("PORTE giuste %d, sbagliate %d, nella terra %d passi su %d (%d uomini) %s"%[good,bad,earth,tot,eg.size(),str(eg.values().slice(0,4))])
func assedio(v):
	# un nemico dentro ogni tipo di ricovero, otto uomini fuori che lo cercano da tutte le parti, anche dal tetto
	var g=m.g
	var W=g.w
	g.zero=g.t-10
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	for k in g.mgs: k.gun=null
	g.ui.god=true
	var R=W.rooms.filter(func(r):return absf(r.x)<80 and int(r.k)<0)
	var L:=[]
	for q in mini(6,R.size()):
		var r=R[q*maxi(1,R.size()/6)]
		var e=g._mk(1,r.x+.8,r.z,0);e.y=r.f;e.st="hold";e.gar={"x":r.x+.8,"z":r.z,"t":1e9};e.hp=1e9;e.nade=0;e.nogun=true;e.ln=int(r.k);e.set_meta("mai",true)
		e.rm=W.sotto(e.x,e.z,e.y)
		for i in 6:
			var a:=i*TAU/6
			var s=g._mk(0,r.x+cos(a)*6,r.z+sin(a)*6,0)
			s.y=W.gy(s.x,s.z,1e3);s.st="storm";s.nade=0;s.hp=1e9;s.cd=1e9;s.brave=1;L.append([s,r,0,s.y>r.f0+1.2])
	var pr:={}
	var t0:float=g.t
	var bad:=0
	while g.t-t0<float(v[0]):
		await get_tree().physics_frame
		g.tgt=-1
		for e in L:
			var s=e[0]
			s.cd=maxf(s.cd,1.0) if absf(s.y-e[1].f)>1 else s.cd
			if s.rm>0 and pr.get(s,s.rm)==0: bad+=1
			if s.rm==e[1].n and e[2]==0: e[2]=g.t-t0
			pr[s]=s.rm
	var ok:=0
	var su:=0
	for e in L:
		ok+=int(e[2]>0)
		su+=int(e[0].rm==0 and W.rfi(e[0].x,e[0].z)>0 and e[0].y>e[1].f0+1.0)
	print("ASSEDIO entrati %d su %d, passaggi irregolari %d, rimasti sul tetto %d"%[ok,L.size(),bad,su])
	for e in L.filter(func(e):return e[2]==0).slice(0,40):
		var s=e[0]
		var f=g._foe(s)
		var a=W.node(s.x,s.z)
		var b=W.node(f[0].x,f[0].z)
		var n=W.step_to(a,b)
		print("  fuori: %s dx %.1f u %.1f y %.1f st %s sp %.1f | meta %.1f %.1f d %.1f | nodo %s -> %s -> %s | tr %d rm %d stuck %.1f"%[e[1].t,s.x-e[1].x,(s.z-e[1].z0)*e[1].dr,s.y-e[1].f0,s.st,s.sp,f[0].x-s.x,f[0].z-s.z,f[1],W.nodes[a]-Vector3(s.x,0,s.z) if a>=0 else "-",W.nodes[n]-Vector3(s.x,0,s.z) if n>=0 else "-",W.nodes[b]-Vector3(f[0].x,0,f[0].z) if b>=0 else "-",W.in_trench(s.x,s.z),s.rm,s.stuck])
func riparo(v):
	var g=m.g
	var W=g.w
	var p=g.pl
	g.zero=g.t-10
	g.ui.god=false
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	g.art.bat=[]
	for ty in ["brande","piccolo","comando","infermeria"]:
		var L=W.rooms.filter(func(r):return r.t==ty and int(r.k)>0 and not r.get("gone",false))
		if L.is_empty(): continue
		var r=L[0]
		p.x=r.x+.6;p.z=r.z;p.y=r.f;p.hp=100;p.alive=true
		var s=g._mk(0,r.x-.6,r.z,0);s.y=r.f;s.rm=r.n;s.st="mg";s.hp=100
		await w(.2)
		for i in 14: g.boom(r.x+randf_range(-2.5,2.5),r.z+randf_range(-3,3),[.75,1.05,1.55][i%3])
		for i in 4: g.boom(r.x+randf_range(-.8,.8),r.z0-r.dr*randf_range(.3,1.5),1.05)
		await w(.4)
		var h0=p.hp
		var a0=p.alive
		var sv:bool=s.hp>0
		print("RIPARO %s: giocatore vivo %s (%d), soldato vivo %s, tetto in piedi %s"%[ty,a0,h0,sv,not r.get("gone",false)])
		g.boom(r.x,r.z,.48,null,150.0,r.f+.3)
		await w(.2)
		print("   granata dentro: giocatore vivo %s, soldato vivo %s"%[p.alive and p.dy==null,s.hp>0])
		if g.sol.has(s): g.sol.erase(s);s.b.queue_free()
		if not p.alive or p.dy!=null:
			p.dy=null
			p.spawn()
# oggetti in mezzo ai passaggi: distanza dall'asse fra i punti di percorso collegati
func corridoi(v):
	var W=m.g.w
	var seg:=[]
	var gr:={}
	for i in W.nodes.size():
		var a:Vector3=W.nodes[i]
		for kx in range(-1,2): for kz in range(-1,2):
			for j in W.grid.get(Vector2i(floori(a.x/4)+kx,floori(a.z/4)+kz),[]):
				if j>i and W.step_to(i,j)==j:
					var b:Vector3=W.nodes[j]
					seg.append([Vector2(a.x,a.z),Vector2(b.x,b.z)])
					var c:=(Vector2(a.x,a.z)+Vector2(b.x,b.z))*.5
					var k:=Vector2i(floori(c.x/3),floori(c.y/3))
					if not gr.has(k): gr[k]=[]
					gr[k].append(seg[-1])
	var cnt:={}
	var ex:={}
	for d in W.dyn:
		if d.wr>0 or d.kind in ["duck"]: continue
		var bb:AABB=d.mm.mesh.get_aabb()
		var nm:String=d.kind
		if nm=="":
			var o=d.mm.mesh.resource_path if d.mm.mesh.resource_path!="" else d.mm.mesh.resource_name
			nm="%s %s %.2v"%[o.get_file(),d.nn.material_override.resource_name if d.nn.material_override else "",bb.size]
		for i in d.p.size():
			var p0:Vector3=d.p[i]
			if p0.y<-50: continue
			var t:Transform3D=m.g.w.it(d,i)
			var B:AABB=t*bb
			var c:=B.get_center()
			var f:float=W.h(c.x,c.z)
			if W.in_trench(c.x,c.z)==0: continue
			if B.end.y<f+.16 or B.position.y>f+1.55: continue
			var P:=Vector2(c.x,c.z)
			var best:=9.0
			for kx in range(-1,2): for kz in range(-1,2):
				for s in gr.get(Vector2i(floori(c.x/3)+kx,floori(c.z/3)+kz),[]):
					best=minf(best,Geometry2D.get_closest_point_to_segment(P,s[0],s[1]).distance_to(P))
			if best<.42 and W.sotto(c.x,c.z,f+.1)<=0:
				if nm.begins_with("  (1.00") or nm.begins_with(" (1.00"):
					var mt=d.nn.material_override
					for q in ["legno","interno","terra","tronchi","ferro","carta","nastro","panno"]: if W._surf(q)==mt: nm=q
					nm+=" %.1v alto %.1f sopra %.1f %s"%[B.size,B.position.y-f,B.end.y-f,"nicchia/porta" if not W._libero(c.x,c.z) else ("barricata" if W.bar_near(c.x,c.z,2.0)!=null else "")]
				cnt[nm]=cnt.get(nm,0)+1
				ex[nm]="%.1f %.1f d %.2f"%[c.x,c.z,best]
	var tot:=0
	for k in cnt: tot+=cnt[k];print("   ",cnt[k]," ",k," es. ",ex[k])
	print("CORRIDOI oggetti in mezzo %d, tratti %d"%[tot,seg.size()])
func misure(v):
	for n in ["wooden_table_02","wine_bottles_01","vintage_oil_lamp","shovel","picke_dirty_01","corpse","wooden_bucket_01","rubber_boots","old_military_crate","folding_wooden_stool","can_rusted"]:
		for e in World.model_mesh(n): print("MISURA ",n," ",e[1]*e[0].get_aabb())
# medico con la pistola: rannicchiato e in piedi, su terreno piano e davanti alla parete della trincea
func medpist(v):
	var g=m.g
	var W=g.w
	g.ui.god=true
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	g.art.bat=[]
	var p=g.pl
	p.set_process(false);p.set_physics_process(false);p.vm.visible=false
	var X:float=float(v[1]) if v.size()>1 else 6.0
	var k:=int(v[0])
	var zc:float=W.tc(X,k)
	var N:=[]
	for i in 4:
		# 0 crouch verso la parete, 1 crouch lungo la trincea, 2 in piedi, 3 allo scoperto
		var x:float=X+[0.0,1.6,3.2,0.0][i]
		var z:float=W.tc(x,k)-(9.0 if i==3 else 0.0)
		var s=g._mk(0,x,z,[PI,PI/2,PI,PI][i])
		g.fer.medic(s)
		if not s.gt in ["webley","luger","ruby"]: g._give(s,"ruby")
		s.want=s.yaw;s.acc=-1e9;s.crouch=i!=2;s.aim=true;s.st="mg";s.hp=1e9
		N.append(s)
	var e=g._mk(1,X,zc-22,0)
	e.acc=-1e9;e.st="hold";e.hp=1e9
	await w(1.6)
	for i in 4:
		var s=N[i]
		var c:=Vector3(s.x,s.y+.85,s.z)
		for q in [[-1.35,"lato"],[-2.5,"tre"]]:
			var a:float=s.yaw+q[0]
			var o:=c+Vector3(sin(a),0,cos(a))*1.45+Vector3(0,.45,0)
			o.y=maxf(o.y,W.h(o.x,o.z)+.35)
			g.cam.position=o;g.cam.look_at(c,Vector3.UP);g.cam.fov=52
			await w(.35)
			await shot("mp_%d_%s"%[i,q[1]])
func fps_(n:int)->float:
	var t0:=Time.get_ticks_usec()
	for i in n: await get_tree().process_frame
	return n*1e6/(Time.get_ticks_usec()-t0)
func peris(v):
	var g=m.g
	var p=g.pl
	var q=g.w.hq.filter(func(q):return q.tm==0)[0]
	p.x=q.peri.x;p.z=q.peri.z;p.y=g.w.h(p.x,p.z)
	var f0:float=await fps_(60)
	var t0:=Time.get_ticks_usec()
	p._peri_on(q)
	var t1:=Time.get_ticks_usec()
	# punta sulla linea nemica
	var X:=clampf(q.peri.x+float(v[1]) if v.size()>1 else q.peri.x,-90,90)
	var Z:float=g.w.tc(X,-1)
	var o:Vector3=q.eye
	p.yaw=atan2(X-o.x,Z-o.z)
	p.pitch=atan2(g.w.h(X,Z)+1.8-o.y,Vector2(X-o.x,Z-o.z).length())
	g.w.lente(0)
	await w(1.2)
	await shot(v[0]+"_senza")
	g.w.lente(7.0)
	await w(1.2)
	var f1:float=await fps_(60)
	await shot(v[0]+"_con")
	p.szoom=true
	await w(1.0)
	var f2:float=await fps_(60)
	await shot(v[0]+"_zoom")
	p._peri_off()
	await w(.3)
	print("PERISCOPIO vede %d punti su 13, alto %.1f"%[q.get("vede",-1),q.eye.y-g.w.h(q.peri.x,q.peri.z)])
	print("PERISCOPIO distanza %.0f m, accensione %.1f ms, fotogrammi: prima %.0f, oculare %.0f, ingrandito %.0f, resti %d"%[Vector2(X-o.x,Z-o.z).length(),(t1-t0)/1000.0,f0,f1,f2,g.w.lenti.size()])
func carta(v):
	m.hud.visible=true
	var g=m.g
	g.cm.miT=0
	g.zero=g.t+25
	await w(2.0)
	g.pl.input("map")
	await w(.6)
	await shot(v[0]+"_carta")
	g.pl.sheet.zoom(1);g.pl.sheet.zoom(1);g.pl.sheet.zoom(1)
	g.pl.sheet.move(Vector2(60,-40))
	await w(.8)
	await shot(v[0]+"_carta2")
	for i in 9: g.pl.sheet.zoom(-1)
	await w(.8)
	await shot(v[0]+"_carta3")
	g.pl.input("map")
	print("COMPITO ",g.obj)
func pezzov(v):
	m.hud.visible=true
	# ordine, telecamera sul pezzo, volo, scoppio
	var g=m.g
	var p=g.pl
	g.zero=g.t-5
	g.ui.god=true
	var k:=int(v[1])
	g.cm.sel=k
	g.cm.wait[0]=0
	var X:=clampf(p.x,-60,60)
	g.cm.ask(X,g.w.tc(X,-2))
	g.cm.ask(X,g.w.tc(X,-2))
	var t0:float=g.t
	p.input("pezzo")
	var nb:=0
	var stat:="";var seen:={}
	var last:=-1
	while g.t-t0<float(v[2]):
		await get_tree().process_frame
		var s:=int((g.t-t0)/1.5)
		var ph:String=("volo" if p.oss.seg.fine<0 else "scoppio") if p.oss.seg!=null else ("sparo" if p.oss.kick>.75 else p.oss.fase)
		if ph!=stat:
			stat=ph
			print("PEZZO %.1f s: %s (ld %.2f)"%[g.t-t0,ph,p.oss.ld])
			seen[ph]=int(seen.get(ph,0))+1
			if seen[ph]==1 or ph in ["scoppio"]:
				await w(.05 if ph=="volo" else .7)
				if nb<14: await shot("%s_%d_%02d"%[v[0],k,nb]);nb+=1
	print("PEZZO stato finale guarda %s colpi %s"%[p.guarda,g.cm.batt[0].shells])
	p.input("pezzo")
	await w(.3)
	print("PEZZO dopo V: guarda %s, distanza camera-giocatore %.1f"%[p.guarda,g.cam.position.distance_to(p.eye())])
func cambi(v):
	var g=m.g
	var p=g.pl
	g.zero=g.t-1
	g.ui.god=true
	for c in ["medico","comandante","artigliere","fiamme","assalto","comandante","fante","artigliere","medico"]:
		var n0:int=g.sol.filter(func(s):return s.team==0).size()
		var P:=Vector3(p.x,p.y,p.z)
		var da:String=p.cls
		p.cambia(c,"smg")
		await w(2.0)
		var qui=null
		for s in g.sol: if s.team==0 and s.pos().distance_to(P)<7: qui=s if qui==null or s.pos().distance_to(P)<qui.pos().distance_to(P) else qui
		print("CAMBIO %s -> %s: ora %s, uomini %d -> %d, spostato di %.0f m, al posto di prima %s, batteria %s, telecamera sui pezzi %s"%[da,c,p.cls,n0,g.sol.filter(func(s):return s.team==0).size(),P.distance_to(Vector3(p.x,p.y,p.z)),"%s med %s cmd %s fl %s %s"%[qui.st,qui.med,qui.cmd,qui.fl,qui.gt] if qui else "nessuno",g.cm.batt[0].man!=null,g.spe!=null])
func senzapioggia(v):
	var g=m.g
	for s0 in [true,false]:
		m.pioggia=s0
		var h:={}
		for i in 60:
			var q=load("res://src/meteo.gd").new(g,true)
			for j in 40:
				q.prox=0;q.tr=1.0
				q.update(.01)
				h[q.st]=h.get(q.st,0)+1
				for e in 30: q.update(1.0)
				if q.v.p>.3: h["acqua"]=h.get("acqua",0)+1
		print("METEO pioggia ammessa ",s0," ",h)
	m.pioggia=0
func menu_(v):
	m.pause()
	await w(.5)
	await shot(v[0]+"_pausa")
	m.meteo=false;m._terzatext()
	await w(.3)
	await shot(v[0]+"_pausa2")
	m.resume()
	m.brief(m.sid)
	m.hud.visible=false
	m.meteo=true;m._terzatext()
	await w(.4)
	await shot(v[0]+"_scheda")
	m.show_("")
# foto di un attrezzo addossato alla parete, vista lungo il passaggio
func attrezzo(v):
	var W=m.g.w
	var n:=0
	for d in W.dyn:
		if not d.mm.mesh.resource_path.contains(v[0]): continue
		for i in d.p.size():
			var q:Vector3=d.p[i]
			if q.y<-50 or n>=int(v[1]): continue
			var a:int=W.node(q.x,q.z)
			if a<0: continue
			var N:Vector3=W.nodes[a]
			var L:Array=W.near_links(a)
			if L.is_empty(): continue
			var M:Vector3=W.nodes[L[0]]
			var u:=Vector2(M.x-N.x,M.z-N.z).normalized()
			var p=m.g.pl
			p.set_process(false);p.set_physics_process(false);p.vm.visible=false
			var o:=Vector3(N.x-u.x*2.0,0,N.z-u.y*2.0)
			o.y=W.h(N.x,N.z)+1.6
			m.g.cam.position=o
			m.g.cam.look_at(Vector3(lerpf(N.x,q.x,.5),o.y-.75,lerpf(N.z,q.z,.5))+Vector3(u.x,0,u.y)*.3,Vector3.UP)
			m.g.cam.fov=70
			await w(.8)
			await shot("%s_%s_%d"%[v[2],v[0].left(5),n]);n+=1

# granata tenuta in mano: foto con le scritte accese, poi dove cade davvero rispetto al centro dell'immagine
func dita(v):
	var g=m.g
	var p=g.pl
	m.hud.visible=true
	p.key={}
	p.input("nade")
	await w(1.0)
	await shot(v[0]+"_tenuta")
	p.held=false
	await w(.25)
	var n=null
	var t0:float=g.t
	var L=null
	while g.t-t0<4.0:
		await get_tree().process_frame
		if not g.nades.is_empty(): n=g.nades[0]
		if n!=null and L==null and n.p.y<g.w.gy(n.p.x,n.p.z,n.p.y+.3)+.12:
			L=n.p
			var q:Vector2=g.cam.unproject_position(L)
			print("NOTA granata: tocca terra a %.0f m, scarto dal centro %s su %s"%[Vector2(L.x-p.x,L.z-p.z).length(),(q-get_viewport().get_visible_rect().size*.5).round(),get_viewport().get_visible_rect().size])
	print("NOTA granate rimaste ",p.nades_)
# cammina da un ricovero all'altro per tutto il campo, dalla propria linea a quella nemica: e' il percorso che faceva chiudere il gioco
func traversata(v):
	var W=m.g.w
	var p=m.g.pl
	m.g.ui.god=true
	var L=W.rooms.duplicate()
	L.sort_custom(func(a,b):return a.z>b.z)
	var n:=0
	for r in L:
		p.x=r.x;p.z=r.z;p.y=r.f
		await w(float(v[0]))
		n+=1
	print("TRAVERSATA %d ricoveri visitati, sonde %d, oggetti sonda %d"%[n,W.stanze.size(),W.find_children("*","ReflectionProbe",true,false).size()])
# fotogrammi di una battaglia vera: distribuzione e scatti, con che cosa succedeva in quel momento
func scatti(v):
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var g=m.g
	var A:=[]
	var W:=[]
	var t0:float=g.t
	var last:=Time.get_ticks_usec()
	var no:=0
	while g.t-t0<float(v[1]):
		var s0:=[g.sol.size(),g.rag.size(),g.deb.size(),g.art.sh.size(),g.get_child_count(),g.w.dyn.size()]
		var co:int=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		var pi0:=_pip()
		await get_tree().process_frame
		var n:=Time.get_ticks_usec()
		var d:=(n-last)/1000.0
		last=n
		A.append(d)
		no+=1
		var cr:=""
		if "CR" in g:
			var kk:Array=g.CR.keys()
			kk.sort_custom(func(a,b):return g.CR[a]>g.CR[b])
			for k in kk.slice(0,12): cr+=" %s %.1f"%[k,g.CR[k]/1000.0]
			g.CR.clear()
		if no>20: W.append([d,cr+(" | %s>%s gpu %.0f cpu %.0f ora %.1f"%[pi0,_pip(),RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()),RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()),Time.get_ticks_msec()/1000.0])+" | t %.1f fis %.1f proc %.1f sol %d>%d corpi %d>%d pezzi %d>%d colpi %d>%d nodi %d>%d pip %d"%[g.t-g.zero,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000,Performance.get_monitor(Performance.TIME_PROCESS)*1000,s0[0],g.sol.size(),s0[1],g.rag.size(),s0[2],g.deb.size(),s0[3],g.art.sh.size(),co,Performance.get_monitor(Performance.OBJECT_NODE_COUNT),Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)+Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)+Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION)]])
	var B:=A.slice(20)
	B.sort()
	var su:=0.0
	for e in B: su+=e
	print("SCATTI %s media %.1f fps, mediana %.1f ms, 95%% %.1f, 99%% %.1f, peggiore %.1f, oltre 50 ms %d su %d"%[v[0],1000.0*B.size()/su,B[B.size()/2],B[int(B.size()*.95)],B[int(B.size()*.99)],B[-1],B.filter(func(e):return e>50).size(),B.size()])
	W.sort_custom(func(a,b):return a[0]>b[0])
	for e in W.slice(0,int(v[2]) if v.size()>2 else 12): print("SCATTI   %.0f ms: %s"%e)

# un razzo illuminante, poi una granata, a freddo: chi blocca il gioco la prima volta?
func razzo(v):
	var g=m.g
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for prova in [["niente",0],["razzo",1],["razzo di nuovo",1],["granata",2],["granata di nuovo",2],["morte",3],["morte di nuovo",3],["sparo",4]]:
		var M:=0.0
		var S:=0.0
		if prova[1]==1: g.flare(g.cam.global_position+Vector3(3,2,-14))
		if prova[1]==2: g.boom(g.cam.global_position.x+2,g.cam.global_position.z-14,1.05)
		if prova[1]==3:
			for s in g.sol:
				if s.team==0:
					s.x=g.cam.global_position.x-2;s.z=g.cam.global_position.z-7;s.y=g.w.h(s.x,s.z);s.b.position=s.pos();s.hp=100
					var t0:=Time.get_ticks_usec()
					g.fire(s.pos()+Vector3(0,1.3,8),Vector3(0,0,-1),g.pl,0,2.0)
					print("SCATTI    sparo mortale: %.1f ms"%((Time.get_ticks_usec()-t0)/1000.0))
					break
		var l:=Time.get_ticks_usec()
		for i in 110:
			await get_tree().process_frame
			var n:=Time.get_ticks_usec()
			M=maxf(M,(n-l)/1000.0);S+=(n-l)/1000.0;l=n
		print("SCATTI %s: peggiore %.0f ms, media %.1f ms"%[prova[0],M,S/110])

func _pip()->Array: return [Performance.PIPELINE_COMPILATIONS_CANVAS,Performance.PIPELINE_COMPILATIONS_MESH,Performance.PIPELINE_COMPILATIONS_SURFACE,Performance.PIPELINE_COMPILATIONS_DRAW,Performance.PIPELINE_COMPILATIONS_SPECIALIZATION].map(func(m):return int(Performance.get_monitor(m)))

func raggi(v):
	var g=m.g
	var W=g.w
	var tot:={}
	var mx:={}
	var add:=func(n:String,t0:int)->void:
		var d:=(Time.get_ticks_usec()-t0)/1000.0
		tot[n]=tot.get(n,0.0)+d
		mx[n]=maxf(mx.get(n,0.0),d)
	for i in 300:
		var s=g.sol[randi()%g.sol.size()]
		var e=g.sol[randi()%g.sol.size()]
		var o:=Vector3(s.x,W.h(s.x,s.z)+1.45,s.z)
		var d:=(Vector3(e.x,W.h(e.x,e.z)+1.1,e.z)-o).normalized()
		if d.length()<.5: continue
		var t0:=Time.get_ticks_usec()
		W._terrain_ray(o,d,380.0,7.6e-6);add.call("terreno",t0)
		t0=Time.get_ticks_usec()
		W.ground_ray(o,d,380.0);add.call("terreno e bunker",t0)
		t0=Time.get_ticks_usec()
		g._tanks();add.call("serbatoi",t0)
		t0=Time.get_ticks_usec()
		g.ray(o,d,380.0,s);add.call("tutto",t0)
		t0=Time.get_ticks_usec()
		W.los(o,o+d*120.0);add.call("vista",t0)
		if i%10==0: await get_tree().physics_frame
	for n in tot: print("RAGGI %s media %.2f ms, massimo %.1f"%[n,tot[n]/300.0,mx[n]])
func raffiche(v):
	var g=m.g
	var mn:={}
	var t0:float=g.t
	while g.t-t0<float(v[0]):
		await get_tree().physics_frame
		for q in g.mgs:
			var k:="%d %.0f"%[q.k,q.x]
			mn[k]=minf(mn.get(k,0.0),q.t)
	print("RAFFICHE arretrato peggiore per mitragliatrice (s): ",mn)
# quanto costa alla scheda grafica ogni effetto, a vista ferma
func effetti(v):
	var g=m.g
	var E:Environment=g.env.env
	var r=get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(r,true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var sun=g.env.sun
	var mis:=func()->float:
		for i in 25: await get_tree().process_frame
		var s:=0.0
		for i in 40:
			await get_tree().process_frame
			s+=RenderingServer.viewport_get_measured_render_time_gpu(r)
		return s/40
	var b0:float=await mis.call()
	print("EFFETTI tutto acceso: %.1f ms"%b0)
	var L:={"ombre":func(on):sun.shadow_enabled=on,"ssao":func(on):E.ssao_enabled=on,"ssil":func(on):E.ssil_enabled=on,"ssr":func(on):E.ssr_enabled=on,"nebbia volumetrica":func(on):E.volumetric_fog_enabled=on,"glow":func(on):E.glow_enabled=on,"erba e zolle":func(on):for c in g.w.carpets:c.visible=on,"ombre di contatto":func(on):sun.shadow_contact_shadows_allow=on,"riflessi stanze":func(on):for c in g.w.sonde:c.visible=on,"pioggia finale e post":func(on):m.post.visible=on,"particelle":func(on):for k in g.fx.P:g.fx.P[k].visible=on}
	var st:={"ssil":E.ssil_enabled,"ssr":E.ssr_enabled,"nebbia volumetrica":E.volumetric_fog_enabled,"ssao":E.ssao_enabled,"ombre di contatto":sun.shadow_contact_shadows_allow}
	for k in L:
		if st.has(k) and not st[k]: continue
		L[k].call(false)
		var b:float=await mis.call()
		L[k].call(true)
		print("EFFETTI   %s: %.1f ms"%[k,b0-b])
	var sc=get_viewport().scaling_3d_scale
	get_viewport().scaling_3d_scale=sc*.85
	print("EFFETTI   risoluzione interna -15%%: %.1f ms"%(b0-await mis.call()))
func gruppi(v):
	var g=m.g
	var r=get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(r,true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var mis:=func()->Array:
		for i in 25: await get_tree().process_frame
		var s:=0.0
		var c:=0.0
		for i in 40:
			await get_tree().process_frame
			s+=RenderingServer.viewport_get_measured_render_time_gpu(r)
			c+=RenderingServer.viewport_get_measured_render_time_cpu(r)
		return [s/40,c/40,Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1e6,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
	var G:={"terreno":[],"soldati":[],"alberi e fissi":[],"oggetti trincea":[],"orizzonte":[],"singoli (ricoveri, cartelli)":[]}
	for c in g.w.get_children():
		if c is MeshInstance3D: G["terreno" if c.material_override==g.w.tmat else "singoli (ricoveri, cartelli)"].append(c)
		elif c is MultiMeshInstance3D: G["oggetti trincea"].append(c)
	var dn:={}
	for d in g.w.dyn: dn[d.nn]=true
	for c in G["oggetti trincea"].duplicate():
		if not dn.has(c): G["oggetti trincea"].erase(c);G["alberi e fissi"].append(c)
	for s in g.sol: G.soldati.append(s.b)
	G.orizzonte.append(g.oz)
	var b0:Array=await mis.call()
	print("GRUPPI tutto: gpu %.1f cpu %.1f, %.2f milioni di triangoli, %d disegni"%b0)
	for k in G:
		for c in G[k]: c.visible=false
		var b:Array=await mis.call()
		for c in G[k]: c.visible=true
		print("GRUPPI   %s (%d): gpu %.1f cpu %.1f, %.2f milioni, %d disegni"%[k,G[k].size(),b0[0]-b[0],b0[1]-b[1],b0[2]-b[2],b0[3]-b[3]])
func pesi(v):
	var W=m.g.w
	var cam:Vector3=m.g.cam.global_position
	var T:={}
	for d in W.dyn+[]:
		if not is_instance_valid(d.nn): continue
		var e:float=d.nn.visibility_range_end
		var bb:AABB=d.bb
		var me:Mesh=d.mm.mesh
		var tri:=0
		var lod:=0
		for s in me.get_surface_count():
			var n:int=me.surface_get_array_index_len(s) if me is ArrayMesh else 0
			if n==0 and me is ArrayMesh: n=me.surface_get_array_len(s)
			if not me is ArrayMesh: n=36
			tri+=n/3
			if me is ArrayMesh: lod+=RenderingServer.mesh_get_surface(me.get_rid(),s).get("lods",[]).size()
		var k:String=d.kind+" "+me.resource_path.get_file().left(34)+(" (generata)" if me.resource_path=="" else "")
		if not T.has(k): T[k]=[0,0,0,tri,lod,0.0]
		T[k][0]+=d.p.size()
		if e<=0 or bb.get_center().distance_to(cam)<e:
			T[k][1]+=d.p.size()
			T[k][2]+=d.p.size()*tri
			T[k][5]=e
	var L:=T.keys()
	L.sort_custom(func(a,b):return T[a][2]>T[b][2])
	for k in L.slice(0,22): print("PESI %6.2f M  %s: %d pezzi, %d in vista, %d triangoli l'uno, livelli %d, fino a %.0f m"%[T[k][2]/1e6,k,T[k][0],T[k][1],T[k][3],T[k][4],T[k][5]])
func nulli(v):
	# corpi con una trasformata degenere: quando e come nascono. Gira accanto alla partita simulata
	var g=m.g
	var seen:={}
	var n:=0
	while is_instance_valid(g) and g.over==0:
		await get_tree().physics_frame
		for r in g.rag:
			if not is_instance_valid(r.b) or seen.has(r.b): continue
			var d0:float=r.b.global_basis.determinant()
			var d1:float=r.b.sk.global_basis.determinant()
			var bad:=""
			for q in r.b.pbs: if r.b.sim!=null and absf(r.b.pbs[q].global_basis.determinant())<1e-4: bad+=" osso%d"%q
			if absf(d0)<1e-4 or absf(d1)<1e-4 or bad!="":
				seen[r.b]=true;n+=1
				if n<6: print("NULLO t %.1f det corpo %f scheletro %f%s eta %.2f sim %s portato %s giaciglio %s tenuto %s pos %s"%[g.t,d0,d1,bad,r.t,r.b.sim!=null,r.has("carried"),r.has("bed"),r.b.held,r.b.global_position])
func feritig(v):
	var g=m.g
	var W=g.w
	var c=g.cam
	g.pl.set_process(false);g.pl.set_physics_process(false);g.pl.vm.visible=false
	var X:=6.0
	var Z:=30.0
	var L:=[]
	for i in 4:
		var x:=X+(i-1.5)*1.7
		var s=g._mk(i%2,x,Z,PI);s.hp=100
		L.append(g.kill(s,Vector3(0,0,-.5),60.0,0,[1,7,3,10][i],Vector3.ZERO))
	c.position=Vector3(X,W.h(X,Z)+2.6,Z+3.6);c.look_at(Vector3(X,W.h(X,Z)+.1,Z),Vector3.UP);c.fov=62
	for t in 3:
		await w([2.2,2.5,3.5][t])
		if t==2:
			for r in L: if r.has("ge"): r.ge.m="striscia";r.ge.nx=9.0
			await w(1.5)
		await shot(v[0]+"_"+str(t))
	for r in L: print("NOTA ferito det %.2f ge %s"%[r.b.global_basis.determinant(),r.has("ge")])

# oggetti rimasti per aria: conta tutto cio' che attorno alla telecamera non ha niente sotto. volanti:[raggio]
func _aria(R:float,q)->Array:
	var w2=m.g.w
	var o:=[]
	for g in w2.dyn:
		if g.wr>0 or g.get("terra",false): continue
		var bb:AABB=g.mm.mesh.get_aabb()
		for i in g.p.size():
			var p0:Vector3=g.p[i]
			if p0.y<-50 or Vector2(p0.x-q.x,p0.z-q.z).length()>R: continue
			var t:Transform3D=w2.it(g,i)
			var lo:=1e9
			var ce:Vector3=t*bb.get_center()
			for a in [0.0,.25,.5,.75,1.0]: for b in [0.0,.5,1.0]: for c in [0.0,.5,1.0]:
				var u:Vector3=t*(bb.position+bb.size*Vector3(a,b,c))
				lo=minf(lo,u.y-w2.gy(u.x,u.z,ce.y+.2))
				# una parete di fianco vale come appoggio solo per cio' che vi e' fissato
				if g.kind in ["plank","wattle","iron","strut","log"] or g.get("riv",false):
					for k in 4: lo=minf(lo,u.y-w2.h(u.x+cos(k*PI*.5)*.45,u.z+sin(k*PI*.5)*.45))
			if lo>.10: o.append([g,i,lo,ce,bb,t])
	# chi sta su un altro oggetto non e' per aria
	var B:=[]
	for g in w2.dyn:
		if g.wr>0: continue
		for i in g.p.size():
			if g.p[i].y>-50 and Vector2(g.p[i].x-q.x,g.p[i].z-q.z).length()<R+2: B.append([g,i,(w2.it(g,i) as Transform3D)*g.mm.mesh.get_aabb()])
	return o.filter(func(e):
		var a:AABB=(e[5]*e[4]).grow(.03)
		a.position.y-=.09
		a.size.y+=.09
		return not B.any(func(b):return not (is_same(b[0],e[0]) and b[1]==e[1]) and b[2].intersects(a) and b[2].position.y<a.position.y+.06))
func _nomi(L:Array)->Dictionary:
	var n:={}
	for e in L:
		var k:String=e[0].kind if e[0].kind!="" else (e[0].mm.mesh.resource_path.get_file().get_slice("::",0) if e[0].mm.mesh.resource_path!="" else "cubo %s"%(e[0].nn.material_override.resource_name if is_instance_valid(e[0].nn) and e[0].nn.material_override else ""))
		n[k]=n.get(k,0)+1
	return n
# bombarda un tratto di trincea e una stanza, aspetta e conta. volanti:[colpi]
func volanti(v):
	var g=m.g
	var p=g.pl
	m.god=true
	g.zero=g.t+9999
	var n:=int(v[0]) if v.size()>0 else 24
	p.x=20.0;p.z=g.w.tc(20.0,1);p.y=g.w.h(p.x,p.z)
	var c:=Vector3(p.x,p.y,p.z)
	await w(.5)
	var a0:=_aria(20,c)
	print("VOLANTI prima %d %s"%[a0.size(),_nomi(a0)])
	seed(77)
	for i in n:
		var r:=sqrt(randf())*12.0
		var a:=randf()*TAU
		g.boom(c.x+cos(a)*r,c.z+sin(a)*r,[.48,.48,.7,1.0].pick_random())
		await w(.18)
		if i%8==7: await w(1.5)
	await w(12)
	var L:=_aria(20,c)
	var pre:={}
	for e in a0: pre["%d/%d"%[e[0].mm.get_instance_id(),e[1]]]=1
	L=L.filter(func(e):return not pre.has("%d/%d"%[e[0].mm.get_instance_id(),e[1]]))
	print("VOLANTI dopo %d %s | in fisica %d, in caduta %d, pezzi %d"%[L.size(),_nomi(L),g.posa.size(),g.get("cade").size() if g.get("cade")!=null else -1,g.deb.size()])
	# pezzi fissi: assi delle frane rimaste per aria nella versione vecchia
	var fx2:=0
	for q in g.w.get_children():
		if q is MeshInstance3D and g.w.meshes.has("plank") and q.mesh==g.w.meshes["plank"]:
			var bb:AABB=q.mesh.get_aabb()
			var lo:=1e9
			for a in [0.0,.5,1.0]: for b in [0.0,1.0]: for d in [0.0,1.0]:
				var u:Vector3=q.global_transform*(bb.position+bb.size*Vector3(a,b,d));lo=minf(lo,u.y-g.w.h(u.x,u.z))
			if lo>.10: fx2+=1
	print("VOLANTI assi fisse per aria ",fx2)
	for e in L.slice(0,6): print("   ",_nomi([e])," alto ",snappedf(e[2],.01)," a ",e[3].snapped(Vector3.ONE*.1))
	if L.size()>0 and v.size()>1:
		var q:Vector3=L[0][3]
		p.set_process(false)
		p.vm.visible=false
		g.cam.position=q+Vector3(1.6,1.1,1.6)
		g.cam.look_at(q)
		await w(.4)
		await shot(v[1])
# una granata in ogni tipo di ricovero: che cosa resta al suo posto. stanzeb:
func stanzeb(v):
	var g=m.g
	m.god=true
	g.zero=g.t+9999
	for ty in ["brande","deposito","cucina","infermeria","piccolo","comando"]:
		var R2=g.w.rooms.filter(func(r):return r.get("t","")==ty)
		if R2.is_empty(): print("STANZA ",ty," assente");continue
		var r=R2[0]
		var p=g.pl
		p.x=r.x;p.z=r.z0+signf(r.z0-r.z)*1.4;p.y=g.w.h(p.x,p.z)
		await w(.6)
		var pos:=func()->Dictionary:
			var o:={}
			for q in g.w.dyn:
				if q.wr>0 or q.get("terra",false): continue
				for i in q.p.size():
					var t:Transform3D=g.w.it(q,i)
					var c:Vector3=t*q.mm.mesh.get_aabb().get_center()
					if absf(c.x-r.x)<r.w*.5 and absf(c.z-r.z)<r.d*.5 and c.y>r.f-.1 and c.y<r.f+2.2: o["%d/%d"%[q.mm.get_instance_id(),i]]=[c,q,i]
			return o
		var A:Dictionary=pos.call()
		g.boom(r.x,r.z,.48,null,165.0,r.f+.3)
		await w(6)
		var fermi:=[]
		for k in A:
			var e=A[k]
			var t:Transform3D=g.w.it(e[1],e[2])
			var c:Vector3=t*e[1].mm.mesh.get_aabb().get_center()
			var B2:AABB=t*e[1].mm.mesh.get_aabb()
			var par:bool=(absf(c.x-r.x)>r.w*.5-.12 or absf(c.z-r.z)>r.d*.5-.12) and B2.size.y>.19 and e[1].mm.mesh is BoxMesh or c.y<r.f+.06 or maxf(B2.size.x,B2.size.z)>2.2
			if c.distance_to(e[0])<.03 and not par: fermi.append(e[1])
		var L:=_aria(maxf(r.w,r.d)*.6,Vector3(r.x,r.f,r.z)).filter(func(e):return e[3].y<r.f+2.2)
		print("STANZA %s: %d oggetti, rimasti immobili %d %s, per aria %d %s"%[ty,A.size(),fermi.size(),_nomi(fermi.map(func(q):return [q])),L.size(),_nomi(L)])
# un uomo in piedi su terreno piano, lontano da tutto
func _piano()->Vector3:
	var W2=m.g.w
	var best:=Vector3.ZERO
	var bd:=1e9
	for i in 400:
		var x:=randf_range(-50,50)
		var z:=randf_range(W2.line(x,-1)+16,W2.line(x,1)-14)
		if W2.in_trench(x,z)>0 or W2.wire_at(x,z)!=null: continue
		var a:=1e9
		var b:=-1e9
		for k in 12:
			var q:float=W2.h(x+cos(k*TAU/12)*1.6,z+sin(k*TAU/12)*1.6)
			a=minf(a,q);b=maxf(b,q)
		if b-a<bd: bd=b-a;best=Vector3(x,W2.h(x,z),z)
	return best
# quanto si sposta un corpo colpito: spinta:   (lewis, fucile, pallettoni, granata)
func spinta(v):
	var g=m.g
	g.zero=g.t+9999
	m.god=true
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	for tipo in (v if v.size()>0 else ["lewis","fucile","pallettoni","corsa","granata"]):
		var R:=[]
		for giro in 6:
			var c:=_piano()
			var p=g.pl
			p.set_physics_process(false)
			p.x=c.x;p.z=c.z+7;p.y=g.w.h(p.x,p.z)
			g.cam.position=c+Vector3(3,1.6,4)
			var s=g._mk(0,c.x,c.z,PI)
			g._step(s,.016)
			if tipo=="corsa": s.sp=4.0;s.dx=0;s.dz=1
			await get_tree().physics_frame
			var b=s.b
			var h0:Vector3=b.bone(SBody.HIPS).origin
			var o:=c+Vector3(0,1.4,8)
			var T:=0.0
			var top:=0.0
			var giu:=-1.0
			var n:=0
			while T<4.0:
				await get_tree().physics_frame
				T+=1.0/60
				if not is_instance_valid(b): break
				if tipo=="lewis" and n<14 and T>n*.11 or tipo in ["fucile","corsa"] and n==0:
					n+=1
					var q:Vector3=b.bone(SBody.CHEST)*Vector3(0,.12,0)
					var d:=(q-o).normalized()
					g.hit(s if s.hp>0 else _rag(b),1,q,d,g.pl,s.hp<=0,1.0)
				if tipo=="pallettoni" and n==0:
					n=1
					p.y=g.w.h(p.x,p.z);p.z=c.z+4
					var q:Vector3=b.bone(SBody.CHEST)*Vector3(0,.12,0)
					p._pellets(c+Vector3(0,1.5,4),(q-c-Vector3(0,1.5,4)).normalized(),.02)
				if tipo=="granata" and n==0:
					n=1
					g.boom(c.x+.5,c.z+.4,.48,null,165.0,c.y)
				var h:Vector3=b.bone(SBody.HIPS).origin
				top=maxf(top,h.y-h0.y)
				if giu<0 and h.y-g.w.h(h.x,h.z)<.38: giu=T
			if is_instance_valid(b):
				var e:Vector3=b.bone(SBody.HIPS).origin
				R.append([Vector2(e.x-h0.x,e.z-h0.z).length(),top,giu if giu>0 else 9.0])
		var md:=0.0;var mt:=0.0;var mg:=0.0;var xd:=0.0;var xt:=0.0
		for r in R: md+=r[0]/R.size();mt+=r[1]/R.size();mg+=r[2]/R.size();xd=maxf(xd,r[0]);xt=maxf(xt,r[1])
		print("SPINTA %s: spostato %.2f m (max %.2f), sollevato %.2f (max %.2f), a terra dopo %.2f s"%[tipo,md,xd,mt,xt,mg])
func _rag(b):
	for r in m.g.rag: if is_same(r.b,b): return r
	return null
# teste e corpi: foto ravvicinate. teste3:prefisso
func teste3(v):
	var g=m.g
	g.zero=g.t+9999
	m.god=true
	m.hud.visible=false
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	var c:=_piano()
	var p=g.pl
	p.set_physics_process(false)
	p.set_process(false)
	p.vm.visible=false
	p.x=c.x;p.z=c.z+30;p.y=g.w.h(p.x,p.z)
	for n in [1,2,3]:
		var s=g._mk(1,c.x,c.z,0.0)
		g.cam.position=c+Vector3(1.3,1.7,1.5)
		g.cam.look_at(c+Vector3(0,.7,0))
		await w(.3)
		var b=s.b
		for i in n:
			var q:Vector3=b.bone(SBody.HEAD)*Vector3(0,.09,.03)
			g.hit(s if s.hp>0 else _rag(b),2,q,Vector3(0,-.05,-1),p,s.hp<=0,1.0)
			await w(.25)
		if n==3: await shot(v[0]+"_testa%d_volo"%n)
		await w(3.0)
		var q:Vector3=b.bone(SBody.HEAD).origin
		g.cam.position=q+Vector3(.7,.9,.8)
		g.cam.look_at(q)
		await w(.3)
		await shot(v[0]+"_testa%d"%n)
		print("TESTA colpi %d: testa %s cranio %s cervello uscito %.2f"%[n,"via" if b.hide&4 else "c'e'","aperto" if b.hide&SBody.SKULL else "chiuso",.5-b.cer])
		g.rag.erase(_rag(b));b.queue_free()
# corpi spezzati: mezzo:prefisso
func mezzo(v):
	var g=m.g
	g.zero=g.t+9999
	m.god=true
	m.hud.visible=false
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	var p=g.pl
	p.set_physics_process(false)
	p.set_process(false)
	p.vm.visible=false
	for i in 2:
		var c:=_piano()
		p.x=c.x;p.z=c.z+30;p.y=g.w.h(p.x,p.z)
		var s=g._mk(i,c.x,c.z,0.0)
		g.cam.position=c+Vector3(1.8,1.8,2.4)
		g.cam.look_at(c+Vector3(0,.7,0))
		await w(.4)
		var r=g.kill(s,Vector3(.6,2.0,-1.0),0.0,0,1,Vector3(0,4,0))
		print("MEZZO spezzato ",g._spezza(r,c,Vector3(.6,2.0,-1.0)))
		await w(.35)
		await shot(v[0]+"_mezzo%d_a"%i)
		await w(3.5)
		await w(6)
		await shot(v[0]+"_mezzo%d_b"%i)
		for k in 2:
			var b=r.b if k==0 else g.rag[-1].b
			var q:Vector3=b.bone(SBody.CHEST if k==0 else SBody.HIPS).origin
			g.cam.position=q+Vector3(.7,.75,.9)
			g.cam.look_at(q)
			await w(.3)
			await shot(v[0]+"_mezzo%d_%s"%[i,["busto","gambe"][k]])
			print("  parte %d fisica %s mani/altezze %s"%[k,b.sim!=null,_alti(b)])
# estremita' rimaste per aria: altezza da terra di mani, gomiti, piedi e ginocchia, se non poggiano sul busto
func _alti(b)->Array:
	var o:=[]
	var W2=m.g.w
	for e in [[SBody.LOL,3],[SBody.HAL,4],[SBody.LOR,5],[SBody.HAR,6],[SBody.SHL,7],[SBody.FTL,8],[SBody.SHR,10],[SBody.FTR,11]]:
		if b.hide>>e[1]&1: continue
		var q:Vector3=b.bone(e[0]).origin
		var y:float=q.y-W2.hs(q.x,q.z,q.y+.3)
		var su:=false
		for s in [[SBody.HIPS,SBody.CHEST],[SBody.CHEST,SBody.HEAD]]:
			var u:=Geometry3D.get_closest_point_to_segment(q,b.bone(s[0]).origin,b.bone(s[1]).origin)
			if u.distance_to(q)<.27 and q.y-u.y<.26: su=true
		if y>.24 and not su: o.append(snappedf(y,.01))
	return o
# quanti morti restano con un braccio o una gamba alzati. molli:[uomini]
func molli(v):
	var g=m.g
	g.zero=g.t+9999
	m.god=true
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	var p=g.pl
	p.set_physics_process(false)
	var N:=int(v[0])
	var tot:=0
	var alti:=0
	var peggio:=0.0
	seed(9)
	for giro in 3:
		var c:=_piano()
		p.x=c.x;p.z=c.z+9;p.y=g.w.h(p.x,p.z)
		g.cam.position=c+Vector3(0,4,9)
		g.cam.look_at(c)
		var B:=[]
		for i in N/3:
			var x:=c.x+(i%5-2)*2.0
			var z:=c.z-(i/5)*2.0
			var s=g._mk(i%2,x,z,randf()*TAU)
			s.b.play(["aim","idle","sprint","throw","crouch","climb","aim_fire"].pick_random(),0)
			s.b.ap.advance(randf()*.8)
			B.append([s,s.b])
		await get_tree().physics_frame
		for e in B:
			var bn:int=[0,1,1,1,2,3,7,10].pick_random()
			var q:Vector3=e[1].bone(g._bone_of(bn)).origin
			# quasi tutti muoiono subito; un terzo passa prima per l'agonia
			g.kill(e[0],Vector3(randf()-.5,0,-1)*.3,0.0 if randf()<.65 else 3.0,0,bn,Vector3(0,0,-10))
		await w(11)
		for e in B:
			if not is_instance_valid(e[1]): continue
			tot+=1
			var a:=_alti(e[1])
			if not a.is_empty():
				alti+=1
				peggio=maxf(peggio,a.max())
	print("MOLLI %d corpi, con un arto per aria %d, il piu' alto %.2f m"%[tot,alti,peggio])

# pezzi di cervello e di cranio da vicino. pezzi:prefisso
func pezzi(v):
	var g=m.g
	m.hud.visible=false
	g.zero=g.t+9999
	var p=g.pl
	p.set_physics_process(false)
	p.set_process(false)
	p.vm.visible=false
	var c:=_piano()+Vector3(0,1.3,0)
	g.cam.position=c+Vector3(0,.12,.75)
	g.cam.look_at(c)
	var i:=0
	for e in [["mezzo",0],["mezzo",1],["quarto",0],["quarto",1],["quarto",3],["cranio",0],["cranio",1],["cranio",5]]:
		var q=g._spicchio(e[0],e[1])
		var me:Mesh=q[0]
		var mi:=MeshInstance3D.new()
		mi.mesh=me
		mi.basis=q[1].basis
		g.add_child(mi)
		mi.global_position=c+Vector3((i%4-1.5)*.21,-(i/4)*.2+.1,0)-mi.basis*me.get_aabb().get_center()
		print("PEZZO ",e," facce ",me.get_faces().size()/3," misura ",(Transform3D(mi.basis,Vector3.ZERO)*me.get_aabb()).size)
		i+=1
	await w(1.0)
	await shot(v[0]+"_pezzi")
func grana(v):
	var g=m.g
	g.zero=g.t+9999
	m.god=true
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	var p=g.pl
	p.set_physics_process(false)
	for i in 5:
		var c:=_piano()
		p.x=c.x;p.z=c.z+12;p.y=g.w.h(p.x,p.z)
		g.cam.position=c+Vector3(3,1.6,4)
		var s=g._mk(0,c.x,c.z,PI)
		g._step(s,.016)
		await get_tree().physics_frame
		var b=s.b
		g.boom(c.x+.5,c.z+.4,.48,null,165.0,c.y)
		var o:=""
		for k in 40:
			await get_tree().physics_frame
			if not is_instance_valid(b): break
			if k in [0,1,2,4,8,16,30]:
				var h:Vector3=b.bone(SBody.HIPS).origin
				o+=" %d:%.2f/%.1f"%[k,h.y-c.y,b.pbs[SBody.HIPS].linear_velocity.y if b.sim else -99.0]
		var r=_rag(b)
		print("GRANA hide %x mezzo %s %s"%[b.hide if is_instance_valid(b) else 0,r.get("mezzo",false) if r else null,o])
func grana2(v):
	var g=m.g
	g.zero=g.t+9999
	m.god=true
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	var p=g.pl
	p.set_physics_process(false)
	for caso in ["niente","v","maschera","solo_cratere","pezzo"]:
		var c:=_piano()
		p.x=c.x;p.z=c.z+12;p.y=g.w.h(p.x,p.z)
		g.cam.position=c+Vector3(3,1.6,4)
		var s=g._mk(0,c.x,c.z,PI)
		g._step(s,.016)
		await get_tree().physics_frame
		var b=s.b
		match caso:
			"niente": g.kill(s,Vector3.ZERO,0.0,0,1)
			"v": g.kill(s,Vector3(.5,1.1,.5),0.0,0,1,Vector3(3,7,3))
			"maschera": g.kill(s,Vector3.ZERO,0.0,0x22300,1)
			"solo_cratere":
				g.kill(s,Vector3.ZERO,0.0,0,1)
				g.w.crater(c.x+.5,c.z+.4,.62,.2)
			"pezzo": g.kill(s,Vector3.ZERO,0.0,0x1b80,1)
		var o:=""
		for k in 40:
			await get_tree().physics_frame
			if k in [0,1,2,4,8,16,30]:
				var h:Vector3=b.bone(SBody.HIPS).origin
				o+=" %d:%.2f/%.1f"%[k,h.y-c.y,b.pbs[SBody.HIPS].linear_velocity.y if b.sim else -99.0]
		print("GRANA ",caso,o)
# granata raccolta e ributtata col tasto vero, presa al volo, e rilancio dei soldati. rilancio:
func rilancio(v):
	var g=m.g
	var p=g.pl
	g.zero=g.t+9999
	m.god=true
	p.x=20.0;p.z=g.w.tc(20.0,1);p.y=g.w.h(p.x,p.z);p.yaw=PI
	await w(1.0)
	var n0:int=p.nades_
	# 1: ai piedi
	g.toss(null,Vector3(p.x+.4,p.y+.3,p.z-.3),Vector3.ZERO,"stick",3.0,"")
	await w(.5)
	print("RILANCIO scritta: ",p.prompt)
	_giu("nade")
	await w(.15)
	print("RILANCIO in mano ",p.presa," granate in terra ",g.nades.size()," tempo ",p.miccia-.4-p.cook)
	_su("nade")
	await w(.6)
	var q=g.nades[0] if g.nades.size()>0 else null
	print("RILANCIO lanciata: ",q!=null," tipo ",q.type if q else "-"," a ",q.p.distance_to(Vector3(p.x,p.y,p.z)) if q else 0.0," m, miccia ",q.f if q else 0.0,"; granate mie %d (prima %d)"%[p.nades_,n0])
	await w(3)
	# 2: al volo
	var f:=Vector3(sin(p.yaw),0,cos(p.yaw))
	g.toss(null,p.eye()+f*7.0+Vector3(0,.6,0),-f*9.0+Vector3(0,2.6,0),"mills",3.5,"")
	var preso:=false
	for i in 90:
		await get_tree().physics_frame
		if p._granata_vicina()!=null:
			var h:float=p._granata_vicina().p.y-p.y
			_giu("nade");await get_tree().physics_frame;await get_tree().physics_frame;_su("nade")
			preso=p.presa!=null
			print("RILANCIO al volo ad altezza %.2f m: presa %s"%[h,preso])
			break
	await w(3)
	# 3: tenuta troppo: scoppia in mano
	m.god=false
	g.toss(null,Vector3(p.x+.3,p.y+.2,p.z-.2),Vector3.ZERO,"stick",1.6,"")
	await w(.4)
	_giu("nade")
	await w(1.6)
	print("RILANCIO tenuta oltre la miccia: vivo ",p.alive)
	_su("nade")
	# 4: i soldati, su molte granate
	var tot:=0
	var rl:=0
	g.sol.filter(func(s):return true)
	for i in 400:
		var S2=g.sol.filter(func(s):return s.hp>0 and s.down<=0 and s.mg==null and not s.med and s.thr<=0)
		if S2.is_empty(): break
		var s=S2.pick_random()
		var n:={"n":Node3D.new(),"p":s.pos()+Vector3(.4,.04,0),"v":Vector3.ZERO,"f":3.0,"own":null,"type":"mills","r":Vector3.ZERO,"dif":"","t":1.0}
		g.add_child(n.n)
		var k:int=g.ril.size()
		g._vista(n)
		tot+=1
		if g.ril.size()>k: rl+=1
	print("RILANCIO soldati: %d su %d granate cadute ai piedi"%[rl,tot])
	await w(1.2)
	print("RILANCIO partite ",g.nades.filter(func(n):return n.own is Sol).size()," in sospeso ",g.ril.size())
# quante granate difettose, e che cosa fanno. difetti:
func difetti(v):
	var g=m.g
	g.zero=g.t+9999
	m.god=true
	for ty in ["mills","stick","f1"]:
		var o:={}
		for i in 20000: var d:String=g._difetto(ty);o[d]=o.get(d,0)+1
		var s:=""
		for k in o: if k!="": s+="%s %.1f%%  "%[k,o[k]/200.0]
		print("DIFETTI %s: buone %.1f%%  %s"%[ty,o[""]/200.0,s])
	var c:=_piano()
	var p=g.pl
	p.set_physics_process(false)
	p.x=c.x;p.z=c.z+14;p.y=g.w.h(p.x,p.z)
	g.cam.position=c+Vector3(3,2,6)
	for d in ["cieca","lunga","corta","debole",""]:
		var b0:int=g.snd.played.get("gren",0)
		var x0:float=g.t
		g.toss(null,c+Vector3(0,1.6,0),Vector3(.5,1,.5),"mills",2.0,d)
		var fine:=-1.0
		for i in 600:
			await get_tree().physics_frame
			if fine<0 and g.snd.played.get("gren",0)>b0: fine=g.t-x0
			if g.nades.is_empty() and i>20: break
		print("DIFETTI prova '%s': scoppio %s, rottami %d"%[d,"dopo %.1f s"%fine if fine>0 else "nessuno",g.deb.size()])
# mitragliatrice nemica presa, portata e piazzata coi tasti. mitra:prefisso
func mitra(v):
	var g=m.g
	var p=g.pl
	g.zero=g.t+9999
	m.god=true
	for s in g.sol.duplicate(): if s.team==1: g.sol.erase(s);s.b.queue_free()
	var M=g.mgs.filter(func(e):return e.team==1 and e.k==-1)[0]
	if M.gun!=null: M.gun=null
	p.x=M.x;p.z=M.z;p.y=g.w.h(p.x,p.z);p.yaw=M.dir
	await w(.4)
	print("MITRA nemica, scritta: ",p.prompt)
	_giu("use");await w(.1);_su("use")
	await w(1.9)
	print("MITRA in spalla: ",p.carry!=null," scritta: ",p.prompt)
	var fr:=0
	p.clickq=true
	await w(.3)
	await shot(v[0]+"_mitra_spalla")
	# velocita'
	var vv:=[]
	for car in [true,false]:
		var c=p.carry
		if not car: p.carry=null
		var c0:=_piano()
		p.x=c0.x;p.z=c0.z;p.y=g.w.h(p.x,p.z);p.yaw=PI
		_giu("fwd")
		await w(1.0)
		vv.append(p.vel.length())
		_su("fwd")
		await w(.3)
		p.carry=c
	print("MITRA velocità carico %.2f, libero %.2f m/s"%vv)
	# campo aperto e parapetto della propria trincea
	for luogo in ["campo","parapetto","buca ripida"]:
		if p.carry==null: break
		var c0:=_piano()
		if luogo=="parapetto":
			var x0:=-10.0
			while g.w.steep(x0,1,1.5): x0+=.5
			c0=Vector3(x0,0,g.w.tc(x0,1)-.55)
			g.w.need(c0.x,c0.z)
		p.x=c0.x;p.z=c0.z;p.y=g.w.h(p.x,p.z);p.yaw=PI;p.pitch=-.25
		if luogo=="buca ripida": g.w.crater(p.x,p.z-1.4,1.6,1.1)
		await w(.6)
		print("MITRA %s: posto %s scritta: %s"%[luogo,p.dove,p.prompt])
		await shot(v[0]+"_mitra_"+luogo.get_slice(" ",0))
		_giu("use");await w(.1);_su("use")
		await w(.4)
		if p.carry!=null: print("MITRA %s: non piazzata, resta in spalla"%luogo);continue
		print("MITRA %s: piazzata, arma a %.2f m dal suolo, linea %d"%[luogo,M.y-M.H-g.w.h(M.gx,M.gz),M.k])
		_giu("use");await w(.1);_su("use")
		await w(.6)
		var a0:int=M.ammo
		_giu("fire");await w(1.0);_su("fire")
		await shot(v[0]+"_mitra_spara_"+luogo)
		print("MITRA %s: in uso %s, colpi sparati %d"%[luogo,p.mg!=null,a0-M.ammo])
		_giu("crouch");await w(.1);_su("crouch")
		await w(.4)
		print("MITRA %s: ripresa in spalla %s"%[luogo,p.carry!=null])
	# morte mentre la porta
	m.god=false
	p.hurt(999,Vector3(p.x,p.y,p.z+3))
	await w(.5)
	print("MITRA caduto: in mano ",p.carry," arma visibile ",M.n.visible," fra le armi ",M in g.mgs)
# lanciafiamme scoppiato: si raccoglie? fiammem:
func fiammem(v):
	var g=m.g
	var p=g.pl
	g.zero=g.t+9999
	m.god=true
	for caso in ["vivo colpito al serbatoio","ucciso e poi scoppiato","ucciso e basta"]:
		var c:=_piano()
		p.x=c.x;p.z=c.z+12;p.y=g.w.h(p.x,p.z)
		var s=g._mk(1,c.x,c.z,0.0)
		g._flamer(s)
		g._step(s,.016)
		await get_tree().physics_frame
		var b=s.b
		if caso.begins_with("vivo"): g.blow_tank(s,p)
		else:
			g.kill(s,Vector3.ZERO,0.0,0,1)
			await w(1.5)
			if caso.ends_with("scoppiato"): g.blow_tank(_rag(b),p)
		await w(2.5)
		var a=b.get_meta("arma")
		print("FIAMME %s: arma a terra %s, raccoglibile %s"%[caso,is_instance_valid(a),is_instance_valid(a) and a.has_meta("gun")])
		if is_instance_valid(a):
			p.x=a.global_position.x;p.z=a.global_position.z+.5;p.y=g.w.h(p.x,p.z)
			await w(.3)
			print("   scritta: ",p.prompt)
func siti(v):
	var g=m.g
	var W2=g.w
	for M in g.mgs:
		if M.bk: continue
		var f:=Vector2(sin(M.dir),cos(M.dir))
		var h0:float=W2.h(M.gx,M.gz)
		var lo:=1e9;var hi:=-1e9
		for i in 8:
			var q:float=W2.h(M.gx+cos(i*TAU/8)*.36,M.gz+sin(i*TAU/8)*.36);lo=minf(lo,q);hi=maxf(hi,q)
		print("SITI linea %d: dislivello dal servente %.2f, piano %.2f, avanti .9 %.2f, avanti 1.6 %.2f"%[M.k,h0-W2.h(M.x,M.z),hi-lo,W2.h(M.gx+f.x*.9,M.gz+f.y*.9)-h0,W2.h(M.gx+f.x*1.6,M.gz+f.y*1.6)-h0])
	# quante posizioni lungo la propria trincea accettano l'arma
	var p=g.pl
	p.set_physics_process(false)
	p.carry=g.mgs[0]
	for off in [-.55,-.8,-.95]:
		var ok:=0
		for i in 100:
			p.x=-60+i*1.2;p.z=W2.tc(p.x,1)+off;p.y=W2.h(p.x,p.z);p.yaw=PI
			if p._piazza()!=null: ok+=1
		print("SITI trincea a %.2f dall'asse: %d su 100"%[off,ok])
	p.carry=null

# l'acqua: colpi, corpo che cade, passi. pozza:prefisso
func pozza(v):
	var g=m.g
	var p=g.pl
	g.zero=g.t+9999
	m.god=true
	m.hud.visible=false
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	p.set_physics_process(false)
	p.set_process(false)
	p.vm.visible=false
	var best=null
	var bs:=0.0
	for q in g.w.pools:
		if absf(q[1])>60 or g.w.in_trench(q[0],q[1])>0: continue
		var n:=0
		for i in 16: if g.w.acqua(q[0]+cos(i)*q[2]*.6,q[1]+sin(i)*q[2]*.6)>-1e8: n+=1
		if g.w.acqua(q[0],q[1])>-1e8 and n*q[2]>bs: bs=n*q[2];best=q
	if best==null: print("POZZA nessuna");return
	var c:=Vector3(best[0],best[3],best[1])
	print("POZZA raggio %.1f, fondo %.2f sotto il pelo"%[best[2],best[3]-g.w.h(c.x,c.z)])
	p.x=c.x;p.z=c.z+20;p.y=g.w.h(p.x,p.z)
	g.cam.position=c+Vector3(1.6,1.9,3.4)
	g.cam.look_at(c)
	await w(1.0)
	await shot(v[0]+"_acqua0")
	var o:Vector3=g.cam.position+Vector3(-.4,0,0)
	for i in 4:
		g.fire(o,(c+Vector3(-.7+i*.45,-.02,.3-i*.25)-o).normalized(),p)
		await w(.09)
	await w(.06)
	print("POZZA onde dopo quattro colpi ",g.fx.onde.size()," suoni acqua ",g.snd.played.get("acqua",0))
	await shot(v[0]+"_acqua1")
	await w(.5)
	await shot(v[0]+"_acqua2")
	await w(3.5)
	print("POZZA onde dopo quattro secondi ",g.fx.onde.size())
	var s=g._mk(1,c.x,c.z,.6)
	await get_tree().physics_frame
	g.kill(s,Vector3(0,0,-.3),0.0,0,1,Vector3(0,0,-10))
	for i in 5:
		await w(.42)
		await shot(v[0]+"_corpo%d"%i)
	print("POZZA corpo: onde ",g.fx.onde.size()," tonfi ",g.snd.played.get("tonfo",0))
	await w(4)
	m.acqua=false
	var a0:int=g.snd.played.get("acqua",0)
	g.fire(o,(c-o).normalized(),p)
	await w(.2)
	print("POZZA spenta: onde ",g.fx.onde.size()," suoni ",g.snd.played.get("acqua",0)-a0)
	m.acqua=true
# fine della battaglia coi tasti veri. rinasce:prefisso
func rinasce(v):
	var g=m.g
	g.lost=11;g.killed=22
	for giro in 3:
		g=m.g
		g._finish(giro!=1)
		await w(1.0)
		var u:=int(Keys.map["use"].substr(1))
		_tasto(u,true);await w(.1);_tasto(u,false)
		print("RINASCE giro %d: premuto troppo presto, lavori %s"%[giro,m.lavori])
		await w(2.0)
		print("RINASCE scritta: ",m.L.pr.text)
		if giro==0: await shot(v[0]+"_fine0")
		var t0:=Time.get_ticks_msec()
		_tasto(u,true);await w(.1);_tasto(u,false)
		await w(1.6)
		if giro==0: await shot(v[0]+"_fine1")
		while m.lavori: await get_tree().process_frame
		print("RINASCE pronta in %.1f s, tracciato %d, nuovo gioco %s, conti %s"%[(Time.get_ticks_msec()-t0)/1000.0,m.vr,not is_same(g,m.g) if is_instance_valid(g) else true,[m.tot.n,m.tot.vinte,m.tot.lost,m.tot.killed]])
		await w(.5)
		await shot(v[0]+"_scelta%d"%giro)
		if giro<2:
			_tasto(u,true);await w(.1);_tasto(u,false)
			await w(.6)
			print("RINASCE si riparte: scelta %s, pausa %s, fischio fra %.0f s, uomini %d"%[m.scelta.visible,m.paused,m.g.zero-m.g.t,m.g.sol.size()])
			m.g.lost=5;m.g.killed=3
		else:
			m._concludi()
			await w(.5)
			print("RINASCE conclusa: ",m.L.at.text," | ",m.L.ah.text," | ",m.L.tot.text)
			await shot(v[0]+"_dopo")
# in quanti secondi cade un uomo ucciso, secondo la posa e il fronte. cade2:
func cade2(v):
	var g=m.g
	g.zero=g.t+9999
	m.god=true
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	var p=g.pl
	p.set_physics_process(false)
	for pz in ["idle","aim","jog","sprint","crouch"]:
		var T:=[]
		for i in 6:
			var c:=_piano()
			p.x=c.x;p.z=c.z+8;p.y=g.w.h(p.x,p.z)
			g.cam.position=c+Vector3(3,1.7,5)
			var s=g._mk(i%2,c.x,c.z,randf()*TAU)
			s.b.play(pz,0)
			s.b.ap.advance(randf()*.8)
			await get_tree().physics_frame
			var b=s.b
			g.kill(s,Vector3(0,0,-.25),0.0,0,1,Vector3(0,0,-10))
			var t0:float=g.t
			var gi:=-1.0
			while g.t-t0<4.5:
				await get_tree().physics_frame
				var h:Vector3=b.bone(SBody.CHEST).origin
				if gi<0 and h.y-g.w.h(h.x,h.z)<.45: gi=g.t-t0;break
			T.append(snappedf(gi,.01))
		print("CADE %s %s"%[pz,T])
# menu e pioggia nelle sue tre scelte, a tempo fisso e variabile. piogge:prefisso
func piogge(v):
	m.brief("somme_uk");await w(.3);await shot(v[0]+"_scheda")
	m.show_("menu");await w(.3);await shot(v[0]+"_menu")
	for f in ["somme_uk","verdun_de"]:
		m.cls="fante"
		m.brief(f)
		await m.start()
		m.fade=1
		var g=m.g
		for me in [false,true]:
			for pi in [0,1,2]:
				m.meteo=me
				m.pioggia=pi
				var o:={}
				var acq:=0
				for i in 20:
					var q=load("res://src/meteo.gd").new(g,me)
					for j in 12: q.prox=0.0;q.update(.01);for k in 30: q.update(1.0)
					o[q.st]=o.get(q.st,0)+1
					acq+=int(q.v.p>.05)
				print("PIOGGIA %s, tempo %s, scelta %s: piove %d su 20 %s"%[f,"variabile" if me else "fisso",["come quel giorno","sì","no"][pi],acq,o])
		# cambio a partita in corso, col tempo fisso
		m.meteo=false;m.pioggia=0
		g.mt=load("res://src/meteo.gd").new(g,false)
		await w(.4)
		var a:float=g.mt.v.p
		m.pioggia=1
		await w(9.5)
		var b:float=g.mt.v.p
		await shot(v[0]+"_piove_"+f)
		m.pioggia=2
		await w(9.5)
		print("PIOGGIA %s accesa e spenta in partita: %.2f, %.2f, %.2f (%s)"%[f,a,b,g.mt.v.p,g.mt.st])
		m.pioggia=0
func pio1(v):
	m.pioggia=int(v[0])
	m.meteo=v[1]=="1"
	m.cls="fante"
	m.brief(v[2])
	await m.start()
	m.fade=1
	await w(3)
	await shot(v[3])
	print("PIO ",v," st ",m.g.mt.st," acqua ",m.g.mt.v.p)
# granata in un ricovero pieno: quanto pesa sul fotogramma, e com'e' la stanza dopo. granstanza:prefisso,tipo
func granstanza(v):
	var g=m.g
	var p=g.pl
	m.god=true
	g.zero=g.t+9999
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var r=g.w.rooms.filter(func(r):return r.get("t","")==v[1] and int(r.k)<0)[0]
	p.set_physics_process(false);p.set_process(false);p.vm.visible=false
	p.x=r.x;p.z=r.z0;p.y=r.f0
	var s2:=signf(r.z-r.z0)
	g.cam.position=Vector3(r.x+r.w*.5-.35,r.f+1.55,r.z-s2*(r.d*.5-.35))
	g.cam.look_at(Vector3(r.x-r.w*.35,r.f+.65,r.z+s2*r.d*.4))
	await w(2.5)
	await shot(v[0]+"_st0")
	for giro in 2:
		var A:=[]
		var l:=Time.get_ticks_usec()
		g.boom(r.x,r.z,.48,null,165.0,r.f+.3)
		for i in 160:
			await get_tree().process_frame
			var n:=Time.get_ticks_usec();A.append((n-l)/1000.0);l=n
		var B:=A.duplicate();B.sort()
		print("GRANSTANZA %s scoppio %d: mediana %.1f ms, peggiore %.1f (il primo %.1f), oltre 40 ms %d; pezzi in fisica %d"%[v[1],giro,B[80],B[-1],A[0],B.filter(func(x):return x>40).size(),g.posa.size()])
		await w(5)
	await w(3)
	await shot(v[0]+"_st1")
# monta una delle trincee nuove: campo:somme_uk,1
func campo(v):
	m.brief(v[0])
	m.show_("load")
	await get_tree().process_frame
	await m._monta("%s_%s"%[v[0],v[1]])
	m.g.zero=m.g.t+1
	m.g.gas.plan()
	m.resume()
	m.fade=1
	m.fadeT=1
	var W2=m.g.w
	print("CAMPO %s %s: linee %s, ricoveri %d, mitragliatrici %d, uomini %d, posti di comando %d"%[v[0],v[1],W2.ln.keys(),W2.rooms.size(),m.g.mgs.size(),m.g.sol.size(),W2.hq.size()])
# raffica di Lewis su uomini lungo il ciglio e dentro la trincea: nessuno deve restare appeso. ciglio:
func ciglio(v):
	var g=m.g
	var W2=g.w
	g.zero=g.t+9999
	m.god=true
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	var p=g.pl
	p.set_physics_process(false)
	var app:=0
	var tot:=0
	var mx:=0.0
	for giro in 3:
		var x0:=-30.0+giro*24
		p.x=x0;p.z=W2.tc(x0,1)+8;p.y=W2.h(p.x,p.z)
		g.cam.position=Vector3(x0,W2.h(x0,W2.tc(x0,1)+4)+3,W2.tc(x0,1)+5)
		var B:=[]
		for i in 10:
			var x:=x0+(i-5)*1.1
			var z:float=W2.tc(x,1)+[-1.5,-1.2,-.6,0.0,.8,1.3,1.6,1.9][i%8]
			var s=g._mk(i%2,x,z,randf()*TAU)
			g._step(s,.016)
			B.append(s.b)
		await get_tree().physics_frame
		for k in 9:
			for b in B:
				var c:Vector3=b.bone(SBody.CHEST)*Vector3(0,.1,0)
				var d:=Vector3(randf()-.5,.05,-1).normalized()
				var s=null
				for q in g.sol: if is_same(q.b,b): s=q
				g.hit(s if s!=null else _rag(b),1,c,d,p,s==null,1.0)
			await w(.11)
		await w(9)
		for b in B:
			tot+=1
			var a:=0.0
			for o in [SBody.HIPS,SBody.CHEST]:
				var q:Vector3=b.bone(o).origin
				a=maxf(a,q.y-W2.hs(q.x,q.z,q.y+.3))
			mx=maxf(mx,a)
			if a>.62: app+=1
	print("CIGLIO %d corpi, appesi %d, il piu' alto %.2f m"%[tot,app,mx])
func costi(v):
	var g=m.g
	print("COSTI materiali acqua ",g.w.acque.size()," pozze ",g.w.pools.size())
	var p=g.pl
	var c:=Vector3(p.x,p.y,p.z)
	var a:=[0,0]
	for i in 12:
		var q:=c+Vector3(randf_range(-9,9),0,randf_range(-9,9))
		var t0:=Time.get_ticks_usec()
		g.w.urto(q+Vector3(0,.4,0),3.6,1.0,0)
		var d:=Time.get_ticks_usec()-t0
		a[0]+=d;a[1]=maxi(a[1],d)
		await get_tree().physics_frame
	print("COSTI urto medio %.2f ms, massimo %.2f"%[a[0]/12000.0,a[1]/1000.0])
	for f in ["_passi_acqua","_onde"]:
		var o=g if f=="_passi_acqua" else g.fx
		for i in 20: g.fx.onda(p.x+i*.1,p.z,1.0)
		var t0:=Time.get_ticks_usec()
		for i in 200: g.psT=0.0;o.call(f,.0001)
		print("COSTI %s %.3f ms"%[f,(Time.get_ticks_usec()-t0)/200000.0])
# --- corpi in posti scomodi: contro la parete, sui tetti dei ricoveri, sui bunker. pose:[foto]
func _guaio(b)->String:
	var W2=m.g.w
	var hp:Vector3=b.bone(SBody.HIPS).origin
	var ch:Vector3=b.bone(SBody.CHEST).origin
	var hd:Vector3=b.bone(SBody.HEAD).origin
	var ft:float=minf(b.bone(SBody.FTL).origin.y,b.bone(SBody.FTR).origin.y)
	if hd.y-ft>1.15 and ch.y-hp.y>.18: return "IN PIEDI"
	var gm:=1e9
	for i in 8: gm=minf(gm,W2.gy(hp.x+cos(i*TAU/8)*.3,hp.z+sin(i*TAU/8)*.3,hp.y))
	if (ch-hp).normalized().y>.7 and hp.y-gm>.55: return "BUSTO DRITTO"
	# suolo piu' alto sotto ogni parte, contando tetti e bunker
	var n:=0
	for q in [hp,ch]:
		var s:float=W2.gy(q.x,q.z,q.y+.05)
		for bl in W2.blocks:
			for a:AABB in bl.p:
				if q.x>a.position.x-.05 and q.x<a.end.x+.05 and q.z>a.position.z-.05 and q.z<a.end.z+.05:
					if q.y<a.end.y+.01 and q.y>a.position.y-.35 and a.size.y<.5: return "NEL TETTO bunker"
					if q.y>=a.end.y-.05: s=maxf(s,a.end.y)
		var i:int=W2.rfi(q.x,q.z)
		if i>0:
			var f:Dictionary=W2.rfs[i-1]
			if q.y>f.und-.35 and q.y<W2.rtop(i-1,q.x,q.z)-.14: return "NEL TETTO ricovero"
		if q.y-s>.62: n+=1
	return "PER ARIA" if n>0 else ""
func pose(v):
	var g=m.g
	var W2=g.w
	g.zero=g.t+9999
	m.god=true
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	var p=g.pl
	p.set_physics_process(false)
	p.set_process(false)
	p.vm.visible=false
	m.hud.visible=false
	seed(int(v[2]) if v.size()>2 else 77)
	var tipi:={"parete":[],"ricovero":[],"bunker":[]}
	for i in 60:
		var k:int=[1,-1][i%2]
		if not W2.tc(0,k): continue
		tipi.parete.append([randf_range(-55,55),k])
	for f in W2.rfs: tipi.ricovero.append(f)
	for bl in W2.blocks: tipi.bunker.append(bl)
	for tp in tipi:
		if v.size()>1 and not tp in v[1].split("+"): continue
		var N:int=mini(32,tipi[tp].size()*8 if tp!="parete" else 32)
		var conto:={}
		var tot:=0
		var fatti:=0
		for giro in ceili(N/8.0):
			if giro==0: tipi[tp].shuffle()
			var L:Array=tipi[tp]
			if L.is_empty(): break
			var B:=[]
			var c0:=Vector3.ZERO
			var u=L[giro%L.size()]
			for j in 8:
				var x:float;var z:float;var y:float;var yaw:=randf()*TAU
				if tp=="parete":
					x=clampf(u[0]+(j-3.5)*1.1,-90,90)
					var tcz:float=W2.tc(x,u[1])
					var sd:float=1.0 if j%2 else -1.0
					# avanza finche' la testa tocca la parete
					z=tcz
					for q in 40:
						if W2.h(x,z+sd*.30)>W2.h(x,tcz)+.9: break
						z+=sd*.05
					y=W2.h(x,z)
					yaw=0.0 if sd>0 else PI
					if j%4>1: yaw+=PI
				elif tp=="ricovero":
					x=u.x+randf_range(-.8,.8)*u.hw;z=u.z+randf_range(-.8,.8)*u.hd
					y=W2.gy(x,z,u.top+1.0)
				else:
					x=u.bb.get_center().x+randf_range(-.9,.9)*u.bb.size.x*.5;z=u.bb.get_center().z+randf_range(-.9,.9)*u.bb.size.z*.5
					y=u.bb.end.y+.02
				var s=g._mk(1 if tp=="bunker" else j%2,x,z,yaw)
				s.y=y
				s.b.position=Vector3(x,y,z)
				s.b.play(["idle","aim","sprint","aim_fire"].pick_random(),0)
				s.b.ap.advance(randf()*.6)
				B.append([s,s.b])
				c0=Vector3(x,y,z)
			g.cam.position=c0+Vector3(3.5,3.2,3.5)
			g.cam.look_at(c0)
			p.x=c0.x;p.z=c0.z+7;p.y=W2.h(p.x,p.z)
			await get_tree().physics_frame
			for e in B:
				var bn:int=[1,1,2,0,7,3].pick_random()
				g.kill(e[0],Vector3(randf()-.5,0,randf()-.5)*.4,0.0 if randf()<.5 else 14.0,0,bn,Vector3(0,0,-10 if randf()<.5 else 10))
			await w(9.5)
			for e in B:
				if not is_instance_valid(e[1]): continue
				tot+=1
				var r:=_guaio(e[1])
				if r!="":
					conto[r]=conto.get(r,0)+1
					if v.size()>0 and v[0]!="" and fatti<4:
						fatti+=1
						var q:Vector3=e[1].bone(SBody.HIPS).origin
						var ang:=0.0
						for k in 12:
							ang=k*TAU/12
							if W2.los(q+Vector3(cos(ang)*2.2,.9,sin(ang)*2.2),q+Vector3(0,.25,0)): break
						g.cam.position=q+Vector3(cos(ang)*2.2,.9,sin(ang)*2.2)
						g.cam.look_at(q)
						p.shock=0;p.dirt=0;p.shake=0;p.vb=0
						await w(.3)
						await shot(v[0]+"_%s%d"%[tp,fatti])
			for r in g.rag.duplicate():
				g._desta(r)
				r.b.queue_free()
			g.rag.clear()
			g.mossi.clear()
			print("POSE %s finora %d corpi, guai %s"%[tp,tot,conto])
		print("POSE %s: %d corpi, guai %s"%[tp,tot,conto])
# cannoni distrutti: quanto distano da terra, anche dopo altre buche. relitti:[foto]
func relitti(v):
	var g=m.g
	g.zero=g.t+9999
	m.god=true
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	var p=g.pl
	p.set_physics_process(false)
	p.set_process(false)
	p.vm.visible=false
	m.hud.visible=false
	for k in g.gn.cans.size():
		if v.size()>1 and str(k)!=v[1]: continue
		var c=g.gn.cans[k]
		p.x=c.x+3;p.z=c.gz+7;p.y=g.w.h(p.x,p.z)
		g.cam.position=Vector3(c.x+3.2,c.y+1.2,c.gz+4.2)
		g.cam.look_at(Vector3(c.x,c.y-.4,c.gz))
		for q in 3:
			g.boom(c.x+randf_range(-.8,.8),c.gz+randf_range(-.8,.8),1.0)
			await w(3.5 if q<2 else 1.0)
			print("RELITTO %s dopo %d colpi: hp %.1f, luce sotto %.2f"%[c.type,q+1,c.hp,_luce(c.n)])
		await w(5)
		m.post.visible=false
		g.cam.attributes=null
		var n=c.n
		var q0:Vector3=n.global_position
		for a in 12:
			g.cam.position=q0+Vector3(cos(a*TAU/12)*4.0,2.4,sin(a*TAU/12)*4.0)
			if g.w.los(g.cam.position,q0+Vector3(0,.7,0)): break
		g.cam.look_at(q0+Vector3(0,.3,0))
		await w(.2)
		m.post.visible=false
		await get_tree().process_frame
		if v.size()>0: await shot(v[0]+"%d"%k)
# distanza minima e massima dei vertici dal suolo: la minima dice se poggia
func _luce(n:Node3D)->float:
	var a:=1e9
	for mi:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
		for i in mi.mesh.get_surface_count():
			var V:PackedVector3Array=mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for j in range(0,V.size(),5):
				var q:Vector3=mi.global_transform*V[j]
				a=minf(a,q.y-m.g.w.h(q.x,q.z))
	return a
# mire di un'arma: al fianco e puntata. mirino:foto,arma+arma
func mirino(v):
	var g=m.g
	var p=g.pl
	g.zero=g.t+9999
	m.god=true
	for n in v[1].split("+"):
		p.x=6
		p.z=g.w.tc(6,1)-9
		p.y=g.w.h(p.x,p.z)
		p.yaw=PI
		p.pitch=0
		p.gate=0
		p.W=Cls.pickup(g.sc,n)
		p._view()
		p.mag=p.W.mag
		p.key={}
		await w(1.2)
		await shot("%s_%s_fianco"%[v[0],n])
		p.key={"aim":true}
		g.cam.attributes.dof_blur_near_distance=.005
		g.cam.attributes.dof_blur_near_transition=.001
		await w(1.4)
		await shot("%s_%s_mira"%[v[0],n])
		p.key={}
# quanto costano i morti a terra: cimitero:quanti,quanti...
func cimitero(v):
	var g=m.g
	var p=g.pl
	g.zero=g.t+9999
	m.god=true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	p.x=0;p.z=g.w.tc(0,1)-7;p.y=g.w.h(p.x,p.z);p.yaw=PI;p.pitch=-.12
	await w(4)
	for n in v:
		g.Q=g.Q.duplicate()
		g.Q.rag=9999
		while g.rag.size()<int(n):
			var x:=randf_range(-45,45)
			var z:=randf_range(g.w.line(x,-1)-4,g.w.line(x,1)-3)
			var s=g._mk(randi()%2,x,z,randf()*TAU)
			var r=g.kill(s,Vector3.ZERO,0.0,0,1)
			if r!=null:
				r.b.freeze()
				r.b.lay(g.w,0)
				r.pool=4
				r.t=20.0
			if g.rag.size()%20==0: await get_tree().process_frame
		await w(4)
		var f0:=Engine.get_frames_drawn()
		var t0:=Time.get_ticks_usec()
		var ph:=0.0
		var k:=0
		while Time.get_ticks_usec()-t0<5000000:
			await get_tree().process_frame
			ph+=Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000
			k+=1
		var tb:=Time.get_ticks_usec()
		for i in 60: g._bodies(.0001)
		print("CIMITERO corpi: %.2f ms a passo"%((Time.get_ticks_usec()-tb)/60000.0))
		var t1:=Time.get_ticks_usec()
		for i in 300: g.ray(p.eye(),Vector3(randf()-.5,-.02,-1).normalized(),200.0,null)
		var ry:=(Time.get_ticks_usec()-t1)/300.0
		print("CIMITERO %d corpi (%d fermi): %.1f fps, fisica %.2f ms, raggio %.0f us, video %.0f MB, disegni %d"%[g.rag.size(),g.rag.size()-g.mossi.size(),(Engine.get_frames_drawn()-f0)*1e6/(tb-t0),ph/k,ry,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
# schizzi: colpi sul fango e nella pozza, da vicino. schizzi:prefisso
func schizzi(v):
	var g=m.g
	var p=g.pl
	g.zero=g.t+9999
	m.god=true
	m.hud.visible=false
	for s in g.sol.duplicate(): g.sol.erase(s);s.b.queue_free()
	p.set_physics_process(false)
	p.set_process(false)
	p.vm.visible=false
	var c:=_piano()
	for giro in 2:
		if giro==1:
			var bs:=0.0
			for q in g.w.pools:
				if absf(q[1])<60 and g.w.in_trench(q[0],q[1])==0 and g.w.acqua(q[0],q[1])>-1e8 and q[2]>bs: bs=q[2];c=Vector3(q[0],q[3],q[1])
			if bs==0.0: return
		p.x=c.x;p.z=c.z+20;p.y=g.w.h(p.x,p.z)
		g.cam.position=c+Vector3(.9,1.0,2.0)
		g.cam.look_at(c)
		await w(.6)
		var a0:int=g.snd.played.get("acqua",0)
		var o:Vector3=g.cam.position+Vector3(-.5,.3,0)
		for i in 5:
			g.fire(o,(c+Vector3(-.5+i*.25,-.02,.3-i*.15)-o).normalized(),p)
			await w(.05)
		await w(.05)
		await shot("%s_%d_colpi"%[v[0],giro])
		print("SCHIZZI %s: suoni d'acqua %d, onde %d"%[["fango","pozza"][giro],g.snd.played.get("acqua",0)-a0,g.fx.onde.size()])
		g.cam.position=c+Vector3(3,3.0,9)
		g.cam.look_at(c+Vector3(0,1.5,0))
		await w(1.0)
		print("SCHIZZI scoppio su: ",g.fx.soil(Vector3(c.x,g.w.h(c.x,c.z),c.z)))
		g.boom(c.x,c.z,.45)
		await w(.35)
		await shot("%s_%d_scoppio"%[v[0],giro])
	var A:=0
	var B:=0
	var N:=20000
	for i in N:
		var x:=randf_range(-60,60)
		var z:=randf_range(g.w.line(x,-1),g.w.line(x,1))
		if g.w.acqua(x,z)>-1e8: A+=1
		for q in g.w.pools:
			if absf(x-q[0])<q[2] and absf(z-q[1])<q[2]: B+=1;break
	print("SCHIZZI terra di nessuno che risponde come acqua: prima %.1f%%, ora %.1f%%"%[B*100.0/N,A*100.0/N])
# dopo una partita: quanti morti sono rimasti in piedi, appesi o infilati in un tetto. guai:prefisso
func guai(v):
	var g=m.g
	m.god=true
	g.zero=g.t+9999
	Engine.time_scale=1.0
	await w(9)
	var c:={}
	var n:=0
	var fz:=0
	var L:=[]
	var fe:=0
	var fr:=0
	for r in g.rag:
		if is_instance_valid(r.b) and r.agony>0 and r.t>6 and not r.has("carried") and not r.has("bed"):
			fe+=1
			if _guaio(r.b)!="": fr+=1
	print("GUAI feriti a terra %d, storti %d"%[fe,fr])
	for r in g.rag:
		if not is_instance_valid(r.b) or r.agony>0 or r.has("carried") or r.has("bed") or r.t<8 and not r.old: continue
		n+=1
		fz+=int(r.has("zz"))
		var u:=_guaio(r.b)
		if u!="": c[u]=c.get(u,0)+1;L.append(r)
	print("GUAI %d morti (%d fermi, %d levati dal campo), storti %s; caduti %d+%d; relitti %s"%[n,fz,g.tolti,c,g.lost,g.killed,g.gn.cans.filter(func(q):return q.hp<=0).map(func(q):return snappedf(_luce(q.n),.01))])
	for i in mini(3,L.size()):
		var r=L[i]
		var q:Vector3=r.b.bone(SBody.HIPS).origin
		print("  ",_guaio(r.b)," t %.0f old %s sim %s held %s quota %.2f suolo %.2f busto %.2f chiavi %s"%[r.t,r.old,r.b.sim!=null,r.b.held,q.y,g.w.hb(q.x,q.z,q.y),r.b.bone(SBody.CHEST).origin.y-q.y,r.keys()])
		if v.size()>0:
			g.pl.set_process(false);g.pl.vm.visible=false;m.post.visible=false;m.hud.visible=false
			g.cam.position=q+Vector3(1.4,1.1,1.7);g.cam.look_at(q)
			await w(.2)
			m.post.visible=false
			await shot(v[0]+str(i))
# durante una partita simulata: uomini senza vita ancora in piedi, corpi dentro le pareti, bersagli scelti senza vederli, bossoli per aria
var sorv:={"z":0,"zmax":0.0,"dentro":0,"campioni":0,"cieco":0,"mira":0,"cas":0,"fermi":{}}
func sorveglia(_v):
	var zt:={}
	var fermo:={}
	while m.g!=null and m.g.over==0:
		await get_tree().create_timer(.5).timeout
		if m.g==null: break
		var g=m.g
		for s in g.sol:
			var id:int=s.get_instance_id()
			if s.hp<=0:
				zt[id]=zt.get(id,0.0)+.5
				sorv.zmax=maxf(sorv.zmax,zt[id])
				if zt[id]>=1.0: sorv.z+=1
				continue
			if s.down>0 or s.vault>0 or s.st=="climb": continue
			sorv.campioni+=1
			if g.w.gy(s.x,s.z,s.y+.25)-s.y>.7: sorv.dentro+=1
			if s.aim and s.vq!=null and g.t-s.vt<.1:
				sorv.mira+=1
				if not g.vede(s,s.vq) and not (s.vq is Player): sorv.cieco+=1
			# chi dovrebbe attaccare e invece sta fermo allo scoperto
			if g.t>g.zero+10 and s.st in ["adv","storm","lad"] and s.team==g.atk:
				var f=fermo.get(id,[s.x,s.z,0.0])
				if Vector2(s.x-f[0],s.z-f[1]).length()<.5: f[2]+=.5
				else: f=[s.x,s.z,0.0]
				fermo[id]=f
				if f[2]==25.0:
					var k:="%s med%s mg%s job%s supp%.0f"%[s.st,s.med,s.mg!=null,s.has_meta("job"),s.supp]
					sorv.fermi[k]=sorv.fermi.get(k,0)+1
					print("SORVF t %.0f a %.1f %.1f y %.2f suolo %.2f fosso %d rm %d tsp %.2f dir %.2f %.2f avN %d via %s buca %s cov %.1f ht %.1f stuck %.1f tetto %d meta %s fino a linea %.1f"%[g.t-g.zero,s.x,s.z,s.y,g.w.h(s.x,s.z),g.w.in_trench(s.x,s.z),s.rm,s.tsp,s.dx,s.dz,s.avN,s.via,s.hole,s.cov,s.ht,s.stuck,g.w.rfi(s.x,s.z),s.get_meta_list(),g.todo(s)])
		for c in g.fx.cas:
			if c!=null and c.n>3 and c.p.y-g.w.hs(c.p.x,c.p.z,c.p.y+.12)>.08: sorv.cas+=1
func sorvf(_v): print("SORV ",sorv)
# passa da una fase all'altra forzando l'esito. fasi:avanti (si respinge e si avanza fino alla fine) o fasi:indietro (si perde ogni linea)
func fasi(v):
	var g=m.g
	var p=g.pl
	m.god=true
	for giro in 9:
		if g.over>0: break
		var tag:="%s atk%d %d->%d sup %d"%[g.stage,g.atk,g.own,g.tgt,g.sup()]
		g.zero=minf(g.zero,g.t+1.0)
		await w(6)
		print("FASE ",tag," | ",g.obj," | vivi %d/%d fuori %d"%[g.count(0),g.count(1),g.sol.filter(func(s):return s.team==g.atk and g.out(s)).size()])
		var t0:float=g.t
		var s0:=[g.stage,g.own,g.tgt]
		var i:=0
		while g.over==0 and s0==[g.stage,g.own,g.tgt] and g.t-t0<75:
			await get_tree().physics_frame
			i+=1
			var x:float=clampf(p.x,-50,50)
			if g.stage=="def":
				if v[0]=="avanti":
					g.wave=g.waves.size();g.aq=0
					if i%60==0:
						for s in g.sol.duplicate(): if g.viene(s) and randf()<.7: g.kill(s,Vector3.ZERO)
				else:
					p.x=x;p.z=g.w.tc(x,g.tgt)+30;p.y=g.w.h(p.x,p.z)
					if i%30==0:
						for s in g.sol.duplicate(): if s.team==0: g.kill(s,Vector3.ZERO)
						g.grip=minf(g.grip,.01)
			else:
				p.x=x;p.z=g.w.tc(x,g.tgt);p.y=g.w.h(p.x,p.z)
				if i%30==0:
					for s in g.sol.duplicate(): if s.team==1: g.kill(s,Vector3.ZERO)
					g.res=0
		print("  -> dopo %.0f s: %s atk%d %d->%d, nemici rimasti %d, over %d persa %s | %s"%[g.t-t0,g.stage,g.atk,g.own,g.tgt,g.count(1),g.over,g.lostg,m.L.sub.text])
func _solo(tieni:=[])->void:
	var g=m.g
	g.zero=g.t-20;g.wh=3;g.rd=1e9;g.rt=1e9;g.qt=1e9;g.queue=0;g.art.bat=[];g.cm.solT=[1e9,1e9];g.waves=[];g.aq=0
	for s in g.sol.duplicate():
		if s in tieni: continue
		g.sol.erase(s);s.morto=true;s.b.queue_free()
	for b in g.mgs: b.gun=null
# ferito colpito alla testa di baionetta: prima restava in piedi per sempre
func zombi(_v):
	var g=m.g
	_solo()
	var p=g.pl
	m.god=true
	var n:=0
	for i in 12:
		var x:=-20.0+i*3.0
		var a=g._mk(1,x,0,0);var b=g._mk(0,x,1.2,PI)
		for s in [a,b]: s.st="hold" if s.team!=g.atk else "storm"
		a.hp=[76,60,40,100][i%4]
		a.hp-=999.0
		n+=1
		if i%2: g.kill(a,Vector3(0,0,-1),0,0,2)
	await w(1.0)
	print("ZOMBI %d colpiti, ancora in piedi %d, corpi nuovi %d"%[n,g.sol.filter(func(s):return s.team==1).size(),g.rag.filter(func(r):return not r.old and not r.has("bed")).size()])
# chi sta dietro la terra non viene visto ne' colpito. Il giocatore e' nella trincea accanto
func occhi(v):
	var g=m.g
	var p=g.pl
	_solo()
	m.god=true
	var W0=g.w
	var visti:=0
	var sparati:=0
	var spari:=[0,0]
	var prove:=0
	var err:=[]
	for i in 26:
		for s in g.sol.duplicate(): g.sol.erase(s);s.morto=true;s.b.queue_free()
		var x:=-52.0+i*4.0
		p.x=x;p.z=W0.tc(x,1);p.y=W0.h(p.x,p.z);p.rm=0
		# nella seconda parte del giro il nemico e' dietro una traversa, a pochi metri
		var k=null
		for j in 60:
			var n=W0.nodes[randi()%W0.nodes.size()]
			var d:=Vector2(n.x-x,n.z-p.z).length()
			if d>5 and d<17 and int(n.y)<7: k=n;break
		if k==null: continue
		var s=g._mk(1,k.x,k.z,atan2(p.x-k.x,p.z-k.z))
		s.st="storm" if g.atk==1 else "hold";s.ln=1;s.slot=s.x;s.brave=.5
		if g.atk!=1: s.gar={"x":s.x,"z":s.z,"t":1e9}
		if i%3==0: g._flamer(s)
		prove+=1
		var lib:bool=g.vede(s,p)
		var c0:int=g.fire_.go.size()
		s.cd=0
		var fu:=false
		var go:=0
		for q in 40:
			await get_tree().physics_frame
			if not g.vede(s,p) and g.t-s.vt>1.6:
				fu=fu or s.fire_t>1.2 or s.fj>0
		visti+=int(lib)
		if fu: sparati+=1
	print("OCCHI %d prove: in vista all'inizio %d, spari o fiamme senza vederti %d"%[prove,visti,sparati])
# quanti colpi vanno a segno contro chi sta in piedi allo scoperto. tiro:distanza
func tiro(v):
	var g=m.g
	var p=g.pl
	_solo()
	m.god=true
	for D in [15,30,60,100]:
		for s in g.sol.duplicate(): g.sol.erase(s);s.morto=true;s.b.queue_free()
		var c:=[0,0]
		var x:=0.0
		var best=null
		for i in 60:
			x=randf_range(-50,50)
			var z:=randf_range(-30,0)
			if g.w.in_trench(x,z)>0: continue
			p.x=x;p.z=z+D;p.y=g.w.h(p.x,p.z)
			if g.w.in_trench(p.x,p.z)==0 and g.w.los(Vector3(x,g.w.h(x,z)+1.46,z),p.eye()) and g.w.los(Vector3(x,g.w.h(x,z)+1.46,z),Vector3(p.x,p.y+.8,p.z)): best=[x,z];break
		if best==null: print("TIRO %d m: nessun posto"%D);continue
		var s=g._mk(1,best[0],best[1],0)
		s.yaw=0
		for n in 400:
			s.v0=g.t-(0.0 if n<200 else 9.0)
			var o:=Vector3(s.x,s.y+1.46,s.z+.75)
			var tp:=Vector3(p.x,g._aimh(p),p.z)
			var sig:float=(.0182 if D>16 else .03)*2.0*(1.0+1.5*exp(-(g.t-s.v0)/1.7))
			var d:=(tp-o).normalized()
			d=(d+Vector3(randf()+randf()+randf()-1.5,(randf()+randf()+randf()-1.5)*.75,randf()+randf()+randf()-1.5)*1.15*sig).normalized()
			var b=g.ray(o-d*.5,d,300,s)
			if b!=null and b.has("pl"): c[int(n>=200)]+=1
		print("TIRO %d m: primo colpo %.0f%%, mira assestata %.0f%%"%[D,c[0]/2.0,c[1]/2.0])
# onda d'urto: quanto si alzano i corpi vicini. urto:foto
func urto(v):
	var g=m.g
	var p=g.pl
	_solo()
	m.god=true
	for caso in ["granata","campagna","lanciafiamme"]:
		var x:=0.0
		var z:=0.0
		for i in 200:
			x=randf_range(-50,50);z=randf_range(-25,25)
			var hi:=-1e9;var lo:=1e9
			for a in 12: for r in [1.5,3.5]: var y:float=g.w.h(x+cos(a*TAU/12)*r,z+sin(a*TAU/12)*r);hi=maxf(hi,y);lo=minf(lo,y)
			if hi-lo<.5 and g.w.in_trench(x,z)==0: break
		p.set_process(false);p.vm.visible=false
		p.x=x+30;p.z=z;p.y=g.w.h(p.x,p.z)
		g.cam.position=Vector3(x+4.5,g.w.h(x,z)+1.7,z+4.5);g.cam.look_at(Vector3(x,g.w.h(x,z)+1.0,z))
		var L:=[]
		for i in 5:
			var a:=i*TAU/5;var d:float=[.8,1.4,2.0,2.8,3.6][i]
			var s=g._mk(1,x+cos(a)*d,z+sin(a)*d,randf()*6.0)
			s.st="hold"
			var r=g.kill(s,Vector3.ZERO,0,0,1)
			L.append([r,d,0.0,0.0])
		await w(4.5)
		for e in L: e[2]=e[0].b.bone(SBody.HIPS).origin
		var F=null
		if caso=="lanciafiamme":
			F=g._mk(1,x,z,0);F.st="hold";g._flamer(F)
			await w(.1)
			g.blow_tank(F,p)
		else: g.boom(x,z,.48 if caso=="granata" else .72,p,120.0 if caso=="granata" else -1.0,g.w.h(x,z)+.1)
		for i in 60:
			await get_tree().physics_frame
			for e in L: if is_instance_valid(e[0].b): e[3]=maxf(e[3],e[0].b.bone(SBody.HIPS).origin.y-e[2].y)
			if i==16: await shot("urto_%s_a"%caso)
			if i==36: await shot("urto_%s_b"%caso)
		await w(4)
		await shot("urto_%s_c"%caso)
		print("URTO %s: %s"%[caso,", ".join(L.map(func(e):return "a %.1f m sale %.1f m e finisce a %.1f m"%[e[1],e[3],Vector2(e[0].b.bone(SBody.HIPS).origin.x-e[2].x,e[0].b.bone(SBody.HIPS).origin.z-e[2].z).length()]))])
		if F!=null:
			var u=g.rag.filter(func(r):return r.has("mezzo"))
			print("URTO portatore: pezzi del corpo %d, storti %s"%[u.size(),u.map(func(r):return _guaio(r.b))])
# rosa dei colpi chiesti dal comandante e di quelli a caso
func rosa(_v):
	var g=m.g
	_solo()
	var bk0:=[]
	for k in 3:
		g.art.sh.clear();g.art.mis.clear();g.art.coda.clear()
		var D:=[]
		g.cm.auto(0,10.0,-20.0,k,20 if k<2 else 12,0.0)
		g.cm.batt[0].shells[k]=40
		var visti:={}
		for i in 900:
			await get_tree().physics_frame
			for e in g.art.coda:
				if not e.has("vv"): e.vv=true;D.append(Vector2(e.x-10.0,e.z+20.0).length())
			g.art.sh.clear()
			if g.art.mis.is_empty() and g.art.coda.is_empty(): break
		D.sort()
		print("ROSA %s: %d colpi, meta' entro %.1f m, tutti entro %.1f m"%[g.cm.T[k].n,D.size(),D[D.size()/2] if D.size() else -1,D[-1] if D.size() else -1])
# bossoli: sospesi dopo un cratere, spariti dopo un minuto, fissi quelli di mitragliatrice
func bossoli(_v):
	var g=m.g
	var p=g.pl
	_solo()
	for i in 60:
		g._casing(p.eye()+Vector3(randf_range(-.4,.4),0,randf_range(-.4,.4)),0.0)
		g._casing(p.eye()+Vector3(randf_range(-.4,.4),0,randf_range(-.4,.4)),0.0,1.0,true)
	await w(3)
	var conta:=func()->Array:
		var a:=0;var s:=0;var f:=0;var fs:=0
		for c in g.fx.cas: if c!=null: a+=1;s+=int(c.p.y-g.w.hs(c.p.x,c.p.z,c.p.y+.12)>.06)
		for k in g.fx.muc: for q in g.fx.muc[k].p: if q.y>-90: f+=1;fs+=int(q.y-g.w.hs(q.x,q.z,q.y+.12)>.06)
		return [a,s,f,fs]
	print("BOSSOLI a terra [fucile, sospesi, mitragliatrice, sospesi] ",conta.call())
	await shot("bossoli")
	g.w.crater(p.x+.5,p.z,2.2,1.0)
	await w(.3)
	print("BOSSOLI dopo il cratere ",conta.call())
	for c in g.fx.cas: if c!=null: c.t+=60
	await w(.2)
	print("BOSSOLI dopo un minuto ",conta.call())
# tasto Usa accanto a un deposito con un'arma a terra: tocco e pressione lunga
func usa(_v):
	var g=m.g
	var p=g.pl
	_solo()
	var q=null
	for i in g.w.inter: if i.t=="deposito" and i.k>0: q=i;break
	p.x=q.x;p.z=q.z-signf(1)*0.0;p.y=g.w.h(p.x,p.z)
	for d in g.deb.duplicate(): if d.has_meta("gun"): g.deb.erase(d);d.queue_free()
	g._rack(Vector3(p.x+.5,p.y+.5,p.z+.3),"lebel" if p.W.mdl!="lebel" else "g98",0.0)
	p.gate=0;p.pool=1;q.cd=0
	await w(.2)
	print("USA scritta: ",str(p.prompt).replace("\n"," / "))
	var prima:String=p.W.mdl
	p.key.use=true;p.input("use");await w(.12);p.key.use=false;p.input_up("use");await w(.1)
	print("USA tocco: munizioni %d, arma %s"%[p.pool,p.W.mdl])
	q.cd=0;p.pool=1
	p.key.use=true;p.input("use");await w(.5);print("USA a meta' ",[p.pick,p.use0,p._gun_near()!=null,p.gate,p.key,p.alive]);await w(.7);p.key.use=false;p.input_up("use");await w(.1)
	print("USA dettagli ",[p._gun_near(),p.pick,p.gate,p.thr,p.mant,p.band,p.turn,p.key])
	print("USA pressione lunga: munizioni %d, arma %s -> %s"%[p.pool,prima,p.W.mdl])
# costo dello sguardo: microsecondi per domanda e quota di ogni passo di fisica
func costo(_v):
	var g=m.g
	var tot:=0
	var n:=0
	var fis:=0.0
	for i in 240:
		await get_tree().physics_frame
		fis+=Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000
		if i%12: continue
		for s in g.sol:
			if s.hp<=0: continue
			var t0:=Time.get_ticks_usec()
			g._foe2(s)
			tot+=Time.get_ticks_usec()-t0
			n+=1
	print("COSTO %d uomini, %.0f us a sguardo, circa %.2f ms per passo; fisica %.1f ms"%[g.sol.size(),float(tot)/n,float(tot)/n*g.sol.size()/18.0/1000,fis/240])
