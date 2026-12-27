class_name SBody extends Node3D
# Corpo di un soldato: mesh a piu' livelli, scheletro, animazioni, ferite, smembramento e ragdoll Jolt
enum {HIPS,SPINE,CHEST,NECK,HEAD,CLAVL,UPL,LOL,HAL,CLAVR,UPR,LOR,HAR,THL,SHL,FTL,TOL,THR,SHR,FTR,TOR,GUN}
# maschere: indici delle regioni nello shader (0 bacino 1 torace 2 testa 3-4-14 braccio sx 5-6-15 braccio dx 7-9 gamba sx 10-12 gamba dx 13 elmo 16 ventre 17 cranio)
const CHILD={2:[2,13],4:[4,14],6:[6,15],8:[8,9],11:[11,12],3:[3,4,14],5:[5,6,15],7:[7,8,9],10:[10,11,12]}
const RBONE={2:HEAD,3:UPL,4:LOL,5:UPR,6:LOR,7:THL,8:SHL,9:FTL,10:THR,11:SHR,12:FTR,0:HIPS,1:CHEST}
const GUTS=1<<16
const SKULL=1<<17
static var info:Dictionary
static var lib:AnimationLibrary
static var skin:Skin
static var mats:={}
static var meshes:={}
static var lodk:=1.0
static var hel:={}
var kit:String
var sk:Skeleton3D
var ap:AnimationPlayer
var parts:Array[GeometryInstance3D]=[]
var heads:Array[MeshInstance3D]=[]
var gunat:BoneAttachment3D
var gun:Node3D
var helmet:Node3D
var hide:=0
var st:=Vector4(.3,.3,0,0)
var wn:=0
var cur:=""
var sim:PhysicalBoneSimulator3D
var pbs:={}
var hh:=0 # colpi presi alla testa
var cer:=.5 # quanto cervello puo' ancora uscire: mai piu' di meta'
var held:=false # posa congelata dopo il ragdoll
static func M(n:String)->Mesh:
	if not meshes.has(n): meshes[n]=load("res://res/%s.res"%n)
	return meshes[n]
static var fine:=false
static func prep(sc:Dictionary,hi:=false)->void:
	fine=hi
	hel.clear()
	if info.is_empty(): info=JSON.parse_string(FileAccess.get_file_as_string("res://res/soldier.json"));lib=load("res://res/anim.res")
	mats.clear()
	for g in ["corpo","carne","mani"]:
		var m:=ShaderMaterial.new();m.shader=World.shd("soldier",hi)
		for e in [["skin0","sold_a0"],["skin1","sold_a1"],["skin2","sold_a2"],["skin_n","sold_n0"],["cloth_l","sold_a3"],["cloth_n","sold_n1"],["boot_l","sold_a4"],["boot_n","sold_n2"],["misc_t","sold_a5"],["wool_d","caban_d"],["wool_n","caban_n"]]: m.set_shader_parameter(e[0],load("res://tex/%s.webp"%e[1]))
		m.set_shader_parameter("volto",load("res://tex/volto.png"));m.set_shader_parameter("flesh_t",load("res://tex/flesh.png"));m.set_shader_parameter("gore_mesh",g=="carne");m.set_shader_parameter("det",1 if hi else 0)
		m.set_shader_parameter("mud_c",Color(sc.ground.mud).srgb_to_linear()*.8);m.set_shader_parameter("snow",sc.ground.snow*.62 if g=="corpo" else 0.0);m.set_shader_parameter("wet",clampf(sc.ground.wet,0,1));mats[g]=m
func setup(k:String,v:float)->void:
	kit=k;st.x=v;sk=Skeleton3D.new();sk.name="S";add_child(sk)
	for i in info.bones.size():
		sk.add_bone(info.bones[i]);var p:=int(info.par[i]);if p>=0: sk.set_bone_parent(i,p)
		var a:Array=info.rest[i];var o:=Vector3(a[0],a[1],a[2]);if p>=0: var q:Array=info.rest[p];o-=Vector3(q[0],q[1],q[2])
		sk.set_bone_rest(i,Transform3D(Basis(),o));sk.set_bone_pose_position(i,o)
	if skin==null: skin=sk.create_skin_from_rest_transforms()
	var R:=[0.0,7.0,22.0,62.0,230.0]
	for i in 4: _mi(M("%s_body%d"%[k,i]),R[i]*lodk if i else 0.0,R[i+1]*lodk,i<3)
	for i in 2:
		var h:=_mi(M("%s_head%d"%[k,i]),R[i]*lodk if i else 0.0,R[i+1]*lodk,true);heads.append(h);_viso(h,v)
	# fra i sette e i ventidue metri l'ombra la fa il modello semplice: le lampade la ridisegnano su sei lati
	parts[1].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;heads[1].cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mi(M(k+"_body2"),R[1]*lodk,R[2]*lodk,true).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	ap=AnimationPlayer.new();ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL;ap.playback_default_blend_time=.22;add_child(ap);ap.root_node=NodePath("..");ap.add_animation_library("",lib)
	gunat=BoneAttachment3D.new();gunat.bone_name="gun";sk.add_child(gunat);_helmet();push()
# un viso e' una forma dominante piu' un po' di un'altra: in tutto trenta combinazioni, mai due uguali di fila
static func _viso(h:MeshInstance3D,v:float)->void:
	const S:=[-1,0,1,4,5,6]
	var a:=int(fposmod(v*5.17,1.0)*6.0);var b:=int(fposmod(v*23.9,1.0)*5.0);if b>=a: b+=1
	var k:=.35*fposmod(v*41.3,1.0)
	if S[a]>=0: h.set_blend_shape_value(S[a],.95-k)
	if S[b]>=0: h.set_blend_shape_value(S[b],k)
const UOMO:=2 # strato degli uomini: la candela lo ignora quando chi gioca e' all'aperto (Game._process)
func _mi(m:Mesh,a:float,b:float,sh:bool)->MeshInstance3D:
	var i:=MeshInstance3D.new();i.mesh=m;sk.add_child(i);i.skeleton=NodePath("..");i.skin=skin;i.material_override=mats.corpo;i.visibility_range_begin=a;i.visibility_range_end=b;i.layers=UOMO;i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parts.append(i);return i
static func helm_mesh(k:String)->Node3D:
	var n:=Node3D.new()
	if k=="deP":
		var i:=MeshInstance3D.new();i.mesh=M("pickel");i.material_override=mats.corpo;n.add_child(i);return n
	var e:Array={"uk":["brodie",Vector3(0,.146,.004),Color(.50,.44,.27),1.0],"deS":["stahlhelm",Vector3(0,-.002,.034),Color(.55,.58,.45),1.10],"fr":["adrian",Vector3(0,-.106,-.006),Color(.62,.70,.82),1.10]}[k]
	var s:Node3D=World.scn(e[0]).instantiate();s.position=e[1];s.scale=Vector3.ONE*e[3];n.add_child(s)
	if not hel.has(k):
		var mi:MeshInstance3D=s.find_children("*","MeshInstance3D",true,false)[0];var m:StandardMaterial3D=mi.get_active_material(0).duplicate();m.albedo_color=e[2];m.cull_mode=BaseMaterial3D.CULL_DISABLED;hel[k]=m
		if k=="uk": m.metallic=.2;m.roughness=.8
		if fine:
			var q:=ShaderMaterial.new()
			q.shader=load("res://shaders/helm.gdshader")
			var t:Color={"uk":Color(.52,.47,.30),"deS":Color(.60,.63,.52),"fr":Color(.62,.71,.84)}[k]
			for a in [["ta",m.albedo_texture],["tn",m.normal_texture],["tint",Vector3(t.r,t.g,t.b)],["mud",mats.corpo.get_shader_parameter("mud_c")],["wet",mats.corpo.get_shader_parameter("wet")],["snow",mats.corpo.get_shader_parameter("snow")]]: q.set_shader_parameter(a[0],a[1])
			hel[k]=q
	for mi in s.find_children("*","MeshInstance3D",true,false): mi.material_override=hel[k];mi.layers=UOMO;mi.visibility_range_end=130.0*lodk
	return n
func _helmet()->void:
	var a:=BoneAttachment3D.new();a.bone_name="head";sk.add_child(a);helmet=helm_mesh(kit);a.add_child(helmet)
# un morto fermo costa poco: ombra solo da vicino e modelli semplici un po' prima
var riposo:=false
func riposa()->void:
	if riposo: return
	riposo=true
	for q in parts:
		q.visibility_range_begin*=.62
		if q.visibility_range_end<200.0*lodk: q.visibility_range_end*=.62
		if q.visibility_range_begin>8.0*lodk: q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if is_instance_valid(helmet):
		for q in helmet.find_children("*","GeometryInstance3D",true,false):
			q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			q.visibility_range_end=minf(q.visibility_range_end,80.0*lodk) if q.visibility_range_end>0 else 80.0*lodk
func push()->void:
	for p in parts: p.set_instance_shader_parameter("hide",hide);p.set_instance_shader_parameter("st",st)
	if helmet and kit=="deP": helmet.get_child(0).set_instance_shader_parameter("st",st)
func play(n:String,bl:=-1.0,sp:=1.0,restart:=false)->void:
	if cur==n and not restart: ap.speed_scale=sp;return
	cur=n;ap.speed_scale=sp
	if restart: ap.stop(true)
	ap.play(n,bl)
	if lib.get_animation(n).loop_mode!=Animation.LOOP_NONE and not restart: ap.seek(randf()*ap.current_animation_length,false)
func face(scr:float,eyes:float)->void:
	for h in heads: h.set_blend_shape_value(2,scr);h.set_blend_shape_value(3,eyes)
# posizione globale di un osso, valida sia animato sia ragdoll
func bone(b:int)->Transform3D:
	if sim and pbs.has(b): var p:PhysicalBone3D=pbs[b];return p.global_transform*p.body_offset.affine_inverse()
	return sk.global_transform*sk.get_bone_global_pose(b)
func rest_pos(b:int)->Vector3: var a:Array=info.rest[b];return Vector3(a[0],a[1],a[2])
func wound(b:int,p:Vector3,r:float)->void:
	var l:=bone(b).affine_inverse()*p+rest_pos(b)
	for q in parts: q.set_instance_shader_parameter("w%d"%(wn%5),Vector4(l.x,l.y,l.z,r))
	wn+=1
func blood(x:float)->void: st.z=minf(.62,st.z+x);push()
# nasconde regioni e scopre la carne corrispondente
func maim(bits:int)->void:
	if hide==0 and bits:
		var g:=_mi(M(kit+"_gore"),0,40*lodk,false);g.material_override=mats.carne
	hide|=bits;push()
	if (bits>>13&1 or bits>>2&1) and helmet: helmet.visible=false
	if (bits>>13&1 or bits>>2&1) and has_meta("mk"): get_meta("mk").visible=false
var meta_:=0 # 1 resta solo il busto, -1 solo il bacino e le gambe
# --- ragdoll
const PB=[[HIPS,-1,"box",.13,.0],[CHEST,HIPS,"box",.13,.0],[HEAD,CHEST,"sph",.105,.09],[UPL,CHEST,"cap",.05,0.0],[LOL,UPL,"cap",.042,.08],[UPR,CHEST,"cap",.05,0.0],[LOR,UPR,"cap",.042,.08],[THL,HIPS,"cap",.075,0.0],[SHL,THL,"cap",.055,.05],[THR,HIPS,"cap",.075,0.0],[SHR,THR,"cap",.055,.05]]
const NXT={UPL:LOL,LOL:HAL,UPR:LOR,LOR:HAR,THL:SHL,SHL:FTL,THR:SHR,SHR:FTR}
const MASS={HIPS:16.0,CHEST:24.0,HEAD:6.0,UPL:3.0,LOL:2.5,UPR:3.0,LOR:2.5,THL:9.0,SHL:5.0,THR:9.0,SHR:5.0}
# niente urti con i rottami (strato 4): fucile, elmo, arti e pezzi di carne nascono dentro il corpo, e la fisica per
# separarli lo sparava in aria di due o tre metri
func ragdoll(vel:Vector3,hitb:=-1,imp:=Vector3.ZERO)->void:
	if sim: return
	ap.pause();sim=PhysicalBoneSimulator3D.new();pbs.clear()
	for e in PB:
		var b:int=e[0];var p:=PhysicalBone3D.new();p.name="P%d"%b;p.bone_name=info.bones[b];var cs:=CollisionShape3D.new();var off:=Transform3D()
		if e[2]=="box": var s:=BoxShape3D.new();s.size=Vector3(.30,.22,.20) if b==HIPS else Vector3(.34,.36,.22);cs.shape=s;off.origin=Vector3(0,.0,0) if b==HIPS else Vector3(0,.16,.0)
		elif e[2]=="sph": var s:=SphereShape3D.new();s.radius=e[3];cs.shape=s;off.origin=Vector3(0,.08,.01)
		else:
			var d:=rest_pos(NXT[b])-rest_pos(b);var L:=d.length();var c:=CapsuleShape3D.new();c.radius=e[3];c.height=maxf(L+e[4],e[3]*2.05);cs.shape=c;off=Transform3D(Basis(Quaternion(Vector3.UP,-d.normalized())),d*.5+d.normalized()*e[4]*.5)
		p.body_offset=off;p.add_child(cs);_extra(b,p,off);p.mass=MASS[b];p.friction={HEAD:.35,UPL:.5,LOL:.5,UPR:.5,LOR:.5}.get(b,.9);p.linear_damp=.05;p.angular_damp=.8;p.collision_layer=2;p.collision_mask=1|2;p.can_sleep=true
		if e[1]>=0:
			var io:=off.affine_inverse()
			if b in [LOL,LOR,SHL,SHR]:
				var ax:=Vector3(1,0,0) if b in [SHL,SHR] else Vector3(0,1,0).cross(rest_pos(NXT[b])-rest_pos(b)).normalized()*(1)
				if b in [LOL,LOR]: ax=(rest_pos(NXT[b])-rest_pos(b)).cross(Vector3(0,0,1)).normalized()
				p.joint_type=PhysicalBone3D.JOINT_TYPE_HINGE;p.joint_offset=io*Transform3D(Basis(Quaternion(Vector3(0,0,1),ax)),Vector3());p.set("joint_constraints/angular_limit_enabled",true);p.set("joint_constraints/angular_limit_lower",-2.0 if b in [SHL,SHR] else -110.0 if false else -2.0);p.set("joint_constraints/angular_limit_upper",125.0);p.set("joint_constraints/angular_limit_softness",.9)
			else:
				var d2:=Vector3.UP if b in [HEAD,CHEST] else (rest_pos(NXT[b])-rest_pos(b)).normalized()
				p.joint_type=PhysicalBone3D.JOINT_TYPE_CONE;p.joint_offset=io*Transform3D(Basis(Quaternion(Vector3(1,0,0),d2)),Vector3());p.set("joint_constraints/swing_span",{CHEST:24.0,HEAD:44.0,UPL:88.0,UPR:88.0}.get(b,62.0));p.set("joint_constraints/twist_span",{CHEST:18.0,HEAD:40.0,UPL:55.0,UPR:55.0}.get(b,30.0))
		sim.add_child(p);pbs[b]=p
	sk.add_child(sim);sim.physical_bones_start_simulation()
	for b in pbs:
		pbs[b].linear_velocity=vel*randf_range(.85,1.1)
		if hide>>[0,0,1,1,2,1,3,4,14,1,5,6,15,7,8,9,9,10,11,12,12][b]&1: 
			# la parte strappata non c'e' piu': se urtava ancora il terreno, leggera com'era, scagliava in aria il resto del corpo
			pbs[b].collision_layer=0;pbs[b].collision_mask=1 if b in [HIPS,CHEST] else 0;pbs[b].gravity_scale=0.0;pbs[b].mass=.4
	if meta_!=0:
		# mezzo corpo: le parti che non ci sono piu' non pesano e non urtano
		for b in ([THL,SHL,THR,SHR] if meta_>0 else [HEAD,UPL,LOL,UPR,LOR]): pbs[b].collision_mask=0;pbs[b].gravity_scale=0.0
	for b in pbs: PhysicsServer3D.body_set_enable_continuous_collision_detection(pbs[b].get_rid(),true)
	if hitb>=0 and pbs.has(hitb) and pbs[hitb].collision_layer!=0: pbs[hitb].apply_central_impulse(imp)
	else: pbs[CHEST].apply_central_impulse(imp)
# piedi, mani e zaino: seguono l'osso vicino e toccano terra anche loro
func _extra(b:int,p:PhysicalBone3D,off:Transform3D)->void:
	var io:=off.affine_inverse()
	if b==SHL or b==SHR:
		var f:=FTL if b==SHL else FTR
		if hide>>(9 if b==SHL else 12)&1: return
		var lo:=sk.get_bone_global_pose(b).affine_inverse()*sk.get_bone_global_pose(f)
		var c:=CollisionShape3D.new();var s:=BoxShape3D.new();s.size=Vector3(.09,.08,.27);c.shape=s
		c.transform=io*(lo*Transform3D(Basis(),Vector3(0,-.045,.075)));p.add_child(c)
	elif b==LOL or b==LOR:
		var f:=HAL if b==LOL else HAR
		if hide>>(14 if b==LOL else 15)&1: return
		var lo:=sk.get_bone_global_pose(b).affine_inverse()*sk.get_bone_global_pose(f)
		var c:=CollisionShape3D.new();var s:=SphereShape3D.new();s.radius=.055;c.shape=s
		c.transform=io*(lo*Transform3D(Basis(),(rest_pos(f)-rest_pos(b)).normalized()*.07));p.add_child(c)
	elif b==CHEST:
		var c:=CollisionShape3D.new();var s:=BoxShape3D.new();s.size=Vector3(.28,.30,.16);c.shape=s
		c.transform=io*Transform3D(Basis(),Vector3(0,.10,-.17));p.add_child(c)
# segmenti del corpo per camminarci sopra e per non passarci attraverso con la testa
const SEG=[[HIPS,CHEST,.16],[CHEST,HEAD,.15],[HEAD,-1,.12],[THL,SHL,.09],[SHL,FTL,.07],[THR,SHR,.09],[SHR,FTR,.07],[UPL,LOL,.06],[LOL,HAL,.055],[UPR,LOR,.06],[LOR,HAR,.055]]
const SHID=[0,1,2,7,8,10,11,3,4,5,6]
func segs()->Array:
	var o:=[]
	for i in SEG.size():
		if hide>>SHID[i]&1: continue
		var a:=bone(SEG[i][0]).origin;var b:Vector3=bone(SEG[i][1]).origin if SEG[i][1]>=0 else bone(HEAD)*Vector3(0,.14,.01)
		o.append([a,b,SEG[i][2],1 if i<3 else 0])
	return o
# riporta in superficie le ossa finite sotto terra
const URAD={HIPS:.075,CHEST:.08,HEAD:.07,UPL:.03,LOL:.025,UPR:.03,LOR:.025,THL:.05,SHL:.035,THR:.05,SHR:.035}
func quota()->float: return bone(HIPS if meta_<=0 else CHEST).origin.y
func unsink(w,dt:float)->void:
	var rf:=quota()
	for b in pbs:
		var p:PhysicalBone3D=pbs[b];if p.collision_layer==0: continue
		var c:=p.global_position;var h:float=w.hb(c.x,c.z,rf)
		h+=URAD[b]
		var so:float=w.hc(c.x,c.z,rf)
		if c.y>so-URAD[b]: var v:=p.linear_velocity;v.y=minf(v.y,-1.2);p.linear_velocity=v
		if c.y<h and c.y>h-3.0: var v:=p.linear_velocity;v.y=maxf(v.y,minf(3.0,(h-c.y)*10.0));v.x*=.94;v.z*=.94;p.linear_velocity=v
# quanto e' alto da terra il punto piu' basso, e quanto il bacino
func clearance(w)->Vector2:
	var rf:=quota()
	var m:=9.0;for b in [HIPS,CHEST,HEAD,SHL,SHR,LOL,LOR]:
		var c:=bone(b).origin;m=minf(m,c.y-w.hb(c.x,c.z,rf))
	var c:=bone(HIPS).origin;return Vector2(m,c.y-w.hb(c.x,c.z,rf))
# il busto e' ancora in piedi: un morto non ci puo' restare, nemmeno appoggiato a una parete
func dritto(w)->bool:
	if meta_!=0: return false
	var a:=bone(HIPS).origin;var b:=bone(CHEST).origin;var u:=(b-a).normalized()
	if u.y<.55: return false
	var g:=1e9
	for i in 6: g=minf(g,w.hb(a.x+cos(i*TAU/6)*.22,a.z+sin(i*TAU/6)*.22,a.y))
	return a.y-g>.45
func shove(b:int,i:Vector3)->void:
	# una parte strappata pesa pochi grammi: spingerla come se ci fosse ancora lanciava in aria tutto il corpo
	if sim and pbs.has(b) and pbs[b].collision_layer!=0: pbs[b].apply_central_impulse(i)
# un corpo senza vita non resta in equilibrio: cedono le ginocchia, il busto segue il colpo
func buckle(dt:float,dir:Vector3)->void:
	if not sim: return
	var f:=(bone(HIPS).basis*Vector3(0,0,1));f.y=0;f=f.normalized();var k:=dt*60.0
	for e in [[THL,SHL],[THR,SHR]]:
		if pbs.has(e[0]) and pbs[e[0]].collision_layer!=0: var p:PhysicalBone3D=pbs[e[0]];p.apply_impulse((f*2.7+Vector3(0,.1,0))*k,bone(e[1]).origin-p.global_position)
		if pbs.has(e[1]) and pbs[e[1]].collision_layer!=0: pbs[e[1]].apply_central_impulse(-f*1.3*k)
	pbs[CHEST].apply_central_impulse((dir*2.5+Vector3(0,-2.2,0))*k);pbs[HIPS].apply_central_impulse(Vector3(0,-4.2,0)*k+dir*.5*k)
# un busto spezzato non resta seduto sul taglio: si rovescia
func rovescia(dt:float,dir:Vector3)->bool:
	if not sim or meta_!=1: return false
	var u:=bone(CHEST).basis.y.normalized()
	if absf(u.y)<.42: return false
	pbs[CHEST].apply_impulse(dir*dt*150.0,u*.34);return true
func still()->bool:
	if not sim: return true
	for b in [HIPS,CHEST,THL,THR,HEAD]:
		if pbs[b].linear_velocity.length_squared()>.012: return false
	return true
# un morto non tiene in alto niente: braccia e gambe rimaste per aria si lasciano cadere fino a terra o sul corpo stesso
func molle(w,T:=.38)->bool:
	if sim or not lay_.is_empty(): return false
	var n:=sk.get_bone_count();var a:=[];var b:=[]
	for i in n: a.append(sk.get_bone_pose_position(i));b.append(sk.get_bone_pose_rotation(i))
	sk.force_update_all_bone_transforms()
	var rf:=quota()
	var h0:=bone(HIPS).origin;var h1:=bone(CHEST).origin;var h2:=bone(HEAD).origin;var mosso:=false
	for e in [[UPL,LOL,HAL,3,4,.045],[UPR,LOR,HAR,5,6,.045],[THL,SHL,FTL,7,8,.07],[THR,SHR,FTR,10,11,.07]]:
		if hide>>int(e[3])&1: continue
		var arm:bool=e[5]<.05
		for j in 2:
			if j==1 and hide>>int(e[4])&1: break
			var A:=bone(e[j]).origin;var B:=bone(e[j+1]).origin;var d:=B-A;var L:=d.length()
			var su:=func(q:Vector3)->float: return q.y-w.hb(q.x,q.z,rf)-float(e[5])
			var busto:=func(q:Vector3)->bool:
				if not arm: return false
				for s in [[h0,h1],[h1,h2]]:
					var u:=Geometry3D.get_closest_point_to_segment(q,s[0],s[1])
					if u.distance_to(q)<.225 and q.y-u.y<.215: return true
				return false
			var g0:float=su.call(B)
			if g0>-.05 and (g0<=.055 or busto.call(B)): continue
			var hd:=Vector3(d.x,0,d.z)
			if hd.length()<.12: hd=(A-(h1 if arm else h0))*Vector3(1,0,1)
			if hd.length()<.02: hd=bone(HIPS).basis.x
			hd=hd.normalized()
			var el:=asin(clampf(d.y/L,-1,1));var st:=-.07 if g0>0 else .07;var B2:=B
			for k in 44:
				el+=st;B2=A+(hd*cos(el)+Vector3.UP*sin(el))*L
				var g1:float=su.call(B2)
				if st<0 and (g1<=.02 or busto.call(B2)) or st>0 and g1>=-.01 or absf(el)>1.45: break
			var ax:=d.cross(B2-A)
			if ax.length()<1e-5: continue
			var I:=sk.global_transform.basis.orthonormalized().inverse()
			var G:=I*Basis(ax.normalized(),d.angle_to(B2-A))*sk.global_transform.basis.orthonormalized()*sk.get_bone_global_pose(e[j]).basis.orthonormalized()
			var pr:=sk.get_bone_parent(e[j])
			sk.set_bone_pose_rotation(e[j],(sk.get_bone_global_pose(pr).basis.orthonormalized().inverse()*G).orthonormalized().get_rotation_quaternion())
			sk.force_update_all_bone_transforms();mosso=true
	if not mosso: return false
	var p2:=[];var r2:=[]
	for i in n: p2.append(sk.get_bone_pose_position(i));r2.append(sk.get_bone_pose_rotation(i))
	if T>0:
		for i in n: sk.set_bone_pose_rotation(i,b[i])
		lay_={"t":0.0,"T":T,"g":global_transform,"G":global_transform,"a":a,"b":b,"R":{"p":p2,"r":r2}}
	held=true
	return true
# altezza libera fra un punto e la superficie piu' vicina: sotto, di fianco o il tetto di un riparo
static func gap(w,q:Vector3,ok:float,rf:float)->float:
	var b:float=q.y-w.hb(q.x,q.z,rf)
	if b<=ok: return b
	for i in 8:
		var a:=i*PI/4
		b=minf(b,Vector2(maxf(0,q.y-w.hb(q.x+cos(a)*.24,q.z+sin(a)*.24,rf)),.24).length())
		if b<=ok: return b
	return b
# vero solo se bacino, busto e testa poggiano davvero: un ginocchio a terra non basta
func lies(w)->bool:
	var a:=bone(HIPS).origin;var b:=bone(CHEST).origin
	var rf:=quota();var ga:float=w.hb(a.x,a.z,rf);var gb:float=w.hb(b.x,b.z,rf)
	if a.y<w.h(a.x,a.z)-.04 or b.y<w.h(b.x,b.z)-.04 or a.y<ga-.2 or b.y<gb-.2: return false
	# infilato nel soffitto di un ricovero
	for q in [a,b,bone(HEAD).origin]: if q.y>w.hc(q.x,q.z,rf)-.03: return false
	if dritto(w): return false
	# appeso a una parete non vuol dire a terra: sotto il bacino e il busto ci deve essere il suolo
	if a.y-ga>.50 or b.y-gb>.58: return false
	if gap(w,a,.32,rf)>.32: return false
	if gap(w,b,.40,rf)>.40: return false
	return hide>>2&1 or gap(w,bone(HEAD).origin,.58,rf)<=.58
# pose distese ricavate dalla fisica su terreno piano: servono a chi cade lontano o resta impigliato
static var rests:Array=[]
const RP=[HIPS,CHEST,HEAD,SHL,SHR,FTL,FTR,HAL,HAR]
var lay_:={}
func _frame()->Transform3D:
	var a:=bone(HIPS).origin;var d:=bone(CHEST).origin-a;d.y=0
	if d.length()<.08: d=bone(HIPS).basis.z;d.y=0
	return Transform3D(Basis(Vector3.UP,atan2(d.x,d.z)),a)
func rest_data(gy:float)->Dictionary:
	var F:=_frame();F.origin.y=gy;var I:=F.affine_inverse();var o:={"root":I*global_transform,"p":[],"r":[],"q":[]}
	for i in sk.get_bone_count(): o.p.append(sk.get_bone_pose_position(i));o.r.append(sk.get_bone_pose_rotation(i))
	for b in RP: o.q.append(I*bone(b).origin)
	return o
func lay(w,T:float)->void:
	if sim: freeze()
	if rests.is_empty():
		var f:=FileAccess.open("res://res/rests.bin",FileAccess.READ)
		if f==null: return
		rests=f.get_var()
	var F:=_frame();var c:=F.origin;var y0:=F.basis.get_euler().y;var best=null;var bs:=1e9
	# se sotto c'e' un ciglio o una parete, il corpo rotola fino al punto piano piu' basso li' accanto
	var rel:=func(x:float,z:float)->float:
		var a0:=1e9;var a1:=-1e9
		for i in 6: var g0:float=w.hb(x+cos(i*TAU/6)*.55,z+sin(i*TAU/6)*.55,c.y);a0=minf(a0,g0);a1=maxf(a1,g0)
		return a1-a0
	if rel.call(c.x,c.z)>.55:
		var bq:=1e9;var bc:=c
		for R0 in [.4,.8,1.2,1.6]: for i in 10:
			var X:float=c.x+cos(i*TAU/10)*R0;var Z:float=c.z+sin(i*TAU/10)*R0;var g1:float=w.hb(X,Z,c.y)
			if g1>c.y+.25: continue
			var q0:float=rel.call(X,Z)*1.6+R0*.5+(g1-c.y)*.25
			if q0<bq: bq=q0;bc=Vector3(X,maxf(g1+.1,minf(c.y,g1+.3)),Z)
		c=bc
	for n in 14:
		var R:Dictionary=rests.pick_random();var yaw:float=y0+(0.0 if n==0 else randf_range(-.6,.6) if n<6 else randf()*6.28)
		var u:=Vector3(sin(yaw),0,cos(yaw));var v:=Vector3(u.z,0,-u.x)
		var su:float=(w.hb(c.x+u.x*.55,c.z+u.z*.55,c.y)-w.hb(c.x-u.x*.65,c.z-u.z*.65,c.y))/1.2;var sv:float=(w.hb(c.x+v.x*.3,c.z+v.z*.3,c.y)-w.hb(c.x-v.x*.3,c.z-v.z*.3,c.y))/.6
		if absf(su)>1.3 or absf(sv)>1.3: bs=minf(bs,1e8);continue
		var bz:=Vector3(u.x,su,u.z).normalized();var bx:=(Vector3(v.x,sv,v.z)).normalized();var by:=bz.cross(bx).normalized();var B:=Basis(by.cross(bz).normalized(),by,bz)
		var e:=[];var m:=0.0
		for q in R.q: var p:Vector3=c+B*q;var x:float=(p.y-c.y)-(w.hb(p.x,p.z,c.y)-c.y)-q.y;e.append(x);m+=x
		m/=e.size();var k:=0.0
		for x in e: k=maxf(k,absf(x-m))
		if k<bs: bs=k;best=[R,Transform3D(B,Vector3(c.x,c.y-m-.015,c.z))]
	if best==null:
		var R:Dictionary=rests.pick_random();best=[R,Transform3D(Basis(Vector3.UP,y0),Vector3(c.x,w.hb(c.x,c.z,c.y),c.z))]
	var a:=[];var b:=[]
	for i in sk.get_bone_count(): a.append(sk.get_bone_pose_position(i));b.append(sk.get_bone_pose_rotation(i))
	lay_={"t":0.0,"T":maxf(T,.001),"g":global_transform,"G":best[1]*best[0].root,"a":a,"b":b,"R":best[0]};held=true
	if T<=0: lay_step(1)
# caduta senza fisica: accelera come un corpo vero e si ferma a terra
func lay_step(dt:float)->bool:
	if lay_.is_empty(): return false
	lay_.t+=dt;var k:=clampf(lay_.t/lay_.T,0,1);k=k*k*(1.9-.9*k)
	global_transform=lay_.g.interpolate_with(lay_.G,k)
	for i in sk.get_bone_count(): sk.set_bone_pose_position(i,lay_.a[i].lerp(lay_.R.p[i],k));sk.set_bone_pose_rotation(i,lay_.b[i].slerp(lay_.R.r[i],k))
	if lay_.t>=lay_.T: lay_={}
	return true
# congela la posa attuale e libera la fisica
func freeze()->void:
	if not sim: return
	var inv:=sk.global_transform.affine_inverse();var G:={};for b in pbs: G[b]=inv*bone(b)
	var n:=sk.get_bone_count();var gl:Array[Transform3D]=[];gl.resize(n)
	for i in n:
		var p:=sk.get_bone_parent(i);var l:=sk.get_bone_pose(i);gl[i]=(gl[p]*l) if p>=0 else l
		if G.has(i): gl[i]=Transform3D(G[i].basis.orthonormalized(),G[i].origin)
		var lo:Transform3D=(gl[p].affine_inverse()*gl[i]) if p>=0 else gl[i];sk.set_bone_pose_position(i,lo.origin);sk.set_bone_pose_rotation(i,lo.basis.get_rotation_quaternion())
	sim.physical_bones_stop_simulation();sk.remove_child(sim);sim.queue_free();sim=null;pbs={};held=true
