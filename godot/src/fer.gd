class_name Fer
# Ferite: che cosa succede a ogni colpo secondo la zona e la forza, chi resta in fin di vita e che cosa decide, medici, esecuzioni
const ADJ:={3:[1],4:[3],5:[1],6:[5],7:[0],8:[7],10:[0],11:[10],2:[1]}
const PIST:={"uk":"webley","fr":"ruby","deS":"luger","deP":"luger"}
var g:Game
var wm:=0 # medici gia' usciti con l'ondata in corso
static var cross:ImageTexture
static func rnd(a:float,b:float)->float:
	return a+randf()*(b-a)
func _init(game:Game)->void:
	g=game
func nmed()->int:
	return mini(5,2+g.qi)
# si punta poco sopra: almeno un uomo su quattro della tua squadra e' un medico
const MEDK:=.28
func short_()->bool:
	var n:=0
	var k:=0
	for s in g.sol:
		if s.team==0:
			n+=1
			k+=int(s.med)
	return k<ceili(n*MEDK)
# se ne cadono troppi, un compagno fuori dalla vista prende bracciale e borsa
func refill(all:=false)->void:
	for i in 20 if all else 3:
		if not short_():
			return
		var L:=g.sol.filter(func(s):return s.team==0 and not s.med and not s.fl and not s.nogun and not s.cmd and s.mg==null and s.cn==null and s.down<=0 and s.arm==0 and s.burn<=0)
		if L.is_empty():
			return
		var c:Transform3D=g.cam.global_transform
		var best=null
		var bs:=-1e9
		for s in L:
			var u:Vector3=s.pos()+Vector3(0,1,0)-c.origin
			var q:=u.length()+(40.0 if u.dot(-c.basis.z)<u.length()*.45 else 0.0)
			if q>bs:
				bs=q
				best=s
		if bs<30 and not all:
			return
		medic(best)
# --- un colpo su un uomo vivo
func wound(s:Sol,bn:int,p:Vector3,d:Vector3,pw:float)->void:
	# una pallottola di fucile porta una decina di newton al secondo: su ottanta chili non sposta nessuno. Il corpo cade
	# per il proprio peso, e chi correva cade in avanti con la velocita' che aveva
	var v:=d*rnd(.12,.34)*pw+Vector3(s.dx,0,s.dz)*s.sp*.85
	var imp:=d*rnd(8,14)*pw
	if bn==2:
		_head(s,p,d,pw,v)
	elif bn==1:
		_chest(s,p,d,pw,v,imp)
	elif bn==0:
		_belly(s,p,d,pw,v,imp)
	else:
		_limb(s,bn,p,d,pw,v,imp)
# testa: morte immediata, sempre
func _head(s:Sol,p:Vector3,d:Vector3,pw:float,v:Vector3)->void:
	g.kill(s,v*.6,0,capo(s.b,p,d,1),2,d*7*pw)
# un colpo alla testa, da vivo o da morto. I primi due aprono il cranio e scoprono il cervello, dal terzo la testa scoppia.
# n = quanti colpi valgono insieme (i pallettoni a bruciapelo). Restituisce le parti da togliere
func capo(b:SBody,p:Vector3,d:Vector3,n:int)->int:
	if b.hide>>2&1: return 0
	b.hh+=n
	var h:=0
	if b.hh>=3:
		h=1<<2|1<<13|SBody.SKULL
		var c:Vector3=b.bone(SBody.HEAD)*Vector3(0,.09,.01)
		g.fx.gore(c,30,6)
		g.fx.blood(c,d+Vector3(0,.5,0),4)
		g.snd.play("gore",c,1.15,1,8)
		g.snd.play("bone",c,1.0,.85,7)
		g._cranio(c,d*2.6,5)
		g._cervello(b,c,d*2.2,.5)
		g._chunk(c,3,d*2.0)
		for i in 3: g.w.stain(c.x+rnd(-.6,.6),c.z+rnd(-.6,.6),rnd(.4,.9),0,.85)
	elif b.hh==2 or randf()<.5:
		h=SBody.SKULL|1<<13
		if not (b.hide&SBody.SKULL): g._cranio(p,d*2.2,1+b.hh)
		g.fx.gore(p,14,4.5)
		g.fx.blood(p,d+Vector3(0,.3,0),3.4)
		g.snd.play("gore",p,.9,1,6)
		g._cervello(b,p,d*2.0,.25)
	else:
		# foro d'uscita sulla nuca, piu' largo di quello d'entrata
		b.wound(SBody.HEAD,p+d*.13,rnd(.11,.16))
		g.fx.blood(p+d*.12,d,2.6)
		if randf()<.6: h=1<<13
	return h&~b.hide
# torace: sputa sangue, i polmoni si riempiono
func _chest(s:Sol,p:Vector3,d:Vector3,pw:float,v:Vector3,imp:Vector3)->void:
	s.b.wound(SBody.CHEST,p+d*.22,rnd(.13,.2)*pw)
	if randf()<.2:
		g.kill(s,v,0,0,1,imp)
		return
	var r=g.kill(s,v,rnd(14,55),0,1,imp)
	if r:
		r.cough=rnd(.6,2)
		r.crawl=null
		if randf()<.3:
			g._spurt(r,SBody.NECK,rnd(4,9))
# ventre: si accascia, a volte gli organi escono
func _belly(s:Sol,p:Vector3,d:Vector3,pw:float,v:Vector3,imp:Vector3)->void:
	var h:=0
	s.b.wound(SBody.SPINE,p,rnd(.13,.19))
	if randf()<.38*pw:
		h=SBody.GUTS
		g._chunk(p,1,d*1.2)
		g.fx.gore(p,6,2.6)
		g.snd.play("gush",p,.8,1,6)
	var r=g.kill(s,v*.7,rnd(30,95),h,0,imp*.7)
	if r:
		r.crawl=null
		r.belly=true
# arti: secondo il danno si strappa, esplode, si rompe o resta usabile
func _limb(s:Sol,bn:int,p:Vector3,d:Vector3,pw:float,v:Vector3,imp:Vector3)->void:
	var dm:=pw*rnd(.45,1.45)
	var leg:=bn>=7
	if dm>1.34:
		var r=g.kill(s,v,rnd(18,70),tear(s,bn,p,d,dm>1.5),bn,imp*.6)
		if r:
			g._spurt(r,g._bone_of(bn),rnd(9,18))
			g._spurt(r,g._bone_of(bn),rnd(4,8))
	elif dm>.84:
		g.snd.play("bone",p,.9,1,6)
		s.b.wound(g._bone_of(bn),p+d*.07,rnd(.14,.2))
		if leg:
			# gamba spezzata: a terra, si trascina, ma non e' una ferita mortale
			var r=g.kill(s,v,rnd(60,120),0,bn,imp*.6)
			if r:
				r.lame=true
		else:
			s.hp-=35
			s.arm=2
			s.limp=true
			s.cd=4
			g.snd.play("scream",p,.9,rnd(.9,1.1),10)
			if s.mg!=null:
				s.mg.gun=null
				s.mg=null
			if not s.nogun:
				g.drop_gun(s,d*.6)
			s.st="evac"
			if s.hp<=0:
				g.kill(s,v,rnd(10,40),0,bn,imp*.5)
			else:
				g.knock(s,v+Vector3(0,.12,0),rnd(1,2.4))
	else:
		s.hp-=24
		s.acc_+=.6
		s.supp=2
		if leg:
			s.limp=true
		g.snd.play("hurt",p,.85,rnd(.9,1.1),9)
		if s.hp<=0:
			g.kill(s,v,rnd(10,40),0,bn,imp*.5)
		elif randf()<.45:
			g.knock(s,v+Vector3(0,.12,0),rnd(.7,1.8))
# strappa un arto e lacera anche quello che gli sta attaccato; boom = scoppia invece di volare via intero
func tear(s,bn:int,p:Vector3,d:Vector3,burst:=false)->int:
	var h:=0
	for c in SBody.CHILD[bn]:
		h|=1<<c
	var b:SBody=s.b
	for a in ADJ.get(bn,[]):
		var j:Vector3=b.bone(g._bone_of(bn)).origin
		b.wound(g._bone_of(a),j,rnd(.17,.26))
		b.wound(g._bone_of(a),j+(b.bone(g._bone_of(a)).origin-j)*.35+FX.rv(.04),rnd(.12,.2))
	g.fx.gore(p,16,5)
	g.fx.blood(p,d+Vector3(0,.25,0),3)
	g._chunk(p,5 if burst else 2,d*2.4+Vector3(0,1,0))
	g.snd.play("gore",p,1.05,1,8)
	g.snd.play("bone",p,.9,.9,6)
	if burst:
		h|=1<<20 # segnale per kill: niente arto intero
	return h
# --- chi e' in fin di vita sceglie: aspettare, portarsi dietro qualcuno, finirla
func dying(r:Dictionary,dt:float)->void:
	if r.has("pl"):
		return
	var p:Vector3=r.b.bone(SBody.CHEST).origin
	if r.has("cough"):
		r.cough-=dt
		if r.cough<0:
			r.cough=rnd(.8,2.4)
			var m:Transform3D=r.b.bone(SBody.HEAD)
			var q:Vector3=m*Vector3(0,.03,.11)
			if g.fx.near(q,30):
				var f:Vector3=(m.basis*Vector3(0,-.1,1)).normalized()
				for i in 9:
					g.fx.add("drop",q,f*rnd(.4,2.2)+FX.rv(.35)+Vector3(0,.5,0),rnd(.006,.015),.004,rnd(.4,.9),Color(rnd(.2,.32),.01,.008))
				g.fx.add("smoke",q,f*.7,.03,.14,.35,Color(.2,.01,.008),.3)
				g.snd.play("gurg",q,.7,rnd(.9,1.1),6)
				r.b.wound(SBody.HEAD,q,.075)
				g.w.stain(q.x+f.x*.3,q.z+f.z*.3,rnd(.1,.24),0,.7)
	if r.has("end"):
		r.endt-=dt
		if r.endt<=0:
			if r.end=="nade":
				r.agony=0
				g.rag.erase(r)
				var c:Vector3=r.b.bone(0).origin
				var h:int=g._limb_mask(3)|SBody.GUTS
				for l in SBody.CHILD:
					if h>>l&1 and l!=2 and not g._parent_hidden(h,l) and not (r.b.hide>>l&1):
						g._gib(r.b,l,Vector3(rnd(-3,3),rnd(3,6),rnd(-3,3)))
				r.b.maim(h&~r.b.hide)
				g.rag.append(r)
				g._chunk(p,5,Vector3(0,3,0))
				g.boom(c.x,c.z,.48,null,170,c.y)
			else:
				g.snd.play("pis",p,.9,1.0,16)
				var hd:Vector3=r.b.bone(SBody.HEAD)*Vector3(0,.12,.02)
				g.fx.muzzle(hd+Vector3(0,.12,0),Vector3(0,-1,0),.5)
				g.fx.blood(hd,Vector3(rnd(-.4,.4),.6,rnd(-.4,.4)),2)
				r.b.wound(SBody.HEAD,hd,.13)
				r.agony=0
			r.erase("end")
		return
	r.pl_t=r.get("pl_t",rnd(3,10))-dt
	if r.pl_t>0 or r.has("stable"):
		return
	r.pl_t=rnd(6,14)
	if not g.fx.near(p,70):
		return
	var foes:=0
	var pals:=0
	for s in g.sol:
		var d:=Vector2(s.x-p.x,s.z-p.z).length()
		if s.team!=r.team:
			foes+=int(d<5.5)
		else:
			pals+=int(d<7)
	if r.team==1 and g.pl.alive and Vector2(g.pl.x-p.x,g.pl.z-p.z).length()<5.5:
		foes+=1
	var hands:bool=not (r.b.hide>>14&1 and r.b.hide>>15&1)
	if hands and foes>0 and pals==0 and r.get("nade",1)>0 and randf()<.30:
		r.end="nade"
		r.endt=2.5
		g.snd.play("click",p,.8,1,5)
		g.ui.sub("Un ferito ha tirato la sicura!",true) if Vector2(g.pl.x-p.x,g.pl.z-p.z).length()<9 else null
	elif hands and pals==0 and r.t>14 and randf()<.10:
		r.end="self"
		r.endt=1.6
		g.snd.play("click",p,.8,.8,5)
	else:
		g.say(g._cry(r.team),p)
		r.call=g.t
# --- il nemico che trova un moribondo decide se finirlo o passare oltre
func execute(s:Sol,dt:float,fd:float)->bool:
	if s.med or s.nogun or s.fl:
		return false
	if s.ex==null:
		if fd<13 or randf()>.35:
			return false
		for r in g.rag:
			if r.team!=s.team and r.agony>0 and not r.old and not r.has("judged"):
				var c:Vector3=r.b.bone(0).origin
				if Vector2(c.x-s.x,c.z-s.z).length()<8 and absf(c.y-s.y)<1.6:
					r.judged=true
					if randf()<.5:
						s.ex=r
						s.ext=0
					elif r.has("pl"):
						g.ui.sub("Ti guarda, e passa oltre.")
					return s.ex!=null
		return false
	var r:Dictionary=s.ex
	if r.agony<=0 or not is_instance_valid(r.b) or fd<7:
		s.ex=null
		return false
	var c:Vector3=r.b.bone(SBody.HEAD).origin
	var d:=Vector2(c.x-s.x,c.z-s.z).length()
	s.ext+=dt
	if d>2.4 and s.ext<9:
		g._trek(s,c.x,c.z,1.2)
		return true
	if s.ext>=9 and d>2.4:
		s.ex=null
		return false
	if s.ext<9:
		s.ext=9
	s.want=atan2(c.x-s.x,c.z-s.z)
	s.tsp=0
	s.aim=true
	if s.ext>10.5:
		s.ex=null
		s.cd=rnd(1.5,3)
		s.fire_t=1.25
		var o:=Vector3(s.x+sin(s.yaw)*.6,s.y+1.35,s.z+cos(s.yaw)*.6)
		var u:=(c-o).normalized()
		g.fx.muzzle(o+u*.3,u)
		g.snd.play(Snd.GUN.get(s.gt,"smle"),o,.86,1,20)
		r.b.wound(SBody.HEAD,c+Vector3(0,.08,0),.14)
		g.fx.blood(c,u+Vector3(0,.5,0),2.4)
		g.fx.gore(c,6,3)
		g.w.stain(c.x,c.z,.6,0,.85)
		g._wake(r)
		r.agony=0
		r.crawl=null
	return true
# --- medico
func medic(s:Sol)->void:
	s.med=true
	s.nade=0
	s.brave=.95
	s.fl=false
	g._give(s,PIST.get(s.b.kit,"luger"))
	if cross==null:
		var im:=Image.create(64,64,true,Image.FORMAT_RGB8)
		im.fill(Color(.80,.78,.72))
		im.fill_rect(Rect2i(25,10,14,44),Color(.62,.05,.04))
		im.fill_rect(Rect2i(10,25,44,14),Color(.62,.05,.04))
		im.generate_mipmaps()
		cross=ImageTexture.create_from_image(im)
	var m:=StandardMaterial3D.new()
	m.albedo_texture=cross
	m.uv1_scale=Vector3(3,2,1) # i fianchi del cilindro usano mezza immagine
	m.roughness=.95
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	for e in [["uparmL",SBody.UPL,SBody.LOL],["uparmR",SBody.UPR,SBody.LOR]]:
		var a:=BoneAttachment3D.new()
		a.bone_name=e[0]
		s.b.sk.add_child(a)
		var c:=CylinderMesh.new()
		c.top_radius=.066
		c.bottom_radius=.064
		c.height=.095
		c.cap_top=false
		c.cap_bottom=false
		c.radial_segments=18
		var i:=MeshInstance3D.new()
		i.mesh=c
		i.material_override=m
		var d:Vector3=s.b.rest_pos(e[2])-s.b.rest_pos(e[1])
		i.transform=Transform3D(Basis(Quaternion(Vector3.UP,-d.normalized())),d*.50)
		i.visibility_range_end=90
		a.add_child(i)
	var h:=BoneAttachment3D.new()
	h.bone_name="hips"
	s.b.sk.add_child(h)
	var k:Node3D=World.scn("aidkit").instantiate()
	k.scale=Vector3.ONE*.62
	k.rotation=Vector3(0,PI*.5,0)
	k.position=Vector3(.235,-.10,-.02)
	h.add_child(k)
	for q in k.find_children("*","MeshInstance3D",true,false):
		q.visibility_range_end=60
# il giocatore a terra ha la precedenza: parte il medico libero piu' vicino, anche da lontano
func _mine(s:Sol,r)->bool:
	var c:Vector3=r.b.bone(0).origin
	var d:=Vector2(c.x-s.x,c.z-s.z).length()
	if d>170: return false
	for q in g.sol:
		if q.med and q!=s and q.team==s.team and q.down<=0 and Vector2(c.x-q.x,c.z-q.z).length()<d-.5: return false
	return true
func _pick(s:Sol):
	var b=null
	var bd:=60.0
	for r in g.rag:
		if r.team==s.team and r.agony>3 and not r.old and not r.has("stable") and not r.has("end") and r.burn<=0 and not r.has("ust") and (not r.has("by") or is_same(r.by,s) or r.by.hp<=0 or not is_same(r.by.pat,r)):
			var c:Vector3=r.b.bone(0).origin
			var d:=Vector2(c.x-s.x,c.z-s.z).length()
			if r.has("pl"):
				if not _mine(s,r): continue
				return r
			if r.has("call") and g.t-r.call<20:
				d-=12
			if d<bd:
				bd=d
				b=r
	return b
# se la parete della trincea lo ferma, il medico si issa o si cala verso il ferito invece di restare li'
func _hop(s:Sol,r:Dictionary,c:Vector3,d:float,dt:float)->bool:
	if s.has_meta("hop"):
		var h:Array=s.get_meta("hop")
		h[0]+=dt/.9
		var k:=minf(1,h[0])
		s.tsp=0
		s.x=lerpf(h[1].x,h[2].x,k)
		s.z=lerpf(h[1].y,h[2].y,k)
		if k>=1: s.remove_meta("hop")
		return true
	if not s.has_meta("hr") or not is_same(s.get_meta("hr"),r.b) or d<float(s.get_meta("hd",1e9))-.6:
		s.set_meta("hr",r.b)
		s.set_meta("hd",d)
		s.set_meta("hs",0.0)
	s.set_meta("hs",float(s.get_meta("hs",0.0))+dt)
	if s.get_meta("hs")<2.5: return false
	s.set_meta("hs",0.0)
	s.set_meta("hd",1e9)
	var u:=Vector2(c.x-s.x,c.z-s.z)/maxf(d,.01)
	var inside:bool=g.w.in_trench(s.x,s.z)>0
	var L:=minf(d-.7,1.6)
	for i in range(3,17):
		var q:=i*.25
		if q>d-.6: break
		if (g.w.in_trench(s.x+u.x*q,s.z+u.y*q)>0)!=inside:
			L=q+.5
			break
	s.set_meta("hop",[0.0,Vector2(s.x,s.z),Vector2(s.x,s.z)+u*minf(L,maxf(.2,d-.6))])
	return true
func medic_ai(s:Sol,dt:float,fd:float)->bool:
	var me:bool=g.pl.dy!=null and s.team==0
	if fd<5 or s.st=="climb" or not me and s.st in ["wait","lad","out"]:
		return false
	s.pt-=dt
	if s.pat==null or s.pt<0:
		s.pt=1.5
		var q=_pick(s)
		if q!=null:
			s.pat=q
			q.by=s
	var r=s.pat
	if r==null:
		return false
	if r.agony<=0 or not is_instance_valid(r.b) or r.has("end") and Vector2(s.x-r.b.bone(0).origin.x,s.z-r.b.bone(0).origin.z).length()>4:
		s.pat=null
		return false
	if s.st in ["wait","lad","out"] and not r.has("pl"):
		s.pat=null
		return false
	var c:Vector3=r.b.bone(SBody.CHEST).origin
	var d:=Vector2(c.x-s.x,c.z-s.z).length()
	if d>1.15:
		s.crouch=s.supp>.8 and not r.has("pl")
		if r.has("pl"):
			if _hop(s,r,c,d,dt): return true
			g._trek(s,c.x,c.z,3.9)
			return true
		g._trek(s,c.x,c.z,1.3 if s.supp>1.5 else 2.7)
		s.ht+=dt
		if s.ht>22:
			s.ht=0
			r.by=null
			r.erase("by")
			s.pat=null
		return true
	s.ht=0
	s.tsp=0
	s.crouch=true
	s.want=atan2(c.x-s.x,c.z-s.z)
	s.cur+=dt
	if fmod(s.cur,1.1)<dt:
		g.snd.play("click",c,.5,.6,4)
	if s.cur>3.4:
		s.cur=0
		s.pat=null
		revive(r)
	return true
# rimette in piedi un ferito; chi ha perso un arto resta a terra, fasciato
func revive(r:Dictionary)->void:
	r.erase("by")
	if not is_instance_valid(r.b) or r.b.is_queued_for_deletion(): return
	if r.has("pl"):
		g.pl.saved()
		return
	if r.b.hide&((1<<13)-1)&~1 or r.b.hide&SBody.GUTS or r.has("lame"):
		r.stable=true
		r.agony=9999.0
		r.sc=1e9
		r.crawl=null
		r.erase("cough")
		r.b.face(0,.4)
		g.spurts=g.spurts.filter(func(q):return not is_same(q.r,r))
		return
	g.rag.erase(r)
	g.spurts=g.spurts.filter(func(q):return not is_same(q.r,r))
	var s:=Sol.new()
	s.team=r.team
	s.b=r.b
	s.hp=60
	s.limp=true
	s.seed=randf()
	s.brave=.3
	s.hd=rnd(1,3)
	s.fb=2
	s.cd=3
	s.nade=0
	s.mask=s.b.has_meta("mk")
	var c:Vector3=s.b.bone(0).origin
	s.x=c.x
	s.z=c.z
	s.lane=c.x
	s.y=g.w.h(c.x,c.z)
	s.lad=[c.x,c.z]
	g._give(s,(g.sc.def if s.team else g.sc.att).gun)
	if s.team==g.atk:
		s.st="storm" if g.w.in_trench(c.x,c.z)>0 and g.todo(s)<8 else "adv"
	else:
		s.st="hold"
		g._slot(s,g.tgt)
	if s.team:
		g.killed-=1
	else:
		g.lost-=1
	s.down=.01
	g.sol.append(s)
	g._rise(s)
	s.b.face(0,0)
# --- chi ha un braccio rotto lascia la linea e cerca l'infermeria piu' vicina
func evac(s:Sol,dt:float)->void:
	s.crouch=g.w.in_trench(s.x,s.z)>0
	if s.wp==null:
		var b=null
		var bd:=1e9
		for i in g.w.inter:
			if i.t=="infermeria" and (i.k<0)==(s.team==1):
				var d:=Vector2(i.x-s.x,i.z-s.z).length()
				if d<bd:
					bd=d
					b=i
		var k:=-1 if s.team else 1
		s.wp=Vector3(b.x+rnd(-1,1),0,b.z) if b else Vector3(s.x,0,g.w.tc(s.x,k))
	var d:=Vector2(s.wp.x-s.x,s.wp.z-s.z).length()
	if d>1.4:
		g._trek(s,s.wp.x,s.wp.z,2.0 if g.w.in_trench(s.x,s.z)>0 else 3.0)
	else:
		s.supp=2
# granata stretta al petto: il corpo si apre e chi e' vicino ne paga il prezzo
func dying_blast(r)->void:
	if r==null or not is_instance_valid(r.b):
		return
	var c:Vector3=r.b.bone(SBody.CHEST).origin
	var h:int=(g._limb_mask(3)|SBody.GUTS)&~int(r.b.hide)
	for l in SBody.CHILD:
		if h>>l&1 and l!=2 and not g._parent_hidden(h,l):
			g._gib(r.b,l,Vector3(rnd(-3,3),rnd(3,6),rnd(-3,3)))
	r.b.maim(h)
	g._chunk(c,6,Vector3(0,3,0))
	g.boom(c.x,c.z,.48,null,190,c.y)
