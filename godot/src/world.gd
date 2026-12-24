class_name World extends Node3D
# Campo di battaglia: rilievo reale, trincee, percorsi, oggetti distruttibili, macchie permanenti
const W:=200.0
const D:=400.0
const CELL:=.25
const GX:=801
const GZ:=1601
const TILE:=10.0
var J:Dictionary
var sc:Dictionary
var H:PackedFloat32Array
var H0:PackedFloat32Array
var mask:PackedByteArray
var nxt:PackedByteArray
var nodes:Array[Vector3]=[] # x, tipo, z
var grid:={}
var ln:={}
var tr:={}
var fl:={}
var rooms:Array
var roofs:Array
var wires:Array
var lamps:Array[Vector3]=[]
var ladders:Array
var dug:Array
var mgx:Dictionary
var trees:Array
var img:Image
var hmap:ImageTexture
var dirty:=false
var noise:=FastNoiseLite.new()
var dyn:Array=[]
var broken:Array=[] # [tipo, trasformata]
var gaps:PackedVector4Array=[]
var gapn:=0
var wmat:ShaderMaterial
var gmat:Array[ShaderMaterial]=[]
var tmat:ShaderMaterial
var vp:SubViewport
var painter:Node2D
var tiles:={}
var body:StaticBody3D
var meshes:={}
var mats_kind:={}
var Q:Dictionary
var bodyb:PackedByteArray
static func rnd(a:float,b:float)->float: return a+randf()*(b-a)
func _slice(r:Array)->PackedByteArray: return bodyb.slice(int(r[0]),int(r[0]+r[1]))
func load_world(id:String,q:Dictionary)->void:
	Q=q;var f:=FileAccess.open("res://data/%s.world"%id,FileAccess.READ);var hl:=f.get_32();var bl:=f.get_32();J=JSON.parse_string(f.get_buffer(hl).get_string_from_utf8());bodyb=f.get_buffer(f.get_length()-f.get_position()).decompress(bl,FileAccess.COMPRESSION_ZSTD)
	sc=J.sc;H=_slice(J.H).to_float32_array();H0=_slice(J.H0).to_float32_array();mask=_slice(J.mask);nxt=_slice(J.nx);noise.frequency=.9;noise.seed=7
	for n in J.nodes: nodes.append(Vector3(n[0],n[2],n[1]))
	for i in nodes.size():
		var k:=Vector2i(floori(nodes[i].x/4),floori(nodes[i].z/4))
		if not grid.has(k): grid[k]=PackedInt32Array()
		grid[k].append(i)
	for k in J.line: var o:Dictionary=J.line[k];ln[int(k)]=_slice(o.l).to_float32_array();tr[int(k)]=_slice(o.t).to_float32_array();fl[int(k)]=_slice(o.f).to_float32_array()
	rooms=J.rooms;roofs=J.roofs;wires=J.wires;ladders=J.ladders;dug=J.dug;trees=J.trees;for l in J.lamps: lamps.append(Vector3(l[0],l[1],l[2]))
	for k in J.mgx: mgx[int(k)]=J.mgx[k]
	_bars();_splat();_terrain();_props();_wlev();_revet();_clods();_wire();_dress();_far();if Q.grass>0 and sc.ground.grass>0: _grass()
	body=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;add_child(body);bodyb=PackedByteArray()
func _samp(a:PackedFloat32Array,x:float)->float: var u:=clampf((x+100.0)*5.0,0,999.99);var i:=int(u);return a[i]+(a[i+1]-a[i])*(u-i)
func line(x:float,k:int)->float: return _samp(ln[k],x)
func tc(x:float,k:int)->float: return _samp(tr[k],x)
func floor_y(x:float,k:int)->float: return _samp(fl[k],x)
func steep(x:float,k:int,d:=.5)->bool: return absf(tc(x+d,k)-line(x+d,k)-tc(x-d,k)+line(x-d,k))>.12
func h(x:float,z:float)->float:
	var u:=clampf((x+100.0)*4.0,0,799.99);var v:=clampf((z+200.0)*4.0,0,1599.99);var i:=int(u);var j:=int(v);u-=i;v-=j;var o:=j*GX+i
	return (H[o]*(1.0-u)+H[o+1]*u)*(1.0-v)+(H[o+GX]*(1.0-u)+H[o+GX+1]*u)*v
func hs(x:float,z:float)->float:
	return h(x,z)+(.07 if in_trench(x,z)>0 else 0.0)
func normal(x:float,z:float)->Vector3: return Vector3(h(x-.2,z)-h(x+.2,z),.4,h(x,z-.2)-h(x,z+.2)).normalized()
func in_trench(x:float,z:float)->int:
	var i:=roundi((x+100.0)*4.0);var j:=roundi((z+200.0)*4.0);return 0 if i<0 or j<0 or i>=GX or j>=GZ else mask[j*GX+i]
func roofed(x:float,z:float)->bool:
	for q in roofs: if absf(x-q.x)<q.w*.5 and absf(z-q.z)<q.d*.5: return true
	return false
func node(x:float,z:float)->int:
	var b:=-1;var m:=16.0;var kx:=floori(x/4);var kz:=floori(z/4)
	for a in range(-1,2): for c in range(-1,2):
		var l=grid.get(Vector2i(kx+a,kz+c));if l==null: continue
		for i:int in l: var n:=nodes[i];var d:=(n.x-x)*(n.x-x)+(n.z-z)*(n.z-z);if d<m: m=d;b=i
	return b
func step_to(a:int,b:int)->int: return -1 if a<0 or b<0 else nxt.decode_s16((a*nodes.size()+b)*2)
func walk(x:float,z:float,X:float,Z:float)->bool:
	var L:=Vector2(X-x,Z-z).length();var n:=ceili(L/.4);var y:=h(x,z)
	for i in range(1,n+1): var t:=float(i)/n;var q:=h(x+(X-x)*t,z+(Z-z)*t);if q-y>.75: return false
	else: y=q
	return true
func wire_at(x:float,z:float):
	for w in wires:
		if absf(x-w[0])<w[2] and absf(z-w[1])<w[3]:
			for g in gaps: if Vector2(x-g.x,z-g.y).length()<g.z: return null
			return w
	return null
# visibilita' sopra il terreno: passo adattivo in base alla quota libera
var pools:Array=[] # [x, z, raggio] delle pozze
var hulls:Array=[] # carri: fermano la vista e i colpi
func los(a:Vector3,b:Vector3,skip=null)->bool:
	var d:=b-a;var L:=d.length();if L<.6: return true
	for t in hulls:
		if t!=skip:
			var r:Array=t.hit_ray(a,d/L,L)
			if not r.is_empty() and r[0]<L-3.6: return false
	if not blocks.is_empty() and box_ray(a,b)!=null: return false
	d/=L;var t:=.5
	while t<L-.4:
		var p:=a+d*t;var c:=p.y-h(p.x,p.z);if c<0.0: return false
		t+=clampf(c*.7,.28,2.2)
	return true
# distanza a cui un raggio tocca il suolo, o -1
func ground_ray(o:Vector3,d:Vector3,mx:float,drop:=7.6e-6)->float:
	var g:=_terrain_ray(o,d,mx,drop);hitn=null;if blocks.is_empty(): return g
	var L:=g if g>0 else mx;var r=box_ray(o,o+d*L);if r!=null: return o.distance_to(r)
	hitn=null;return g
func _terrain_ray(o:Vector3,d:Vector3,mx:float,drop:float)->float:
	var t:=.4;var pt:=0.0
	while t<mx:
		var x:=o.x+d.x*t;var z:=o.z+d.z*t;if absf(x)>99.5 or absf(z)>199.5: return -1.0
		var c:=o.y+d.y*t-drop*t*t-h(x,z)
		if c<0.0:
			var a:=pt;var b:=t
			for i in 5: var m:=(a+b)*.5;if o.y+d.y*m-drop*m*m<h(o.x+d.x*m,o.z+d.z*m): b=m
			else: a=m
			return b
		pt=t;t+=clampf(c*.6,.3,3.0)
	return -1.0
# --- crateri
func dig(x:float,z:float,R:float,dp:float)->Rect2i:
	var E:=R*1.75;var i0:=maxi(0,floori((x-E+100)*4));var i1:=mini(GX-1,ceili((x+E+100)*4));var j0:=maxi(0,floori((z-E+200)*4));var j1:=mini(GZ-1,ceili((z+E+200)*4));var c:=h(x,z)
	for j in range(j0,j1+1):
		var pz:=j*CELL-200.0;var o:=j*GX+i0
		for i in range(i0,i1+1):
			var px:=i*CELL-100.0;var dx:=px-x;var dz:=pz-z;var l:=sqrt(dx*dx+dz*dz)
			if l<E:
				var d:=l/(R*(1.0+.16*noise.get_noise_2d(dx/(l+.01)*1.6+x,dz/(l+.01)*1.6+z)))
				if d<1.0: var k:=1.0-d*d;H[o]=lerpf(H[o],minf(H[o],c),.5*k)-dp*pow(k,1.15)+dp*.24*smoothstep(.72,1.0,d)+noise.get_noise_2d(px*3.0,pz*3.0)*.05*k
				elif d<1.75: H[o]+=dp*.24*(1.0-smoothstep(1.0,1.75,d))*(1.0+.7*noise.get_noise_2d(px*2.2,pz*2.2))
				var e:=H[o]-H0[o];if e>.32: H[o]=H0[o]+.32+(1.0-exp(-(e-.32)*1.6))*.34
			o+=1
	return Rect2i(i0,j0,i1-i0+1,j1-j0+1)
func crater(x:float,z:float,R:float,dp:float)->void:
	if absf(x)>97 or absf(z)>197: return
	var t:=in_trench(x,z)>0 or in_trench(x,z+R*.7)>0 or in_trench(x,z-R*.7)>0 or in_trench(x+R*.7,z)>0 or in_trench(x-R*.7,z)>0
	var r:=dig(x,z,R*.6 if t else R,dp*.25 if t else dp)
	_unreveal(x,z,R*.84)
	for j in range(r.position.y,r.end.y): var a:=j*GX+r.position.x;var row:=_hv(a,r.size.x).to_byte_array();img.blit_rect(Image.create_from_data(r.size.x,1,false,Image.FORMAT_RF,row),Rect2i(0,0,r.size.x,1),Vector2i(r.position.x,j))
	_retile(x,z,R)
	stain(x,z,R*1.6,.75,0,.5);stain(x,z,R*.85,.6,0,.3);cut_wire(x,z,R*1.35)
	_sweep(x,z,R)
var moved:Array=[] # dove il suolo e' cambiato: corpi e rottami vicini vanno ricontrollati
func _retile(x:float,z:float,R:float)->void:
	moved.append(Vector3(x,z,R*2.0+.8))
	dirty=true
	for a in range(floori((x-R*2+100)/TILE),floori((x+R*2+100)/TILE)+1): for b in range(floori((z-R*2+200)/TILE),floori((z+R*2+200)/TILE)+1):
		var k:=Vector2i(a,b);if tiles.has(k): _tile_shape(k,tiles[k])
# oggetti travolti: spariscono e, se vicini, ricompaiono come rottami
func _sweep(x:float,z:float,R:float,L:Array=dyn)->void:
	var E:=R*1.9
	for m in L:
		var bb:AABB=m.bb;if m.wr>0: bb=bb.grow(9.0)
		if x<bb.position.x-E or x>bb.end.x+E or z<bb.position.z-E or z>bb.end.z+E: continue
		var P:PackedVector3Array=m.p
		if m.wr>0:
			_drain(m,x,z,E)
			continue
		for i in P.size():
			var p:=P[i];if p.y<-50: continue
			var d:=Vector2(p.x-x,p.z-z).length()
			if d<R*1.05*m.k:
				var tf:Transform3D=m.mm.get_instance_transform(i)
				if m.kind!="" and broken.size()<26 and randf()<.75: broken.append([m.kind,tf])
				P[i]=Vector3(p.x,-99,p.z);tf.origin.y=-99;m.mm.set_instance_transform(i,tf)
			elif d<E:
				var gy:=h(p.x,p.z)
				if m.settle or p.y>gy+.12:
					var tf:Transform3D=m.mm.get_instance_transform(i)
					tf.origin.y=gy+(0.0 if m.settle else minf(.12,p.y-gy)*.2)
					P[i]=tf.origin
					m.mm.set_instance_transform(i,tf)
		m.p=P
# l'acqua si abbassa fino al punto piu' basso del bordo: niente dischi a mezz'aria
# gruppi di oggetti entro r metri: chi passa di continuo cerca solo fra questi
func near_dyn(x:float,z:float,r:float)->Array:
	var o:=[]
	for m in dyn:
		var bb:AABB=m.bb
		if x>bb.position.x-r and x<bb.end.x+r and z>bb.position.z-r and z<bb.end.z+r:
			o.append(m)
	return o
func _drain(m:Dictionary,x:float,z:float,E:float)->void:
	for i in m.p.size():
		var t:Transform3D=m.mm.get_instance_transform(i)
		if t.origin.y<-50: continue
		var r:float=m.wr*t.basis.x.length()
		if Vector2(t.origin.x-x,t.origin.z-z).length()>r+E: continue
		var y:=t.origin.y
		for a in 20:
			var u:=t*Vector3(cos(a*TAU/20)*m.wr*.94,0,sin(a*TAU/20)*m.wr*.94)
			y=minf(y,h(u.x,u.z)+.01)
		var q:Vector3=t.origin
		q.y=y if y>h(q.x,q.z)-.9 else -99.0
		t.origin=q
		m.p[i]=q
		m.mm.set_instance_transform(i,t)
func cut_wire(x:float,z:float,r:float)->void:
	var hit:=false
	for w in wires: if absf(x-w[0])<w[2]+r and absf(z-w[1])<w[3]+r: hit=true;break
	if not hit: return
	if gaps.size()<64: gaps.append(Vector4(x,z,r,0))
	else: gaps[gapn%64]=Vector4(x,z,r,0)
	gapn+=1;var a:=gaps.duplicate();a.resize(64);wmat.set_shader_parameter("gaps",a);wmat.set_shader_parameter("ng",mini(64,gaps.size()))
# collisioni del suolo solo dove c'e' qualcosa che cade
func need(x:float,z:float)->void:
	for a in [-1.6,1.6]: for b in [-1.6,1.6]:
		var k:=Vector2i(floori((x+a+100)/TILE),floori((z+b+200)/TILE))
		if tiles.has(k) or k.x<0 or k.y<0 or k.x>=20 or k.y>=40: continue
		var c:=CollisionShape3D.new();c.shape=HeightMapShape3D.new();c.scale=Vector3.ONE*CELL;c.position=Vector3(k.x*TILE-100+TILE*.5,0,k.y*TILE-200+TILE*.5);body.add_child(c);tiles[k]=c;_tile_shape(k,c)
func _tile_shape(k:Vector2i,c:CollisionShape3D)->void:
	var d:=PackedFloat32Array();var i0:=k.x*40;var j0:=k.y*40
	for j in 41: var o:=(j0+j)*GX+i0;d.append_array(H.slice(o,o+41))
	for i in d.size(): d[i]*=4.0
	var s:HeightMapShape3D=c.shape;s.map_width=41;s.map_depth=41;s.map_data=d
# --- macchie permanenti: disegnate una volta sola e mai cancellate
class Painter extends Node2D:
	var q:Array=[]
	var tx:Array=[]
	func _draw()->void:
		for s in q: draw_set_transform(Vector2((s[0]+100.0)*s[8],(s[1]+200.0)*s[8]),-s[3],Vector2(1,s[7]));var r:float=s[2]*s[8]*1.25;draw_texture_rect(tx[randi()%tx.size()],Rect2(-r,-r,r*2,r*2),false,Color(s[4],s[5],s[6],1))
var stq:Array=[]
func _splat()->void:
	var n:int=Q.splat;vp=SubViewport.new();vp.size=Vector2i(n/2,n);vp.disable_3d=true;vp.transparent_bg=true;vp.render_target_clear_mode=SubViewport.CLEAR_MODE_ONCE;vp.render_target_update_mode=SubViewport.UPDATE_ONCE;add_child(vp);painter=Painter.new();var m:=CanvasItemMaterial.new();m.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD;painter.material=m;for i in 4: painter.tx.append(load("res://tex/stain%d.png"%i))
	vp.add_child(painter);for s in J.stains: stq.append(s)
	for q in nodes: stain(q.x,q.z,1.9 if int(q.y)==6 else 1.25,.10,0,.75)
	if sc.ground.trees: for i in 260: stain(rnd(-100,100),rnd(-180,180),rnd(1.5,6.5),rnd(.25,.65),0,randf()*.6)
func stain(x:float,z:float,r:float,burn:float,blood:float,fresh:=0.0,asp:=1.0,rot:=99.0)->void: stq.append([x,z,r,rot if rot<90 else randf()*6.28,burn,blood,fresh,asp])
func _terrain()->void:
	img=Image.create_from_data(GX,GZ,false,Image.FORMAT_RF,H.to_byte_array());hmap=ImageTexture.create_from_image(img);var g:Dictionary=sc.ground
	tmat=ShaderMaterial.new();tmat.shader=shd("terrain",Q.i>1);var base:="burned_ground_01" if g.snow>.3 else "brown_mud_03";var top:="snow_02" if g.snow>.3 else "sparse_grass"
	for e in [["hmap",hmap],["splat",vp.get_texture()],["ta",_t(base+"_d")],["na",_t(base+"_n")],["ma",_t(base+"_m")],["tb",_t(top+"_d")],["nb",_t(top+"_n")],["mb",_t(top+"_m")],["tc",_t("brown_mud_rocks_01_d")],["nc",_t("brown_mud_rocks_01_n")],["mc3",_t("brown_mud_rocks_01_m")],["tw",_t("excavated_soil_wall_d")],["nw",_t("excavated_soil_wall_n")],["mw",_t("excavated_soil_wall_m")],["chalk",g.chalk],["grass",g.grass],["snow",g.snow],["wet",g.wet],["rain",1.0 if sc.get("weather","")=="drizzle" else 0.0]]: tmat.set_shader_parameter(e[0],e[1])
	tmat.set_shader_parameter("det",1 if Q.i>1 else 0)
	# da alta in su il suolo sotto i piedi ha una maglia di dodici centimetri
	var fine:bool=Q.i>1
	var lod:=[];for n in ([160,80,40,20,10] if fine else [80,40,20,10]): lod.append(_plane(n))
	var R:=[0.0,24.0*Q.lod,60.0*Q.lod,120.0*Q.lod,0.0]
	if fine: R.insert(1,17.0)
	for a in 10: for b in 20:
		var x0:=a*20-100;var z0:=b*20-200;var lo:=1e9;var hi:=-1e9
		for i in range(0,81,4): for j in range(0,81,4): var y:=H[((z0+200)*4+j)*GX+(x0+100)*4+i];lo=minf(lo,y);hi=maxf(hi,y)
		for l in lod.size():
			var m:=MeshInstance3D.new();m.mesh=lod[l];m.material_override=tmat;m.position=Vector3(x0+10,0,z0+10);m.custom_aabb=AABB(Vector3(-10,lo-3.5,-10),Vector3(20,hi-lo+5.5,20));m.visibility_range_begin=R[l];m.visibility_range_end=R[l+1];m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if l<(3 if fine else 2) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(m)
# quota dell'acqua attorno a ogni pozza, per bagnare la sponda
func _wlev()->void:
	var I:=Image.create(401,801,false,Image.FORMAT_RGF)
	I.fill(Color(-99,0,0))
	for q in pools:
		var r:float=q[2]*1.45+.6
		for j in range(maxi(0,floori((q[1]+200-r)*2)),mini(800,ceili((q[1]+200+r)*2))+1):
			for i in range(maxi(0,floori((q[0]+100-r)*2)),mini(400,ceili((q[0]+100+r)*2))+1):
				var d:=Vector2(i*.5-100-q[0],j*.5-200-q[1]).length()/r
				var o:=I.get_pixel(i,j)
				if d<1.0: I.set_pixel(i,j,Color(maxf(o.r,q[3]),maxf(o.g,smoothstep(.85,.6,d)),0))
	tmat.set_shader_parameter("wlev",ImageTexture.create_from_image(I))
# lo stesso shader compilato con il dettaglio acceso o spento: in bassa e media i rami in piu' spariscono davvero
static var shc:={}
static func shd(n:String,hi:bool)->Shader:
	var k:=n+str(hi)
	if not shc.has(k):
		var s:=Shader.new()
		s.code=load("res://shaders/%s.gdshader"%n).code.replace("uniform int det=0;","const int det=%d;"%int(hi)).replace("uniform int det = 0;","const int det=%d;"%int(hi))
		shc[k]=s
	return shc[k]
# uno shader compilato per ogni tipo di oggetto: niente scelte pixel per pixel
static func _kind(m:ShaderMaterial,k:int)->void:
	var n:="prop%d"%k
	if not shc.has(n):
		var s:=Shader.new()
		s.code=load("res://shaders/prop.gdshader").code.replace("uniform int kind=0;","const int kind=%d;"%k)
		shc[n]=s
	m.shader=shc[n]
	m.set_meta("kind",k)
func _t(n:String)->Texture2D: return load("res://tex/%s.webp"%n)
func _plane(n:int)->ArrayMesh:
	var P:=PackedVector3Array();var I:=PackedInt32Array();var s:=20.0/n
	for j in n+1: for i in n+1: P.append(Vector3(i*s-10,0,j*s-10))
	for j in n: for i in n: var a:=j*(n+1)+i;var c:=a+n+1;I.append_array([a,a+1,c,a+1,c+1,c])
	for e in 4: # gonne contro le fessure fra livelli
		var b:=P.size();for i in n+1: var t:=i*s-10;P.append([Vector3(t,-1.2,-10),Vector3(t,-1.2,10),Vector3(-10,-1.2,t),Vector3(10,-1.2,t)][e])
		for i in n: var q:int=[i,n*(n+1)+i,i*(n+1),i*(n+1)+n][e];var r:int=[i+1,n*(n+1)+i+1,(i+1)*(n+1),(i+1)*(n+1)+n][e];if e==0 or e==3: I.append_array([q,b+i,r,r,b+i,b+i+1])
		else: I.append_array([q,r,b+i,r,b+i+1,b+i])
	var a:=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=P;var N:=PackedVector3Array();N.resize(P.size());N.fill(Vector3.UP);a[Mesh.ARRAY_NORMAL]=N;a[Mesh.ARRAY_INDEX]=I;var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);return m
func _geo(i:int)->ArrayMesh:
	var g:Dictionary=J.geo[i];var a:=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=_slice(g.p).to_vector3_array();a[Mesh.ARRAY_NORMAL]=_slice(g.n).to_vector3_array();a[Mesh.ARRAY_INDEX]=_slice(g.i).to_int32_array()
	if g.u!=null: a[Mesh.ARRAY_TEX_UV]=_slice(g.u).to_vector2_array()
	var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	if g.u!=null: var st:=SurfaceTool.new();st.create_from(m,0);st.generate_tangents();m=st.commit()
	return m
func _mat(d:Dictionary,kind:String)->Material:
	if d.r<.1: var w:=ShaderMaterial.new();w.shader=shd("water",Q.i>1);w.set_shader_parameter("splat",vp.get_texture());w.set_shader_parameter("hmap",hmap);w.set_shader_parameter("det",1 if Q.i>1 else 0);w.set_shader_parameter("sky",Vector3(Color(sc.look.fog).r,Color(sc.look.fog).g,Color(sc.look.fog).b)*1.1);w.set_shader_parameter("rain",1.0 if sc.get("weather","")=="drizzle" else 0.0);return w
	var m:=ShaderMaterial.new();var n:String=d.map;m.set_shader_parameter("hmap",hmap);_kind(m,{"wattle":1,"bag":2,"plank":3,"iron":4}.get(kind,0))
	if kind=="wattle": n="bark_brown_02"
	m.set_shader_parameter("tint",Vector3(d.c[0],d.c[1],d.c[2]));m.set_shader_parameter("flat_tex",n=="");m.set_shader_parameter("metal",d.m);m.set_shader_parameter("wet",clampf(sc.ground.wet,0,.8));m.set_shader_parameter("snow",sc.ground.snow*1.6 if kind!="duck" else 0.0);var mc:=Color(sc.ground.mud).srgb_to_linear();m.set_shader_parameter("mud",Vector3(mc.r,mc.g,mc.b)*.55);m.set_shader_parameter("dirt",.55 if kind=="duck" else .34);m.set_shader_parameter("rep",Vector2.ONE*d.rep)
	if kind=="wattle": m.set_shader_parameter("tint",Vector3(1.05,.92,.74));m.set_shader_parameter("dirt",.30)
	if n=="" and d.m>.4: n="rust_coarse_01";m.set_shader_parameter("flat_tex",false);m.set_shader_parameter("tint",Vector3(1.15,1.05,1.0));m.set_shader_parameter("sat",.55);m.set_shader_parameter("rep",Vector2(.7,.9))
	if n!="": m.set_shader_parameter("td",_t(n+"_d"));m.set_shader_parameter("tn",_t(n+"_n"));m.set_shader_parameter("tm",_t(n+"_m"))
	return m
func _multi(mesh:Mesh,mat:Material,buf:PackedFloat32Array,n:int,o:Dictionary)->MultiMesh:
	if n>40 and o.dyn:
		var by:={}
		for k in n:
			var c:=Vector2i(floori(buf[k*12+3]/34.0),floori(buf[k*12+11]/34.0))
			if not by.has(c): by[c]=PackedFloat32Array()
			by[c].append_array(buf.slice(k*12,k*12+12))
		if by.size()>1:
			var r:MultiMesh
			for c in by: r=_multi1(mesh,mat,by[c],by[c].size()/12,o)
			return r
	return _multi1(mesh,mat,buf,n,o)
func _multi1(mesh:Mesh,mat:Material,buf:PackedFloat32Array,n:int,o:Dictionary)->MultiMesh:
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=n;mm.buffer=buf;var i:=MultiMeshInstance3D.new();i.multimesh=mm;if mat: i.material_override=mat
	i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if o.cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if o.far>0 and o.far<150: i.visibility_range_end=o.far*Q.lod+48
	add_child(i)
	if o.dyn:
		var P:=PackedVector3Array();var bb:=AABB(Vector3(buf[3],buf[7],buf[11]),Vector3.ZERO)
		for k in n: var p:=Vector3(buf[k*12+3],buf[k*12+7],buf[k*12+11]);P.append(p);bb=bb.expand(p)
		dyn.append({"mm":mm,"p":P,"bb":bb,"k":o.k,"kind":o.kind,"settle":o.settle,"wr":mesh.get_aabb().size.x*.5 if mat is ShaderMaterial and (mat as ShaderMaterial).shader==shd("water",Q.i>1) else 0.0})
		if dyn[-1].wr>0:
			for k in n:
				pools.append([buf[k*12+3],buf[k*12+11],dyn[-1].wr*Vector3(buf[k*12],buf[k*12+4],buf[k*12+8]).length(),buf[k*12+7]])
	return mm
static func model_mesh(n:String)->Array: # [mesh, trasformata]
	var s:Node=load("res://models/%s.glb"%n).instantiate();var out:=[]
	for m:MeshInstance3D in s.find_children("*","MeshInstance3D",true,false):
		var t:=Transform3D();var q:Node=m;while q!=null and q is Node3D: t=q.transform*t;q=q.get_parent()
		out.append([m.mesh,t])
	s.free();return out
# albero abbattuto dalle granate: parte dal tronco semplice e ne tiene altezza, spessore e pendenza,
# poi aggiunge radici, corteccia gonfia, schegge di legno vivo sulla rottura e rami spezzati. UV2.x = legno nudo
func _snag(src:ArrayMesh)->ArrayMesh:
	var O:PackedVector3Array=src.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if O.size()<70: return src
	var V:=PackedVector3Array()
	var U:=PackedVector2Array()
	var B:=PackedVector2Array()
	var I:=PackedInt32Array()
	var C:=[]
	var R:=[]
	for j in 6:
		var c:=Vector3.ZERO
		for i in 9: c+=O[j*10+i]
		c/=9.0
		var r:=0.0
		for i in 9: r+=Vector2(O[j*10+i].x-c.x,O[j*10+i].z-c.z).length()
		C.append(c)
		R.append(r/9.0/(1.35 if j==0 else 1.0))
	var top:=1e9
	var jag:=0.0
	for i in 9:
		top=minf(top,O[60+i].y)
		jag=maxf(jag,O[60+i].y)
	var dir:Vector3=(C[5]-C[4]).normalized()
	C.append(C[5]+dir*(top-C[5].y))
	R.append(R[5]*.95)
	var h:float=C[6].y
	var ax:=func(y:float)->Array:
		var k:=0
		while k<5 and C[k+1].y<y: k+=1
		var t:=clampf((y-C[k].y)/maxf(.01,C[k+1].y-C[k].y),0,1.2)
		return [C[k].lerp(C[k+1],t),lerpf(R[k],R[k+1],t)]
	var n:=14
	var sd:=randf()*50.0
	var rn:=16
	for j in rn+1:
		var t:=float(j)/rn
		var y:=h*pow(t,1.35)
		var e:Array=ax.call(y)
		for i in n+1:
			var a:=(i%n)*TAU/n
			var w:=Vector3(cos(a),0,sin(a))
			var root:=exp(-y*2.6)*(.35+1.1*pow(.5+.5*cos(a*4.0+sd+sin(a)*1.3),2.0))
			var q:float=e[1]*(1.0+root+.13*noise.get_noise_3d(w.x*1.6+sd,y*.9,w.z*1.6)+.07*noise.get_noise_3d(w.x*5.0,y*3.0+sd,w.z*5.0))
			V.append(e[0]+w*q+Vector3(0,.16*noise.get_noise_2d(a*3.0,sd)*t,0))
			U.append(Vector2(float(i)/n*1.4,y*.55))
			B.append(Vector2(0.0,y))
	for j in rn: for i in n:
		var o:=j*(n+1)+i
		I.append_array([o,o+1,o+n+1,o+1,o+n+2,o+n+1])
	var spike:=func(b:Vector3,d:Vector3,l:float,wd:float,bare:float)->void:
		var x:=d.cross(Vector3(.3,.2,.9)).normalized()*wd
		var z:=d.cross(x).normalized()*wd*.6
		var o:=V.size()
		for q in 4:
			var u:=float(q)*.25*TAU
			V.append(b+x*cos(u)+z*sin(u))
			U.append(Vector2(q*.12,b.y*.55))
			B.append(Vector2(bare*.7,b.y))
		for q in 4:
			var u:=float(q)*.25*TAU
			V.append(b+d*l*.55+(x*cos(u)+z*sin(u))*.62)
			U.append(Vector2(q*.12,b.y*.55+l*.3))
			B.append(Vector2(bare,b.y+l*.5))
		V.append(b+d*l)
		U.append(Vector2(.2,b.y*.55+l*.55))
		B.append(Vector2(bare,b.y+l))
		for q in 4:
			var q1:=(q+1)%4
			I.append_array([o+q,o+4+q,o+q1,o+q1,o+4+q,o+4+q1,o+4+q,o+8,o+4+q1])
	# rottura: corona di schegge, alta da un lato
	var hi:=randf()*TAU
	var e6:Array=ax.call(h)
	for k in 30:
		var a:=randf()*TAU
		var rr:float=sqrt(randf())
		var p:Vector3=e6[0]+Vector3(cos(a),0,sin(a))*e6[1]*rr*.92-dir*.22
		var tall:float=pow(.5+.5*cos(a-hi),1.6)*rr
		spike.call(p,(dir+Vector3(cos(a),0,sin(a))*rnd(-.02,.14)).normalized(),.26+(jag-top+.28)*(.18+.9*tall)*rnd(.5,1.0),rnd(.014,.040)*(1.0+e6[1]*2.0),1.0 if rr<.86 else .35)
	# rami: tronconi curvi, metà finiscono spezzati, con rametti
	var bn:int=(O.size()-70)/34
	var limb:=func(b:Vector3,d:Vector3,l:float,r0:float,segs:int)->Array:
		var o:=V.size()
		var p:=b
		var pts:=[]
		for q in segs+1:
			var t:=float(q)/segs
			var x:=d.cross(Vector3(.21,.35,.9)).normalized()
			var z:=d.cross(x).normalized()
			var r:float=r0*(1.0-.72*t)*(1.35 if q==0 else 1.0)
			for i in 6:
				var u:=i*TAU/5
				V.append(p+(x*cos(u)+z*sin(u))*r)
				U.append(Vector2(i*.12,t*l*.55))
				B.append(Vector2(0,b.y))
			pts.append([p,d,r])
			d=(d+rv3(.26)+Vector3(0,.07,0)).normalized()
			p+=d*l/segs
		for q in segs: for i in 5:
			var k:=o+q*6+i
			I.append_array([k,k+6,k+1,k+1,k+6,k+7])
		return pts
	for b in bn:
		var o:=70+b*34
		var lo:=Vector3.ZERO
		var tip:=Vector3.ZERO
		for i in 6:
			tip+=O[o+i]
			lo+=O[o+6+i]
		tip/=6.0
		lo/=6.0
		if tip.y<lo.y-.4: continue
		var d:=(tip-lo).normalized()
		# i rami salgono e si accorciano verso la cima
		d=(d*.8+Vector3(rnd(-.3,.3),rnd(.25,1.1),rnd(-.3,.3))).normalized()
		var l:=lo.distance_to(tip)*lerpf(1.0,.45,clampf(lo.y/h,0,1))
		var P:Array=limb.call(lo,d,l,rnd(.030,.052),5)
		for c in 3:
			spike.call(P[5][0]-P[5][1]*.03,(P[5][1]+rv3(.2)).normalized(),rnd(.08,.24),rnd(.006,.012),1.0)
		for c in int(rnd(1,4)):
			var q:Array=P[randi_range(1,4)]
			limb.call(q[0],(q[1]+rv3(1.1)).normalized(),l*rnd(.18,.5),q[2]*.5,3)
	# monconi corti lungo il fusto
	for b in int(rnd(4,10)):
		var e:Array=ax.call(h*rnd(.25,.95))
		var a:=randf()*TAU
		var w:=Vector3(cos(a),0,sin(a))
		limb.call(e[0]+w*e[1]*.7,(w+Vector3(0,rnd(-.2,.9),0)).normalized(),rnd(.12,.45),rnd(.012,.028),2)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in V.size():
		st.set_uv(U[i])
		st.set_uv2(B[i])
		st.add_vertex(V[i])
	for i in I: st.add_index(i)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()
# albero lontano: fusto che si piega e si assottiglia, rami che salgono e si biforcano, cima spezzata
func _fartree(src:ArrayMesh)->ArrayMesh:
	var bb:=src.get_aabb()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c:=[0]
	var limb:=func(b:Vector3,d:Vector3,l:float,r0:float,r1:float,n:int,sides:int,bend:float)->Array:
		var o:int=c[0]
		var p:=b
		var L:=[]
		for j in n+1:
			var t:=float(j)/n
			var x:=d.cross(Vector3(.21,.35,.9)).normalized()
			var z:=d.cross(x).normalized()
			for i in sides+1:
				var u:=i*TAU/sides
				st.set_normal(x*cos(u)+z*sin(u))
				st.set_uv(Vector2(float(i)/sides,t*l*.5))
				st.add_vertex(p+(x*cos(u)+z*sin(u))*lerpf(r0,r1,t))
			L.append([p,d])
			d=(d+rv3(bend)).normalized()
			p+=d*l/n
		for j in n: for i in sides:
			var k:=o+j*(sides+1)+i
			for q in [k,k+sides+1,k+1,k+1,k+sides+1,k+sides+2]: st.add_index(q)
		c[0]=o+(n+1)*(sides+1)
		return L
	var h:=bb.end.y*rnd(.78,1.0)
	var r:float=maxf(.10,h*.017)
	var T:Array=limb.call(Vector3(0,bb.position.y,0),Vector3(rnd(-.06,.06),1,rnd(-.06,.06)).normalized(),h-bb.position.y,r*1.25,r*.35,6,5,.07)
	for b in 9:
		var q:Array=T[randi_range(2,5)]
		var a:=randf()*TAU
		var l:=h*rnd(.10,.30)
		var B:Array=limb.call(q[0]+q[1]*rnd(0,h*.12),Vector3(cos(a),rnd(.45,1.5),sin(a)).normalized(),l,r*rnd(.28,.45),r*.08,3,3,.22)
		for e in 2:
			var w:Array=B[randi_range(1,2)]
			limb.call(w[0],(w[1]+rv3(.7)+Vector3(0,.3,0)).normalized(),l*rnd(.3,.6),r*.16,r*.05,2,3,.2)
	return st.commit()
# graticcio: diciannove rami tondi intrecciati a tre paletti, punte tagliate e mozziconi
func _wattle()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c:=[0]
	var rod:=func(pts:PackedVector3Array,r0:float,r1:float,id:float,sides:int)->void:
		var m:=pts.size()
		var o:int=c[0]
		for j in m:
			var d:=(pts[mini(j+1,m-1)]-pts[maxi(j-1,0)]).normalized()
			var a:=d.cross(Vector3(.13,.31,.94) if absf(d.z)<.8 else Vector3.UP).normalized()
			var b:=d.cross(a)
			var r:=lerpf(r0,r1,float(j)/(m-1))*(1.0+.22*noise.get_noise_2d(id*9.0,j*2.3))
			for i in sides+1:
				var u:=(i%sides)*TAU/sides
				st.set_uv(Vector2(float(i)/sides*.32,pts[j].distance_to(pts[0])*.75))
				st.set_uv2(Vector2(id,0))
				st.set_normal(a*cos(u)+b*sin(u))
				st.add_vertex(pts[j]+(a*cos(u)+b*sin(u))*r)
		for j in m-1: for i in sides:
			var k:=o+j*(sides+1)+i
			for q in [k,k+sides+1,k+1,k+1,k+sides+1,k+sides+2]: st.add_index(q)
		o+=m*(sides+1)
		# tagli obliqui alle due estremita'
		for e in 2:
			var j:=0 if e==0 else m-1
			var d:=(pts[1]-pts[0]).normalized()*-1.0 if e==0 else (pts[m-1]-pts[m-2]).normalized()
			var a:=d.cross(Vector3(.13,.31,.94) if absf(d.z)<.8 else Vector3.UP).normalized()
			var b:=d.cross(a)
			var r:=(r0 if e==0 else r1)*1.08
			for i in sides+1:
				var u:=(i%sides)*TAU/sides
				var p:=pts[j]+(a*cos(u)+b*sin(u))*r+d*r*.6*cos(u)
				if i==sides: p=pts[j]
				st.set_uv(Vector2(cos(u)*.05,sin(u)*.05))
				st.set_uv2(Vector2(id,1))
				st.set_normal(d)
				st.add_vertex(p)
			for i in sides:
				for q in [o+sides,o+(i+1)%sides,o+i]: st.add_index(q)
			o+=sides+1
		c[0]=o
	for i in 19:
		var P:=PackedVector3Array()
		var l:=-rnd(.545,.625)
		var r2:=rnd(.545,.625)
		var y:=-.67+i*.074+(((i*7)%3)-1)*.007
		for k in 9:
			var x:=lerpf(l,r2,k/8.0)
			P.append(Vector3(x,y+rnd(-.006,.006),.030*sin(x*8.27+(i%2)*PI)))
		var a:=.031+.0045*((i*5)%3)
		var fl:=i%2==0
		rod.call(P,a*(1.14 if fl else .80),a*(.80 if fl else 1.14),float(i),6)
		if randf()<.35:
			var q:=P[randi_range(1,7)]
			var d:=Vector3(rnd(-.5,.5),rnd(-.2,.6),.9 if randf()<.8 else -.9).normalized()
			rod.call(PackedVector3Array([q,q+d*.05,q+d*rnd(.07,.11)]),.012,.008,float(i),5)
	for k in 3:
		var x:float=[-.38,0,.38][k]
		rod.call(PackedVector3Array([Vector3(x,-.73,0),Vector3(x+rnd(-.01,.01),0,0),Vector3(x+rnd(-.015,.015),rnd(.74,.82),0)]),.029,.024,30.0+k,7)
	st.generate_tangents()
	return st.commit()
static func rv3(k:float)->Vector3: return Vector3(randf()-.5,randf()-.5,randf()-.5)*2.0*k
func _props()->void:
	var bag:Mesh=model_mesh("sandbag")[0][0];var mk:={}
	for i in J.inst:
		var kind:String=i.kind;var key:="%d/%s/%s"%[i.g,i.mat.map,kind]
		# alberi oltre il campo: sei forme diverse invece di una
		var far_t:bool=kind=="" and i.mat.map=="" and not i.dyn and int(J.geo[i.g].p[1])==32*12 and Q.i>1
		if far_t: key+=str(randi()%6)
		if not mk.has(key):
			var me:Mesh=_geo(i.g);var ma:=_mat(i.mat,kind)
			if kind=="bag": me=_plump(bag);var bm:StandardMaterial3D=bag.surface_get_material(0);ma.set_shader_parameter("flat_tex",false);ma.set_shader_parameter("td",bm.albedo_texture);ma.set_shader_parameter("tn",bm.normal_texture);ma.set_shader_parameter("tm",_t("hessian_230_m"));ma.set_shader_parameter("rep",Vector2.ONE);ma.set_shader_parameter("slide",0.0);ma.set_shader_parameter("tint",Vector3(1.15,1.05,.84) if sc.ground.chalk>.5 else Vector3(.92,.84,.66))
			if kind=="" and i.mat.map=="bark_brown_02" and Q.i>1 and _slice(J.geo[i.g].p).size()>=70*12:
				me=_snag(me)
				_kind(ma,5)
			if kind=="" and Q.i>1 and far_t: me=_fartree(me)
			if kind=="wattle" and Q.i>1:
				if meshes.has("wattle"): me=meshes["wattle"]
				else: me=_wattle()
				_kind(ma,6)
			mk[key]=[me,ma];if kind!="": meshes[kind]=me;mats_kind[kind]=ma
		_multi(mk[key][0],mk[key][1],_slice(i.x).to_float32_array(),i.n,i)
	for m in J.models:
		if m.m=="ammo_box" or m.m=="hatchet" or true:
			var b:=_slice(m.x).to_float32_array()
			# niente radici o tronchi dentro gli ambienti
			if String(m.m).begins_with("root") or String(m.m).begins_with("tree") or String(m.m).begins_with("dead"):
				for q in m.n:
					if roofed(b[q*12+3],b[q*12+11]): b[q*12+7]=-99.0
			for e in model_mesh(m.m):
				var mm:=_multi(e[0],null,b,m.n,{"cast":true,"far":120,"dyn":true,"k":1.0,"kind":"","settle":0})
				if not e[1].is_equal_approx(Transform3D()): for k in m.n: mm.set_instance_transform(k,mm.get_instance_transform(k)*e[1])
	for m in J.get("mounds",[]): var i:=MeshInstance3D.new();i.mesh=_geo(m.g);i.material_override=_mat(m.mat,"");i.position=Vector3(m.p[0],m.p[1],m.p[2]);add_child(i)
	var wm:=_mat({"map":"weathered_planks","c":[1.6,1.4,1.1],"r":1,"m":0,"rep":1},"")
	for s in J.signs:
		var i:=MeshInstance3D.new();var b:=BoxMesh.new();b.size=Vector3(.95,.21,.03);i.mesh=b;i.material_override=wm;i.position=Vector3(s.x,s.y,s.z);i.rotation=Vector3(0,s.r,rnd(-.04,.04));add_child(i)
		var l:=Label3D.new();l.text=s.t;l.font_size=60;l.pixel_size=.0017;l.outline_size=0;l.modulate=Color(.05,.035,.02);l.shaded=true;l.position.z=.017;l.width=520;i.add_child(l)
	# oggetti in piu' lungo le trincee: vita quotidiana fra un assalto e l'altro
	var put:=func(n:String,c:int,sc2:float,ks:Array,off:float):
		var es:=model_mesh(n);var tf:Array[Transform3D]=[]
		for i in c:
			var q:Vector3=nodes[randi()%nodes.size()];if not int(q.y) in ks: continue
			var a:=randf()*6.28;var p:=Vector3(q.x+cos(a)*off,0,q.z+sin(a)*off);if h(p.x,p.z)>h(q.x,q.z)+.25: continue
			p.y=h(p.x,p.z);tf.append(Transform3D(Basis(Vector3.UP,randf()*6.28).scaled(Vector3.ONE*sc2),p))
		for e in es:
			if tf.is_empty(): continue
			var b:=PackedFloat32Array();for t in tf: var u:Transform3D=t*e[1];b.append_array([u.basis.x.x,u.basis.y.x,u.basis.z.x,u.origin.x,u.basis.x.y,u.basis.y.y,u.basis.z.y,u.origin.y,u.basis.x.z,u.basis.y.z,u.basis.z.z,u.origin.z])
			_multi(e[0],null,b,tf.size(),{"cast":true,"far":55,"dyn":true,"k":1.0,"kind":"","settle":0})
	for e in [["wine_bottles_01",60,1.0,[1,-1,2,-2,6],.6],["can_rusted",130,.8,[1,-1,2,-2,5,6],.6],["wooden_bucket_01",40,.75,[1,-1,2,-2],.65],["folding_wooden_stool",26,.8,[2,-2,6],.6],["shovel",50,1.6,[1,-1,2,-2,5],.62],["picke_dirty_01",26,.9,[1,-1,2,-2],.6],["rubber_boots",20,.8,[2,-2,6],.6],["old_military_crate",36,.7,[1,-1,2,-2],.62],["pouch",50,1.6,[1,-1,2,-2],.5],["street_rat",70,1.7,[1,-1,2,-2,5],.5],["corpse",9,.9,[2,-2],.25]]: put.call(e[0],e[1],e[2],e[3],e[4])
func _wire()->void:
	wmat=ShaderMaterial.new();wmat.shader=load("res://shaders/wire.gdshader");var V:=_slice(J.wire).to_float32_array();var by:={}
	for i in range(0,V.size(),6):
		var k:=Vector2i(floori(V[i]/25),floori(V[i+2]/25));if not by.has(k): by[k]=[PackedVector3Array(),PackedVector3Array(),PackedVector2Array(),PackedInt32Array()]
		var a:=Vector3(V[i],V[i+1],V[i+2]);var b:=Vector3(V[i+3],V[i+4],V[i+5]);var d:=(b-a).normalized();var q:Array=by[k];var o:int=q[0].size();q[0].append_array([a,a,b,b]);q[1].append_array([d,d,d,d]);q[2].append_array([Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]);q[3].append_array([o,o+1,o+2,o+1,o+3,o+2])
	for k in by: var a:=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=by[k][0];a[Mesh.ARRAY_NORMAL]=by[k][1];a[Mesh.ARRAY_TEX_UV]=by[k][2];a[Mesh.ARRAY_INDEX]=by[k][3];var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);var i:=MeshInstance3D.new();i.mesh=m;i.material_override=wmat;i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;i.visibility_range_end=130;add_child(i)
func _far()->void:
	var F:=_slice(J.far).to_float32_array();var P:=PackedVector3Array();var N:=PackedVector3Array();var U:=PackedVector2Array();var I:=PackedInt32Array()
	for j in 161: for i in 161:
		var x:=i*16.0-1280;var z:=j*16.0-1280;var ins:=absf(x)<96 and absf(z)<196;P.append(Vector3(x,F[j*161+i]-(9.0 if ins else 1.1),z));U.append(Vector2(x,z)*.09);var a:=F[j*161+maxi(0,i-1)]-F[j*161+mini(160,i+1)];var b:=F[maxi(0,j-1)*161+i]-F[mini(160,j+1)*161+i];N.append(Vector3(a,32,b).normalized())
	for j in 160: for i in 160: var a:=j*161+i;I.append_array([a,a+1,a+161,a+1,a+162,a+161])
	var a:=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=P;a[Mesh.ARRAY_NORMAL]=N;a[Mesh.ARRAY_TEX_UV]=U;a[Mesh.ARRAY_INDEX]=I;var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);var i:=MeshInstance3D.new();i.mesh=m;var g:Dictionary=sc.ground
	var s:=ShaderMaterial.new();s.shader=load("res://shaders/far.gdshader")
	var base:="burned_ground_01" if g.snow>.3 else "brown_mud_03"
	for e in [["ta",_t(base+"_d")],["ma",_t(base+"_m")],["tb",_t("snow_02_d" if g.snow>.3 else "sparse_grass_d")],["chalk",g.chalk],["grass",g.grass],["snow",g.snow],["wet",g.wet],["shell",.25 if g.chalk>.5 else 1.0]]: s.set_shader_parameter(e[0],e[1])
	i.material_override=s;i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(i)
# ciuffo: fili sottili e curvi, qualche filo secco spezzato, spighe; nb fili, ns tratti per filo, lw larghezza, sz ampiezza
func _tuft(nb:int,ns:int,lw:float,sz:float,ears:int)->ArrayMesh:
	var V:=PackedVector3Array()
	var N:=PackedVector3Array()
	var U:=PackedVector2Array()
	var U2:=PackedVector2Array()
	var I:=PackedInt32Array()
	for b in nb+ears:
		var ear:=b>=nb
		var a:=randf()*TAU
		var q:=Vector3(rnd(-.18,.18)*sz,0,rnd(-.18,.18)*sz)
		var y:float=(.08+pow(randf(),2)*.30)*(1.0 if sz<1.5 else 1.3) if not ear else rnd(.34,.46)
		var wd:float=rnd(.6,1.25)*lw if not ear else .0016
		var l:float=rnd(.03,.16)*(1.0 if not ear else .45)
		var brk:=.55 if not ear and randf()<.16 else 9.0 # filo piegato a meta'
		var c:=cos(a)
		var sn:=sin(a)
		var o:=V.size()
		var id:=randf()
		var kind:=2.0 if ear else 0.0
		for k in ns+1:
			var t:=float(k)/ns
			var h:=y*t
			var out:=l*t*t
			if t>brk:
				h=y*(brk-(t-brk)*.7)
				out=l*brk*brk+(t-brk)*y*.8
			var p:=q+Vector3(sn*out,h,c*out)
			var ww:float=wd*(1.0-pow(t,1.7)*.92)
			if ear and t>.7: ww=.0065 if k<ns else .001
			var side:=Vector3(c,0,-sn)*ww
			var nn:=Vector3(sn,.35,c).normalized()
			if k==ns:
				V.append(p)
				N.append(nn)
				U.append(Vector2(t,kind))
				U2.append(Vector2(id,0))
			else:
				for e in [-1.0,1.0]:
					V.append(p+side*e)
					N.append((nn+Vector3(c,0,-sn)*e*.5).normalized())
					U.append(Vector2(t,kind))
					U2.append(Vector2(id,0))
				if k<ns-1: I.append_array([o+k*2,o+k*2+1,o+k*2+2,o+k*2+1,o+k*2+3,o+k*2+2])
				else: I.append_array([o+k*2,o+k*2+1,o+k*2+2])
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=V;a[Mesh.ARRAY_NORMAL]=N;a[Mesh.ARRAY_TEX_UV]=U;a[Mesh.ARRAY_TEX_UV2]=U2;a[Mesh.ARRAY_INDEX]=I
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m
func _poppy()->ArrayMesh:
	var V:=PackedVector3Array()
	var N:=PackedVector3Array()
	var U:=PackedVector2Array()
	var U2:=PackedVector2Array()
	var I:=PackedInt32Array()
	for f in 3:
		var x:=rnd(-.15,.15)
		var z:=rnd(-.15,.15)
		var y:=rnd(.25,.45)
		var o:=V.size()
		V.append_array([Vector3(x-.004,0,z),Vector3(x+.004,0,z),Vector3(x,y,z)])
		U.append_array([Vector2(0,0),Vector2(0,0),Vector2(1,0)])
		I.append_array([o,o+1,o+2])
		# corolla a coppa: quattro petali larghi, sovrapposti, con l'orlo ondulato
		for k in 4:
			var a:=k*TAU/4+f
			var q:=V.size()
			V.append(Vector3(x,y-.004,z))
			U.append(Vector2(0,1))
			for e in 4:
				var b:=a+(e-1.5)*.62
				var r:=.021+.003*(e%2)
				V.append(Vector3(x+cos(b)*r,y+.030+.007*(e%2)+.005*(k%2),z+sin(b)*r))
				U.append(Vector2(1,1))
			I.append_array([q,q+1,q+2,q,q+2,q+3,q,q+3,q+4])
	for i in V.size():
		N.append(Vector3.UP)
		U2.append(Vector2.ZERO)
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=V;a[Mesh.ARRAY_NORMAL]=N;a[Mesh.ARRAY_TEX_UV]=U;a[Mesh.ARRAY_TEX_UV2]=U2;a[Mesh.ARRAY_INDEX]=I
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m
var carpets:Array[Carpet]=[]
func _carpet(g:ShaderMaterial,ms:Array,count:int,S:float,n:int,lodd:Array)->void:
	g.set_shader_parameter("S",S)
	gmat.append(g)
	var c:=Carpet.new()
	add_child(c)
	c.setup(self,g,ms,count,S,n,lodd)
	carpets.append(c)
func _gmat(sh:String,ps:Array)->ShaderMaterial:
	var g:=ShaderMaterial.new()
	g.shader=load("res://shaders/%s.gdshader"%sh)
	for e in [["hmap",hmap],["splat",vp.get_texture()],["grass",sc.ground.grass]]+ps: g.set_shader_parameter(e[0],e[1])
	return g
func _grass()->void:
	var hi:bool=Q.i>1
	if hi: _carpet(_gmat("grass",[]),[_tuft(22,4,.0056,1.0,3),_tuft(12,2,.0084,1.0,2),_tuft(9,1,.0125,1.0,0)],int(Q.grass*1.3),46.0,8,[7.5,14.0])
	else: _carpet(_gmat("grass",[]),[_tuft(11,2,.0080,1.0,2),_tuft(8,1,.0135,1.0,0)],int(Q.grass),46.0,8,[11.0])
	# strato largo: comincia dove quello fitto si dirada
	_carpet(_gmat("grass",[["inner",9.0]]),[_tuft(9,2,.021,1.9,1),_tuft(9,1,.036,2.1,0)],int(Q.grass*.8),120.0,14,[26.0])
	if sc.ground.poppy: _carpet(_gmat("grass",[["poppy",true]]),[_poppy()],int(Q.grass/9),46.0,6,[])
# sacco pieno: piu' alto e panciuto del modello, con il fondo piatto
func _plump(b:Mesh)->ArrayMesh:
	var a:=b.surface_get_arrays(0)
	var V:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	for i in V.size():
		var p:=V[i]
		p.x*=1.03;p.z*=1.10
		p.y=p.y*(1.42 if p.y>0 else 1.12)
		V[i]=p
	a[Mesh.ARRAY_VERTEX]=V
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m
# il rilievo disegnato arretra dietro i rivestimenti: senza, i triangoli del terreno bucano assi e lamiere
var V:PackedFloat32Array
func _hv(a:int,n:int)->PackedFloat32Array:
	var o:=H.slice(a,a+n)
	for i in n: o[i]+=V[a+i]
	return o
func _unreveal(x:float,z:float,R:float)->void:
	for j in range(maxi(0,floori((z-R+200)*4)),mini(GZ-1,ceili((z+R+200)*4))+1):
		for i in range(maxi(0,floori((x-R+100)*4)),mini(GX-1,ceili((x+R+100)*4))+1):
			if Vector2(i*CELL-100-x,j*CELL-200-z).length()<R: V[j*GX+i]=0.0
func _revet()->void:
	V.resize(GX*GZ)
	var seen:={}
	var back:={"plank":[],"wattle":[],"iron":[]}
	for m in dyn:
		if not back.has(m.kind): continue
		var hw:float={"plank":.31,"wattle":.58,"iron":.57}[m.kind]
		for i in m.p.size():
			var t:Transform3D=m.mm.get_instance_transform(i)
			var c:=t.origin
			var n:=t.basis.z.normalized()
			if absf(n.y)>.5: continue
			n.y=0;n=n.normalized()
			var a:=h(c.x+n.x*.5,c.z+n.z*.5)
			var b:=h(c.x-n.x*.5,c.z-n.z*.5)
			if absf(a-b)<.35: continue
			if a>b: n=-n
			var u:=Vector3(n.z,0,-n.x)
			var B:=Basis(u*t.basis.get_scale().x,Vector3(0,t.basis.get_scale().y,0),n)
			back[m.kind].append(Transform3D(B,c))
			var k:=Vector3i(roundi(c.x*8),0,roundi(c.z*8))
			if seen.has(k): continue
			seen[k]=true
			var f:=minf(a,b)-.03
			for j in range(floori((c.z-.75+200)*4),ceili((c.z+.75+200)*4)+1):
				for q in range(floori((c.x-.75+100)*4),ceili((c.x+.75+100)*4)+1):
					var d:=Vector3(q*CELL-100-c.x,0,j*CELL-200-c.z)
					var s:=d.dot(n)
					if s<-.27 or s>.36 or absf(d.dot(u))>hw+.10: continue
					var o:=clampi(j,0,GZ-1)*GX+clampi(q,0,GX-1)
					if H[o]>f: V[o]=minf(V[o],f-H[o])
	img=Image.create_from_data(GX,GZ,false,Image.FORMAT_RF,_hv(0,GX*GZ).to_byte_array())
	hmap.update(img)
	# terra di riporto dietro ai pannelli: faccia, cima e fianchi
	var mt:=StandardMaterial3D.new()
	mt.uv1_triplanar=true;mt.uv1_world_triplanar=true;mt.uv1_scale=Vector3.ONE*.5
	mt.albedo_texture=_t("excavated_soil_wall_d");mt.normal_enabled=true;mt.normal_texture=_t("excavated_soil_wall_n")
	mt.albedo_color=Color(.50,.45,.38).lerp(Color(.80,.76,.66),sc.ground.chalk*.7);mt.roughness=.95;mt.cull_mode=BaseMaterial3D.CULL_DISABLED
	for k in back:
		var hw:float={"plank":.32,"wattle":.58,"iron":.57}[k]
		var y0:float={"plank":-.115,"wattle":-.8,"iron":-.8}[k]
		var y1:float={"plank":.10,"wattle":.66,"iron":.62}[k]
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var Z:=-.045 if k!="wattle" else -.075
		var Y:=-.40
		for q in [[Vector3(-hw,y0,Z),Vector3(hw,y0,Z),Vector3(hw,y1,Z),Vector3(-hw,y1,Z),Vector3(0,0,1)],[Vector3(-hw,y1,Z),Vector3(hw,y1,Z),Vector3(hw,y1-.02,Y),Vector3(-hw,y1-.02,Y),Vector3(0,1,0)]]:
			for i in [0,2,1,0,3,2]:
				st.set_normal(q[4]);st.add_vertex(q[i])
		var me:=st.commit()
		for l in _cells(back[k]):
			var b:=PackedFloat32Array()
			for t in l: b.append_array(_row(t))
			_multi(me,mt,b,l.size(),{"cast":false,"far":70,"dyn":true,"k":.8,"kind":"","settle":0})
# zolle e sassi veri attorno alla camera
func _clods()->void:
	var n:=int(Q.grass*.20)
	if n<800: return
	var sm:=SphereMesh.new()
	sm.radius=1.0;sm.height=2.0;sm.radial_segments=7;sm.rings=4
	var a:=sm.get_mesh_arrays()
	var P:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	for i in P.size(): P[i]*=1.0+.55*noise.get_noise_3dv(P[i]*1.7)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in a[Mesh.ARRAY_INDEX]: st.add_vertex(P[i])
	st.generate_normals()
	_carpet(_gmat("clod",[["td",_t("brown_mud_rocks_01_d")],["tn",_t("brown_mud_rocks_01_n")],["chalk",sc.ground.chalk],["snow",sc.ground.snow],["wet",sc.ground.wet]]),[st.commit()],n,36.0,6,[])
func update(cam:Vector3)->void:
	if dirty: hmap.update(img);dirty=false
	for g in gmat: g.set_shader_parameter("cam",Vector2(cam.x,cam.z))
	for c in carpets: c.update(Vector2(cam.x,cam.z))
	if not stq.is_empty():
		var k:float=vp.size.y/D;var n:=mini(stq.size(),2500);var l:=stq.slice(0,n);for s in l: if s.size()<9: s.append(k)
		stq=stq.slice(n);painter.q=l;painter.queue_redraw();vp.render_target_update_mode=SubViewport.UPDATE_ONCE

# --- volumi solidi (bunker): fermano proiettili, vista e movimento
var blocks:Array=[] # {"bb":AABB,"p":[AABB],...}
var bunk:Array=[]
var bars:Array=[]
var inter:Array=[]
var hitn=null
func box_ray(a:Vector3,b:Vector3):
	var best=null
	var bd:=1e18
	for g in blocks:
		if g.bb.intersects_segment(a,b)==null and not g.bb.has_point(a):
			continue
		for q:AABB in g.p:
			var r=q.intersects_segment(a,b)
			if r!=null:
				var d:float=a.distance_squared_to(r)
				if d<bd:
					bd=d
					best=r
					var c:Vector3=(r-q.get_center())/(q.size*.5)
					var n:=c.abs()
					hitn=Vector3(signf(c.x),0,0) if n.x>n.y and n.x>n.z else (Vector3(0,signf(c.y),0) if n.y>n.z else Vector3(0,0,signf(c.z)))
	return best
func solid(x:float,z:float,y:float,hh:=1.7)->bool:
	for g in blocks:
		if x<g.bb.position.x-.3 or x>g.bb.end.x+.3 or z<g.bb.position.z-.3 or z>g.bb.end.z+.3:
			continue
		for q:AABB in g.p:
			if x>q.position.x-.22 and x<q.end.x+.22 and z>q.position.z-.22 and z<q.end.z+.22 and y+hh>q.position.y and y+.35<q.end.y:
				return true
	return false
# --- usura delle trincee: ogni granata indebolisce un tratto, i colpi piu' pesanti lo fanno franare subito
var worn:={}
func wear(x:float,z:float,p:float)->bool:
	if in_trench(x,z)==0 and in_trench(x,z+1.0)==0 and in_trench(x,z-1.0)==0 and in_trench(x+1.0,z)==0 and in_trench(x-1.0,z)==0:
		return false
	for r in roofs:
		if r.has("bk") and absf(x-r.x)<2.6 and absf(z-r.z)<3.0:
			return false
	var k:=Vector2i(floori(x/4),floori(z/4))
	worn[k]=worn.get(k,0.0)+p*rnd(.7,1.3)
	if worn[k]<1.75:
		return false
	worn[k]=0.0
	return true
func collapse(x:float,z:float,R:float)->void:
	if absf(x)>95 or absf(z)>195:
		return
	# quota dei bordi, presa fuori dallo scavo
	var rim:=0.0
	var n:=0
	for i in 16:
		var a:=i*TAU/16
		var q:=Vector2(x+cos(a)*(R+1.4),z+sin(a)*(R+1.4))
		if in_trench(q.x,q.y)==0:
			rim+=h(q.x,q.y)
			n+=1
	rim=rim/n if n>0 else h(x,z)+1.4
	var E:=R*1.5
	var i0:=maxi(0,floori((x-E+100)*4))
	var i1:=mini(GX-1,ceili((x+E+100)*4))
	var j0:=maxi(0,floori((z-E+200)*4))
	var j1:=mini(GZ-1,ceili((z+E+200)*4))
	for j in range(j0,j1+1):
		for i in range(i0,i1+1):
			var px:=i*CELL-100.0
			var pz:=j*CELL-200.0
			var l:=Vector2(px-x,pz-z).length()/E*(1.0+.22*noise.get_noise_2d(px*1.3,pz*1.3))
			if l>=1.0:
				continue
			var k:=smoothstep(1.0,.35,l)
			var o:=j*GX+i
			var g:=noise.get_noise_2d(px*2.6,pz*2.6)*.16
			if mask[o]>0 or H[o]<rim-.5:
				# la terra scivola sul fondo: resta un cumulo che si puo' scalare
				H[o]=maxf(H[o],lerpf(H[o],rim-.72+g,k*.86))
			else:
				H[o]=lerpf(H[o],rim-.42+g,k*.8)
			H0[o]=H[o]
	_unreveal(x,z,E)
	for j in range(j0,j1+1):
		var a:=j*GX+i0
		img.blit_rect(Image.create_from_data(i1-i0+1,1,false,Image.FORMAT_RF,_hv(a,i1-i0+1).to_byte_array()),Rect2i(0,0,i1-i0+1,1),Vector2i(i0,j))
	_retile(x,z,R)
	stain(x,z,R*1.7,.85,0,.2)
	stain(x,z,R*1.2,.7,0,.15)
	_sweep(x,z,R*.95)
	_sweep(x,z,R*.95)
	# rottami di legno e zolle che affiorano dalla frana
	var tf:Array=[]
	for i in 9:
		var a:=randf()*TAU
		var d:=R*sqrt(randf())
		var p:=Vector3(x+cos(a)*d,0,z+sin(a)*d)
		p.y=h(p.x,p.z)+.02
		tf.append(Transform3D(Basis.from_euler(Vector3(rnd(-.5,.5),randf()*TAU,rnd(-.4,.4))).scaled(Vector3.ONE*rnd(.8,1.5)),p))
	if meshes.has("plank"):
		for t in tf.slice(0,6):
			var m:=MeshInstance3D.new()
			m.mesh=meshes["plank"]
			m.material_override=mats_kind["plank"]
			m.transform=t
			m.visibility_range_end=70
			add_child(m)
	dug=dug.filter(func(q):return Vector2(q[0]-x,q[1]-z).length()>R+.8)
	inter=inter.filter(func(q):return q.t=="deposito" or Vector2(q.x-x,q.z-z).length()>R+.8)
	lamps=lamps.filter(func(q):return Vector2(q.x-x,q.z-z).length()>R+1.0)
	for i in range(roofs.size()-1,-1,-1):
		if not roofs[i].has("bk") and Vector2(roofs[i].x-x,roofs[i].z-z).length()<R:
			roofs.remove_at(i)
# danni visibili sul riparo prima del crollo
func crack(q:Dictionary,p:Vector3)->void:
	var c:Vector3=q.bb.get_center()
	for e in q.nodes:
		if randf()<.5:
			var t:Transform3D=e.node.transform
			e.node.transform=Transform3D(t.basis*Basis.from_euler(Vector3(rnd(-.02,.02),rnd(-.02,.02),rnd(-.025,.025))),t.origin+Vector3(rnd(-.03,.03),rnd(-.05,.0),rnd(-.03,.03)))
	_sweep(p.x,p.z,1.4)
	if is_instance_valid(q.mound):
		q.mound.position.y-=.05
	stain(c.x,c.z+2.6,1.6,.8,0,.3)
# toglie il riparo dal mondo e restituisce i pezzi da far cadere
func break_block(q:Dictionary)->Array:
	blocks.erase(q)
	bunk.erase(q.x)
	for i in range(roofs.size()-1,-1,-1):
		if roofs[i].has("bk") and is_equal_approx(roofs[i].x,q.x) and absf(roofs[i].z-q.bb.get_center().z)<3:
			roofs.remove_at(i)
	if is_instance_valid(q.mound):
		q.mound.queue_free()
	_sweep(q.bb.get_center().x,q.bb.get_center().z,2.4)
	lamps=lamps.filter(func(l):return Vector2(l.x-q.x,l.z-q.bb.get_center().z).length()>3.2)
	var out:=[]
	for e in q.nodes:
		out.append({"node":e.node,"size":e.size,"tf":Transform3D(e.node.global_transform.basis.orthonormalized(),e.node.global_position)})
	return out
# --- barricate: sacchi di traverso nella trincea, da scavalcare o aggirare
func _bars()->void:
	var rg:=RandomNumberGenerator.new()
	rg.seed=41
	for k in [-1,-2,-3,5]:
		if k!=5 and not tr.has(k):
			continue
		var want:int={-1:4,-2:3,-3:3,5:3}[k]
		for i in 160:
			if want<=0:
				break
			var a:=rg.randi_range(3,nodes.size()-4)
			var q:=nodes[a]
			var q2:=nodes[a+1]
			if int(q.y)!=k or int(q2.y)!=k or q.z>-20 or absf(q.x)>58:
				continue
			var u:=Vector2(q2.x-q.x,q2.z-q.z).normalized()
			if k!=5 and absf(u.y)>.25:
				continue
			var bad:=false
			for b in bars:
				if Vector2(b.x-q.x,b.z-q.z).length()<17:
					bad=true
			for m in mgx.get(k,[]):
				if absf(m-q.x)<6 and k!=5:
					bad=true
			for r in rooms:
				if absf(r.x-q.x)<3.4 and absf(r.z-q.z)<7:
					bad=true
			for j in nodes.size():
				if int(nodes[j].y)!=k and Vector2(nodes[j].x-q.x,nodes[j].z-q.z).length()<2.6:
					bad=true
					break
			if bad:
				continue
			want-=1
			var fy:=h(q.x,q.z)
			for b in range(-7,8):
				for c in range(-7,8):
					var gi:=roundi((q.x+100)*4)+b
					var gj:=roundi((q.z+200)*4)+c
					var dx:=gi*CELL-100-q.x
					var dz:=gj*CELL-200-q.z
					if absf(dx*u.x+dz*u.y)<.34 and absf(-dx*u.y+dz*u.x)<1.35 and mask[gj*GX+gi]>0:
						H[gj*GX+gi]=maxf(H[gj*GX+gi],fy+.98)
			bars.append({"x":q.x,"z":q.z,"u":u,"k":k,"y":fy})
func bar_near(x:float,z:float,r:=1.3):
	for b in bars:
		if absf(b.x-x)<r and absf(b.z-z)<r:
			return b
	return null
# divide le istanze in celle di 24 m: la distanza di visibilita' si misura sul centro del gruppo
static func _cells(l:Array)->Array:
	var by:={}
	for t in l:
		var k:=Vector2i(floori(t.origin.x/24),floori(t.origin.z/24))
		if not by.has(k):
			by[k]=[]
		by[k].append(t)
	return by.values()
static func _row(t:Transform3D)->Array:
	return [t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x,t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y,t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z]
var acc_m:={} # modello -> trasformate
var acc_b:={} # materiale -> trasformate di cubi unitari
func _pm(n:String,p:Vector3,ry:=0.0,s:=1.0,rx:=0.0,rz:=0.0)->void:
	if not acc_m.has(n):
		acc_m[n]=[]
	acc_m[n].append(Transform3D(Basis.from_euler(Vector3(rx,ry,rz)).scaled(Vector3.ONE*s),p))
func _pb(m:String,p:Vector3,size:Vector3,ry:=0.0,rx:=0.0,rz:=0.0)->void:
	if not acc_b.has(m):
		acc_b[m]=[]
	if m=="tronchi":
		tetti.append(AABB(p-size*.5,size))
	acc_b[m].append(Transform3D(Basis.from_euler(Vector3(rx,ry,rz))*Basis.from_scale(size),p))
var tetti:Array[AABB]=[] # coperture di tronchi: la camera esterna non deve finirci dietro
var surfs:={}
func _surf(m:String)->Material:
	if surfs.has(m):
		return surfs[m]
	var mt:Material
	if m=="interno":
		mt=_mat({"map":"weathered_planks","c":[1.35,1.18,.95],"r":1,"m":0,"rep":.8},"")
		mt.set_shader_parameter("snow",0.0)
	elif m=="legno":
		mt=_mat({"map":"weathered_planks","c":[1.5,1.32,1.08],"r":1,"m":0,"rep":.8},"")
	else:
		var s:=StandardMaterial3D.new()
		s.uv1_triplanar=true
		s.uv1_world_triplanar=true
		if m=="cemento":
			s.albedo_texture=_t("dirty_concrete_d")
			s.normal_enabled=true
			s.normal_texture=_t("dirty_concrete_n")
			s.uv1_scale=Vector3.ONE*.45
			s.albedo_color=Color(.62,.60,.55)
			s.roughness=.92
		elif m=="tronchi":
			s.albedo_texture=_t("bark_brown_02_d")
			s.normal_enabled=true
			s.normal_texture=_t("bark_brown_02_n")
			s.uv1_scale=Vector3.ONE*.9
			s.albedo_color=Color(.75,.68,.6)
		elif m=="coperta":
			s.albedo_texture=_t("caban_d")
			s.uv1_scale=Vector3.ONE*2.2
			s.albedo_color=Color(.30,.31,.30)
			s.roughness=1.0
		elif m=="nastro":
			s.albedo_texture=_t("rough_linen_d")
			s.uv1_scale=Vector3.ONE*4.0
			s.albedo_color=Color(.62,.57,.47)
			s.roughness=1.0
		elif m=="ottone":
			s.albedo_color=Color(.55,.40,.16)
			s.metallic=.8
			s.roughness=.38
			s.uv1_triplanar=false
		elif m=="ferro":
			s.albedo_texture=_t("rusty_metal_02_d")
			s.albedo_color=Color(.45,.42,.40)
			s.metallic=.5
			s.roughness=.7
		mt=s
	surfs[m]=mt
	return mt
func _flush()->void:
	for n in acc_m:
		for e in model_mesh(n):
			for l in _cells(acc_m[n]):
				var b:=PackedFloat32Array()
				for t in l:
					b.append_array(_row(t*e[1]))
				_multi(e[0],null,b,l.size(),{"cast":true,"far":42,"dyn":true,"k":1.0,"kind":"","settle":0})
	for m in acc_b:
		var mt:=_surf(m)
		var bm:=BoxMesh.new()
		for l in _cells(acc_b[m]):
			var b:=PackedFloat32Array()
			for t in l:
				b.append_array(_row(t))
			_multi(bm,mt,b,l.size(),{"cast":m!="nastro","far":0 if m=="cemento" else (120 if m=="nastro" else (62 if m=="tronchi" else (30 if m in ["legno","coperta","interno"] else 50))),"dyn":m!="cemento" and m!="tronchi","k":1.0,"kind":"","settle":0})
	acc_m.clear()
	acc_b.clear()
# --- granate d'artiglieria e ogive: solido di rotazione
var shell_mesh:ArrayMesh
func _shell()->ArrayMesh:
	if shell_mesh:
		return shell_mesh
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pr:=[[0.0,0.0],[.052,0.0],[.052,.012],[.046,.02],[.046,.34],[.041,.36],[.041,.45],[.036,.53],[.024,.61],[.012,.645],[.010,.66],[0.0,.66]]
	for i in 14:
		var a0:=i*TAU/14
		var a1:=(i+1)*TAU/14
		for j in pr.size()-1:
			var c:=Color(.52,.37,.14) if j<5 else (Color(.17,.18,.15) if j<9 else Color(.5,.36,.14))
			var P:=[Vector3(cos(a0)*pr[j][0],pr[j][1],sin(a0)*pr[j][0]),Vector3(cos(a1)*pr[j][0],pr[j][1],sin(a1)*pr[j][0]),Vector3(cos(a0)*pr[j+1][0],pr[j+1][1],sin(a0)*pr[j+1][0]),Vector3(cos(a1)*pr[j+1][0],pr[j+1][1],sin(a1)*pr[j+1][0])]
			for q in [0,1,2,1,3,2]:
				st.set_color(c)
				st.add_vertex(P[q])
	st.generate_normals()
	shell_mesh=st.commit()
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.metallic=.65
	m.roughness=.42
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	shell_mesh.surface_set_material(0,m)
	return shell_mesh
# --- ambienti: ognuno ha un uso riconoscibile
func _rooms()->void:
	var shells:=[]
	for r in rooms:
		_shaft(r)
		if int(Q.i)>0:
			_probe(r)
		var f:float=r.f
		var s:float=r.s
		var L:=func(a:float,y:float,b:float)->Vector3:
			return Vector3(r.x+a,f+y,r.z+b*s)
		var q:float=0.0 if s>0 else PI
		var hw:float=r.w*.5-.32
		var hd:float=r.d*.5-.3
		var ty0:String=r.get("t","")
		var ty:String=r.get("t","")
		lamps.append(L.call(-hw+.35,1.35,hd-.2))
		_pm("wooden_lantern_01",L.call(-hw+.35,1.22,hd-.12),randf()*6.28,.7)
		if ty=="brande":
			for e in [[-hw+.32,1],[hw-.32,-1]]:
				for lv in [.32,1.08]:
					_pb("interno",L.call(e[0],lv,0),Vector3(.72,.05,1.95))
					_pb("coperta",L.call(e[0],lv+.075,.12),Vector3(.70,.09,1.55),rnd(-.05,.05),0,rnd(-.03,.03))
					_pb("coperta",L.call(e[0],lv+.10,-.80),Vector3(.44,.10,.28),rnd(-.2,.2))
					_pb("interno",L.call(e[0]+e[1]*.35,lv+.09,0),Vector3(.03,.14,1.95))
				for z in [-.95,.95]:
					for x in [-.34,.34]:
						_pb("interno",L.call(e[0]+x,.80,z),Vector3(.07,1.6,.07))
			_pm("wooden_stool_01",L.call(.1,0,hd-.35),randf()*6)
			_pm("wooden_candlestick",L.call(.1,.435,hd-.35),0,.9)
			_pm("rubber_boots",L.call(-.45,0,hd-.2),q+2.8,.85)
			_pm("rubber_boots",L.call(.55,0,-.5),q+1.1,.85)
			_pm("wine_bottles_01",L.call(-.5,0,.1),0)
			var gm:String=(sc.def if r.k<0 else sc.att).gun
			for i in 3:
				# rastrelliera: questi fucili si possono prendere
				racks.append([L.call(.75-i*.13,.52,hd-.06),gm,q])
		elif ty=="deposito":
			for i in 3:
				for j in 3-i:
					_pm("old_military_crate",L.call(-hw+.45+j*.02,.10+i*.33,hd-.45-j*.62+i*.08),q+PI/2+rnd(-.06,.06),.78)
			for i in 4:
				_pm("ammo_box",L.call(-hw+.55+(i%2)*.16,0,-hd+.25+floorf(i/2.0)*.3),q+rnd(-.2,.2),1.1)
			_pm("wooden_crate_02",L.call(hw-.45,.03,-hd+.55),q+.1,.85)
			_pm("wooden_crate_02",L.call(hw-.42,.42,-hd+.6),q-.12,.85)
			for i in 7:
				for j in 3:
					shells.append(Transform3D(Basis(Vector3.UP,randf()*6),L.call(.05+i*.13+(j%2)*.05,0,hd-.02-j*.13)))
			for i in 5:
				_pm("stick_grenade" if (sc.def if r.k<0 else sc.att).nade=="stick" else "f1",L.call(hw-.55+i*.06,.80 if i<9 else 0.0,-hd+.55+rnd(-.1,.1)),randf()*6,1,1.57)
			_pm("shovel",L.call(.1,.35,-hd+.05),0,1.7,0,1.2)
		elif ty=="cucina":
			var st:Vector3=L.call(hw-.42,0,hd-.42)
			_pm("barrel_stove",st,q+PI,.95)
			_pb("ferro",st+Vector3(0,1.55,0),Vector3(.11,1.5,.11))
			_pb("ferro",st+Vector3(0,2.45,0),Vector3(.20,.05,.20))
			_pm("pot_enamel_01",st+Vector3(-.02,.82,.0),1.0,1.25)
			_pm("wooden_table_02",L.call(-.35,0,hd-.40),q,.95)
			for e in [["metal_jug",-.75,-.05,1.0],["pot_enamel_01",-.35,.05,.9],["wicker_basket_01",.02,.02,.95]]:
				_pm(e[0],L.call(e[1],.76,hd-.40+e[2]),randf()*6,e[3])
			for i in 9:
				_pm("yellow_onion" if i%2 else "sweet_potato",L.call(.02+rnd(-.11,.11),.80+.03*(i%3),hd-.38+rnd(-.08,.08)),randf()*6,1.1)
			for i in 4:
				_pm("cement_bag",L.call(-hw+.35,.16*(i%3)-.0+(.0),-.35+floorf(i/3.0)*.55),q+PI/2+rnd(-.15,.15),.9)
			_pm("wine_barrel_01",L.call(hw-.40,0,-hd+.42),0,.85)
			_pm("wooden_bucket_01",L.call(hw-1.05,0,hd-.3),0,.8)
			_pm("wooden_stool_01",L.call(-.5,0,.15),1)
			fires.append(st+Vector3(0,2.55,0))
		elif ty=="infermeria":
			_pm("wooden_table_02",L.call(.75,0,hd-.45),q,1.1)
			_pm("medical_box",L.call(1.1,.92,hd-.45),q,.7)
			_pm("metal_jug",L.call(.45,.88,hd-.42),0,.9)
			_pb("interno",L.call(-hw+.45,.30,.1),Vector3(.72,.05,1.95))
			for z in [-.8,.95]:
				_pb("interno",L.call(-hw+.45,.14,z),Vector3(.6,.28,.07))
			_pm("stretcher2",L.call(-hw+.45,.33,.1),0,.80)
			_pm("stretcher2",L.call(.12,.0,-.1),.12,.80)
			_pm("corpse",L.call(-hw+.45,.40,.1),0,.80)
			_pm("aidkit",L.call(.40,.90,hd-.5),q+.2,.9)
			_pm("aidkit",L.call(hw-.4,.0,-hd+.5),q-.4,1.1)
			for i in 9:
				_pm("bandage",L.call(.7+rnd(-.35,.45),.925+(.0 if i<6 else .07),hd-.42+rnd(-.12,.14)),randf()*6,.75,1.57 if i%2 else 0.0)
			for i in 4:
				_pm("bandage",L.call(rnd(-.8,.9),.03,rnd(-.6,.6)),randf()*6,.7,1.57)
			_pb("coperta",L.call(hw-.35,.10,hd-.5),Vector3(.5,.2,.4),rnd(-.2,.2))
			wards.append(L.call(.12,.10,-.1))
			_pm("wooden_bucket_01",L.call(.35,0,hd-.25),0,.8)
			for i in 6:
				stq.append([r.x+rnd(-1.4,1.4),r.z+rnd(-.9,.9),rnd(.3,.8),randf()*6,0,.85,0,1])
		if ty!="" and ty!="brande":
			inter.append({"t":ty,"x":r.x,"z":r.z,"k":r.k,"cd":0.0,"y":f})
	for l in _cells(shells):
		var b:=PackedFloat32Array()
		for t in l:
			b.append_array(_row(t))
		_multi(_shell(),null,b,l.size(),{"cast":true,"far":40,"dyn":true,"k":1.0,"kind":"","settle":0})
# al chiuso niente luce ne' riflessi del cielo: una sonda per ricovero, calcolata una volta sola
func _probe(r:Dictionary)->void:
	var p:=ReflectionProbe.new()
	p.interior=true
	p.update_mode=ReflectionProbe.UPDATE_ONCE
	p.size=Vector3(r.w+.2,2.9,r.d+.2)
	p.position=Vector3(r.x,r.f+1.15,r.z)
	p.blend_distance=.25
	p.max_distance=9
	p.enable_shadows=false
	p.intensity=.35
	p.ambient_mode=ReflectionProbe.AMBIENT_COLOR
	p.ambient_color=Color(.62,.50,.38)
	p.ambient_color_energy=.055
	add_child(p)
var fires:Array=[]
# scavo del ricovero: gradini, rivestimento, travatura e terra di riporto
func _shaft(r:Dictionary)->void:
	var s:float=r.s
	var f:float=r.f
	var L:float=r.y
	var hw:float=r.w*.5
	var hd:float=r.d*.5
	var mt:String="tronchi" if String((sc.def if r.k<0 else sc.att).kit).begins_with("de") else "legno"
	# pareti e soffitto della camera
	for e in [[-hw,hd],[hw,hd]]:
		for lv in 9:
			var y:=f+.13+lv*.235
			if y>L-.28: break
			for a in range(-6,7):
				var b:=a*.52
				if absf(b)>hd-.05: continue
				_pb("interno",Vector3(r.x+e[0],y,r.z+b),Vector3(.52,.235,.05),PI/2)
	for a in range(-5,6):
		var b:=a*.52
		if absf(b)>hw-.05: continue
		for zz in [r.z-hd*s,r.z+hd*s]:
			if absf(zz-r.z2)<.75 and absf(b)<.70: continue
			for lv in 9:
				var y:=f+.13+lv*.235
				if y>L-.28: break
				_pb("interno",Vector3(r.x+b,y,zz),Vector3(.52,.235,.05))
	# travi del soffitto e terra sopra
	for a in range(-6,7):
		var b:=a*.42
		if absf(b)>hw+.1: continue
		
	for a in range(-9,10):
		var b:=a*.42
		if absf(b)>hw+.12: continue
		_pb("tronchi",Vector3(r.x+b,L-.16,r.z),Vector3(.40,.22,r.d+.5),0,0,rnd(-.02,.02))
	# travi di bordo: chiudono la fessura fra pareti e soffitto
	for e in [-1.0,1.0]:
		_pb("tronchi",Vector3(r.x+e*(hw+.10),L-.30,r.z),Vector3(.26,.42,r.d+.5))
		_pb("tronchi",Vector3(r.x+e*(hw*.5+.42),L-.30,r.z-(hd+.10)*(1.0 if r.z2<r.z else -1.0)),Vector3(maxf(.2,hw-.84),.42,.26))
		_pb("tronchi",Vector3(r.x+e*(hw*.5),L-.30,r.z+(hd+.10)*(1.0 if r.z2<r.z else -1.0)),Vector3(hw,.42,.26))
	var md:=MeshInstance3D.new()
	md.mesh=_mound(r.w+1.0,r.d+1.0)
	md.material_override=_mat({"map":"brown_mud_03" if sc.ground.snow<.3 else "burned_ground_01","c":[.62,.56,.48],"r":1,"m":0,"rep":1},"")
	md.position=Vector3(r.x,L-.02,r.z)
	add_child(md)
	# scala e copertura del corridoio
	var zs:float=r.z0
	var n:int=r.steps
	for i in n+1:
		var u:float=float(i)/n
		var zz:float=lerpf(zs,r.z2,u)
		var y:float=r.f0-(r.f0-f)*u
		_pb("interno",Vector3(r.x,y+.03,zz),Vector3(1.24,.07,absf(r.z2-zs)/n+.06))
		if i<n:
			_pb("interno",Vector3(r.x,y-(r.f0-f)/n*.5,zz+signf(r.z2-zs)*(absf(r.z2-zs)/n)*.5),Vector3(1.24,(r.f0-f)/n+.05,.06))
	for i in 7:
		var u:float=float(i)/6
		var zz:float=lerpf(zs-s*.3,r.z2,u)
		_pb("tronchi",Vector3(r.x,r.f0+1.46,zz),Vector3(1.6,.20,.30),0,0,rnd(-.02,.02))
	for e in [-1.0,1.0]:
		for lv in 7:
			var y:float=r.f0+.13+lv*.235
			if y>r.f0+1.42: break
			for i in 6:
				var zz:float=lerpf(zs,r.z2,float(i)/5)
				_pb("interno",Vector3(r.x+e*.62,maxf(y-(r.f0-f)*float(i)/5,f+.1),zz),Vector3(.52,.235,.05),PI/2)
# nicchie aperte sul corridoio: munizioni e bombe a portata di mano
func _niches()->void:
	for q in J.get("nic",[]):
		var s:float=q.s
		var hw:float=q.hw
		var f:float=q.f
		var k:int=int(q.k)
		var ger:bool=String((sc.def if k<0 else sc.att).kit).begins_with("de")
		for lv in 6:
			var y:float=f+.13+lv*.235
			if y>f+1.35: break
			for a in range(-3,4):
				var b:=a*.52
				if absf(b)>hw-.02: continue
				_pb("legno",Vector3(q.x+b,y,q.z+s*.78),Vector3(.52,.235,.05))
			for e in [-hw,hw]:
				_pb("legno",Vector3(q.x+e,y,q.z),Vector3(.62,.235,.05),PI/2)
		for i in 5:
			_pb("tronchi",Vector3(q.x,f+1.44,q.z-s*(.1+i*.30)),Vector3(hw*2+.3,.18,.28))
		# casse, nastri e bombe, su ripiani di assi
		for lv in 2:
			var y:=f+(.0 if lv==0 else .62)
			if lv==1:
				for a in range(-2,3):
					_pb("legno",Vector3(q.x+a*.52,y-.03,q.z+s*.42),Vector3(.52,.06,.72))
			var n:int=3 if q.big else 2
			for i in n:
				var x2:float=q.x-hw*.6+i*(hw*1.2/maxf(1,n-1))
				if q.big:
					_pm("old_military_crate",Vector3(x2,y,q.z+s*.5),PI/2+rnd(-.1,.1),.78)
					if lv==0:
						_pm("ammo_box",Vector3(x2+rnd(-.1,.1),y,q.z+s*.95),rnd(0,6),1.1)
				else:
					_pm("ammo_box",Vector3(x2,y,q.z+s*.55),rnd(0,6),1.1)
		for i in 6:
			_pm("stick_grenade" if ger else "f1",Vector3(q.x+rnd(-hw*.7,hw*.7),f+.64,q.z+s*.86+rnd(-.08,.08)),randf()*6,1,1.57)
		for i in 3:
			_pm("wooden_crate_02",Vector3(q.x+rnd(-hw*.7,hw*.7),f,q.z+s*.3+rnd(-.1,.1)),rnd(0,6),.85)
		inter.append({"t":"deposito","x":q.x,"z":q.z,"k":k,"cd":0.0,"y":f})
var wards:Array=[] # barelle libere: ci si trovano feriti veri
var racks:Array=[] # fucili appoggiati alla parete
# --- bunker con feritoia attorno a ogni mitragliatrice nemica
func _bunkers()->void:
	for k in [-1,-3]:
		for x in mgx.get(k,[]):
			var f:=1.0 if k<0 else -1.0
			var z0:=tc(x,k)
			var L:=floor_y(x,k)
			var gy:=h(x,z0+f*1.42)
			var sy:=gy+.42
			var top:=maxf(L+1.28,sy+.62)
			var P:Array=[]
			var N:Array=[]
			var mt:="cemento" if String(sc.def.kit).begins_with("de") else "tronchi"
			var add:=func(a0:float,a1:float,y0:float,y1:float,b0:float,b1:float)->void:
				if y1-y0<.03:
					return
				var bb:=AABB(Vector3(x+a0,y0,minf(z0+b0*f,z0+b1*f)),Vector3(a1-a0,y1-y0,absf(b1-b0)))
				P.append(bb)
				# lastre lunghe divise in due, cosi' si spezzano
				var cut:=2 if bb.size.x>3 else 1
				for i in cut:
					var mi:=MeshInstance3D.new()
					var bm:=BoxMesh.new()
					bm.size=bb.size/Vector3(cut,1,1)
					mi.mesh=bm
					mi.material_override=_surf(mt)
					mi.position=bb.position+bm.size*.5+Vector3(bm.size.x*i,0,0)
					add_child(mi)
					N.append({"node":mi,"size":bm.size})
			add.call(-.95,.95,gy-.7,sy-.21,2.35,2.75)
			add.call(-.95,.95,sy+.25,top,2.35,2.75)
			add.call(-2.0,-.95,gy-.7,top,2.35,2.75)
			add.call(.95,2.0,gy-.7,top,2.35,2.75)
			for a in [-2.0,1.72]:
				add.call(a,a+.28,gy-.7,top,1.02,2.40)
				add.call(a,a+.28,L+.36,top,-1.55,1.05)
			add.call(-2.0,2.0,L-.25,top,-1.75,-1.45)
			add.call(-2.2,2.2,top,top+.34,-1.95,2.95)
			var bb:AABB=P[0]
			for q in P:
				bb=bb.merge(q)
			var bl:={"bb":bb,"p":P,"x":x,"k":k,"nodes":N,"mt":mt,"hp":3.6 if mt=="cemento" else 2.3,"mound":null}
			blocks.append(bl)
			bunk.append(x)
			roofs.append({"x":x,"z":z0+f*.5,"w":4.2,"d":4.7,"y":top,"bk":true})
			lamps.append(Vector3(x-1.4,top-.25,z0+f*.9))
			# terra e sacchi sul tetto
			var m:=MeshInstance3D.new()
			m.mesh=_mound(4.7,5.2)
			m.material_override=_mat({"map":"brown_mud_03" if sc.ground.snow<.3 else "burned_ground_01","c":[.62,.56,.48],"r":1,"m":0,"rep":1},"")
			m.position=Vector3(x,top+.30,z0+f*.5)
			add_child(m)
			bl.mound=m
			for a in range(-3,4):
				_bagt.append(Transform3D(Basis(Vector3.UP,rnd(-.2,.2)),Vector3(x+a*.56,top+.42,z0+f*2.72)))
				_bagt.append(Transform3D(Basis(Vector3.UP,rnd(-.2,.2)),Vector3(x+a*.56+.2,gy+.10,z0+f*3.0)))
				if absi(a)>1:
					_bagt.append(Transform3D(Basis(Vector3.UP,rnd(-.2,.2)),Vector3(x+a*.56,gy+.27,z0+f*2.98)))
			_pm("ammo_box",Vector3(x+.9,h(x+.9,z0+f*.7)+.0,z0+f*.7),1.0,1.1)
			_pm("ammo_box",Vector3(x+1.15,h(x+1.15,z0+f*.75)+.0,z0+f*.75),1.3,1.1)
var _bagt:Array=[]
func _mound(wd:float,dp:float)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=12
	var y:=func(i:int,j:int)->Vector3:
		var a:=i*2.0/n-1
		var b:=j*2.0/n-1
		var e:=1-pow(maxf(absf(a),absf(b)),4)
		return Vector3(a*wd*.5,e*.55+(noise.get_noise_2d(a*3+wd,b*3)*.18 if e>.05 else 0.0)-.02,b*dp*.5)
	for i in n:
		for j in n:
			for c in [[0,0],[1,0],[0,1],[1,0],[1,1],[0,1]]:
				var p:Vector3=y.call(i+c[0],j+c[1])
				st.set_uv(Vector2(p.x,p.z)*.45)
				st.add_vertex(p)
	st.index()
	st.generate_normals()
	st.generate_tangents()
	return st.commit()
func _dress()->void:
	_rooms()
	_niches()
	_bunkers()
	for b in bars:
		var c:=Vector2(-b.u.y,b.u.x)
		var ry:=-atan2(c.y,c.x)
		for l in 6:
			for j in 4:
				var o:=(j-1.5)*.56+(l%2)*.26-.13
				if absf(o)>1.0:
					continue
				for e in [-.17,.17]:
					var p:=Vector3(b.x+c.x*o+b.u.x*e,b.y+.09+l*.165,b.z+c.y*o+b.u.y*e)
					_bagt.append(Transform3D(Basis(Vector3.UP,ry+rnd(-.12,.12)),p))
		_pm("wooden_military_crate",Vector3(b.x+c.x*.5+b.u.x*.62,b.y,b.z+c.y*.5+b.u.y*.62),ry,.62)
		_pb("legno",Vector3(b.x,b.y+.72,b.z)+Vector3(b.u.x,0,b.u.y)*.37,Vector3(1.9,.16,.04),ry,0,.12)
	for l2 in _cells(_bagt):
		var B:=PackedFloat32Array()
		for t in l2:
			B.append_array(_row(t))
		_multi(meshes["bag"],mats_kind["bag"],B,l2.size(),{"cast":true,"far":120,"dyn":true,"k":.9,"kind":"bag","settle":0})
	# varchi nel proprio reticolato, segnati col nastro bianco come si faceva davvero
	for l in J.get("lanes",[]):
		for sd in [-1,1]:
			var x:float=l[0]+sd*l[1]
			var n:=maxi(2,int(absf(l[3]-l[2])/2.6))
			var last=null
			for i in n+1:
				var z:=lerpf(l[2],l[3],float(i)/n)
				if in_trench(x,z)>0 or in_trench(x,z+.8)>0 or in_trench(x,z-.8)>0:
					last=null
					continue
				var p:=Vector3(x,h(x,z)+.62,z)
				_pb("legno",p-Vector3(0,.25,0),Vector3(.05,.95,.05),randf()*3,rnd(-.08,.08),rnd(-.08,.08))
				if last!=null:
					var d:Vector3=p-last
					_pb("nastro",(p+last)*.5+Vector3(0,.08,0),Vector3(.008,.034,d.length()),atan2(d.x,d.z),-asin(d.y/d.length()))
				last=p
	_flush()
