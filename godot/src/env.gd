class_name Env
# Cielo, sole, nebbia volumetrica e resa finale di ogni fronte. I colori di base restano quelli di sc.look:
# qui si decide come il motore li traduce, cioe' quale cielo, quanto contrasto e quale tinta
# sunC e fog, se presenti, correggono il colore del dato: al tramonto rosso su rosso cancellava ogni stacco fra luce e ombra
# u = ascissa del sole nel panorama (tools/godot/cielo.mjs): il cielo ruota finche' coincide con la luce
const C:={
	"somme_uk":{"sky":"alba","u":.5996,"ex":.74,"sun":1.75,"amb":.60,"bg":.80,"neb":.40,"aer":.45,"vol":.55,"con":1.16,"lift":Vector3(-.004,-.002,.010),"gain":Vector3(1.0,.982,1.035),"gam":1.05,"mist":.5},
	"somme_de":{"sky":"tramonto","u":.6047,"ex":.90,"sun":1.65,"amb":.70,"bg":.86,"neb":.42,"aer":.90,"vol":.50,"sunC":"#ffb67c","fog":"#857a7e","con":1.13,"lift":Vector3(-.004,.000,.014),"gain":Vector3(.985,1.0,1.045),"gam":1.05,"mist":.8},
	"verdun_de":{"sky":"pioggia","u":.4668,"ex":.92,"sun":1.55,"amb":.82,"bg":.95,"neb":.80,"aer":.62,"con":1.19,"lift":Vector3(-.002,.000,.005),"gain":Vector3(1.045,1.0,.95),"gam":1.06,"mist":.6},
	"verdun_fr":{"sky":"pioggia","u":.4668,"ex":.90,"sun":2.1,"amb":.78,"bg":.92,"neb":.84,"aer":.62,"con":1.23,"lift":Vector3(-.005,-.004,.002),"gain":Vector3(1.01,.985,1.0),"gam":1.12,"mist":.8}}
static func make(p:Node3D,L:Dictionary,q:int,id:="somme_uk",wet:=1.0)->Dictionary:
	var k:Dictionary=C.get(id,C.somme_uk)
	var hi:=q>1
	var d:=Vector3(L.sun[0],L.sun[1],L.sun[2]).normalized()
	var we:=WorldEnvironment.new()
	var e:=Environment.new()
	var sky:=Sky.new()
	var pm:=ShaderMaterial.new()
	pm.shader=load("res://shaders/cielo.gdshader")
	pm.set_shader_parameter("giorno",load("res://sky/%s.hdr"%k.sky))
	pm.set_shader_parameter("nubi",load("res://sky/pioggia.hdr"))
	pm.set_shader_parameter("eg",L.bg*k.bg)
	pm.set_shader_parameter("en",.62)
	sky.sky_material=pm
	# il cielo cambia piano: i riflessi si aggiornano un pezzetto per volta
	sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size=Sky.RADIANCE_SIZE_128
	e.background_mode=Environment.BG_SKY
	e.sky=sky
	# nel panorama u=0 guarda a -z: senza mezzo giro il bagliore finiva alle spalle della luce, e le ombre andavano verso il sole
	e.sky_rotation=Vector3(0,k.u*TAU-atan2(d.x,-d.z),0)
	e.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution=1.0
	e.ambient_light_energy=L.env*k.amb
	e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode=Environment.TONE_MAPPER_AGX
	e.tonemap_exposure=L.exp*1.55*k.ex
	e.tonemap_agx_contrast=1.36
	e.tonemap_agx_white=12.0
	e.ssao_enabled=q>0
	e.ssao_radius=1.2
	e.ssao_intensity=2.8
	e.ssao_power=1.6
	e.ssao_light_affect=.10
	e.ssil_enabled=q>2
	e.ssil_intensity=.8
	riflessi(e,hi,wet)
	e.ssr_max_steps=26
	e.ssr_fade_in=.2
	e.ssr_fade_out=2.5
	e.glow_enabled=true
	e.glow_intensity=.62
	e.glow_bloom=.015
	e.glow_hdr_threshold=1.25
	e.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	var fc:=Color(k.get("fog",L.fog))
	e.fog_enabled=true
	e.fog_mode=Environment.FOG_MODE_EXPONENTIAL
	e.fog_light_color=fc
	e.fog_light_energy=.55*L.bg*k.neb
	e.fog_density=L.fogD*(.85 if q<1 else .56)
	e.fog_sun_scatter=.05*L.rays
	# la lontananza prende il colore del cielo in quella direzione, non un grigio uniforme
	e.fog_aerial_perspective=k.aer if hi else .35
	e.fog_sky_affect=clampf(L.fogD*28.0,.12,.85)
	if q>0:
		e.volumetric_fog_enabled=true
		e.volumetric_fog_density=L.fogD*.80+.0026
		e.volumetric_fog_albedo=fc.lerp(Color.WHITE,.3)
		e.volumetric_fog_length=80
		e.volumetric_fog_anisotropy=.62
		e.volumetric_fog_ambient_inject=.55*k.amb
		e.volumetric_fog_sky_affect=.15
		e.volumetric_fog_detail_spread=1.6
		e.volumetric_fog_temporal_reprojection_amount=.92
	e.adjustment_enabled=true
	e.adjustment_saturation=lerpf(L.sat,1.0,.30)*1.03
	e.adjustment_contrast=k.con
	we.environment=e
	p.add_child(we)
	var s:=DirectionalLight3D.new()
	s.look_at_from_position(d*50,Vector3.ZERO)
	s.light_color=Color(k.get("sunC",L.sunC))
	s.light_energy=L.sunI*.62*k.sun
	# la penombra che si allarga con la distanza costa 1,3 ms e affiancata non si distingue: solo in cinema()
	s.light_angular_distance=0.0
	# vol: il controluce non deve nascondere chi avanza (misurato con vista in dev/test.gd)
	s.light_volumetric_fog_energy=.95*L.rays*k.get("vol",1.0)
	s.shadow_enabled=true
	var i:=clampi(q,0,3)
	s.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if hi else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	s.directional_shadow_max_distance=[45.0,60.0,74.0,95.0][i] # con la penombra morbida accorciarle costa di piu', non di meno
	s.directional_shadow_split_1=.08
	s.directional_shadow_split_2=.22
	s.directional_shadow_split_3=.5
	s.directional_shadow_blend_splits=hi
	s.shadow_bias=.04
	s.shadow_normal_bias=1.4
	s.shadow_blur=1.2 if L.sunI>2 else 2.2
	# ombre di contatto: solo dove la qualita' lo consente
	s.shadow_contact_shadows_allow=hi
	p.add_child(s)
	return {"env":e,"cielo":pm,"sun":s,"d":d,"exp":e.tonemap_exposure,"grade":k,"in":0.0,"out":0.0}
# senza pozze non c'e' niente da riflettere: la soglia e' quella con cui terrain.gdshader comincia a disegnarle
const POZZE:=.25
static func riflessi(e:Environment,hi:bool,wet:float)->void:
	var on:=hi and wet>=POZZE
	if e.ssr_enabled!=on: e.ssr_enabled=on
# cinema: nessun obiettivo di fotogrammi al secondo. Le impostazioni sono globali, quindi si rimettono anche a posto
static func cinema(E:Dictionary,on:bool,sunI:=1.0)->void:
	var e:Environment=E.env
	var gp:=func(k:String)->Variant: return ProjectSettings.get_setting_with_override(k)
	RenderingServer.directional_shadow_atlas_set_size(8192 if on else int(gp.call("rendering/lights_and_shadows/directional_shadow/size")),true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA if on else int(gp.call("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality")))
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_ULTRA if on else int(gp.call("rendering/environment/ssao/quality")),not on and bool(gp.call("rendering/environment/ssao/half_size")),.5,2,50,300)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_HIGH if on else int(gp.call("rendering/environment/ssil/quality")),not on and bool(gp.call("rendering/environment/ssil/half_size")),.5,4,50,300)
	RenderingServer.environment_set_volumetric_fog_volume_size(112 if on else int(gp.call("rendering/environment/volumetric_fog/volume_size")),96 if on else int(gp.call("rendering/environment/volumetric_fog/volume_depth")))
	RenderingServer.sub_surface_scattering_set_quality(RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_HIGH if on else int(gp.call("rendering/environment/subsurface_scattering/subsurface_scattering_quality")))
	if on:
		e.ssr_max_steps=96
		E.sun.light_angular_distance=.55 if sunI>2 else 1.6
		E.sun.directional_shadow_max_distance=130.0
# foschia che ristagna in buche e trincee: un volume attorno alla camera che legge il rilievo
static func mist(p:Node3D,L:Dictionary,k:Dictionary,hmap:Texture2D)->FogVolume:
	var f:=FogVolume.new()
	f.shape=RenderingServer.FOG_VOLUME_SHAPE_BOX
	f.size=Vector3(110,16,110)
	var m:=ShaderMaterial.new()
	m.shader=load("res://shaders/mist.gdshader")
	var c:=Color(k.get("fog",L.fog)).lerp(Color.WHITE,.35)
	m.set_shader_parameter("hmap",hmap)
	m.set_shader_parameter("col",Vector3(c.r,c.g,c.b))
	m.set_shader_parameter("k",(.006+L.fogH*.45)*k.mist)
	f.material=m
	p.add_child(f)
	return f
# occhio che si abitua: al chiuso l'esposizione sale poco e piano, all'uscita la luce abbaglia un istante
static func adapt(E:Dictionary,roofed:bool,dt:float)->void:
	var was:float=E["in"]
	E["in"]=move_toward(was,1.0 if roofed else 0.0,dt*(.55 if roofed else 1.1))
	if not roofed and was>.35 and E.out<=0:
		E.out=1.0
	E.out=maxf(0,E.out-dt*.8) if not roofed else 0.0
	var x:float=E.exp*(1.0+.55*smoothstep(0.0,1.0,E["in"])+.30*E.out*E.out)
	if absf(x-E.env.tonemap_exposure)>.0005:
		E.env.tonemap_exposure=x
