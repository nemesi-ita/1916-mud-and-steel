class_name Env
# Cielo, sole, nebbia volumetrica e resa finale di ogni fronte
static func make(p:Node3D,L:Dictionary,q:int)->Dictionary:
	var we:=WorldEnvironment.new();var e:=Environment.new();var sky:=Sky.new();var pm:=PanoramaSkyMaterial.new();pm.panorama=load("res://sky/%s.hdr"%L.hdr);pm.energy_multiplier=L.bg*.82;sky.sky_material=pm;sky.radiance_size=Sky.RADIANCE_SIZE_128
	e.background_mode=Environment.BG_SKY;e.sky=sky;e.sky_rotation=Vector3(0,-L.rot,0);e.ambient_light_source=Environment.AMBIENT_SOURCE_SKY;e.ambient_light_sky_contribution=1.0;e.ambient_light_energy=L.env*1.0;e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode=Environment.TONE_MAPPER_AGX;e.tonemap_exposure=L.exp*1.55;e.set("tonemap_agx_contrast",1.32)
	e.ssao_enabled=q>0;e.ssao_radius=1.1;e.ssao_intensity=2.6;e.ssao_power=1.7;e.ssao_light_affect=.12;e.ssil_enabled=q>2;e.ssil_intensity=.8;e.ssr_enabled=q>1;e.ssr_max_steps=40;e.ssr_fade_in=.2;e.ssr_fade_out=2.5
	e.glow_enabled=true;e.glow_intensity=.55;e.glow_bloom=.02;e.glow_hdr_threshold=1.3;e.glow_blend_mode=Environment.GLOW_BLEND_MODE_SOFTLIGHT if false else Environment.GLOW_BLEND_MODE_ADDITIVE
	var fc:=Color(L.fog);e.fog_enabled=true;e.fog_mode=Environment.FOG_MODE_EXPONENTIAL;e.fog_light_color=fc;e.fog_light_energy=.55*L.bg;e.fog_density=L.fogD*(.85 if q<1 else .56);e.fog_sun_scatter=.05*L.rays;e.fog_aerial_perspective=.35;e.fog_sky_affect=clampf(L.fogD*28.0,.12,.85)
	if q>0:
		e.volumetric_fog_enabled=true;e.volumetric_fog_density=L.fogD*.80+.0026;e.volumetric_fog_albedo=fc.lerp(Color.WHITE,.3);e.volumetric_fog_length=80;e.volumetric_fog_anisotropy=.55;e.volumetric_fog_ambient_inject=.55;e.volumetric_fog_sky_affect=.15;e.volumetric_fog_detail_spread=1.6;e.volumetric_fog_temporal_reprojection_amount=.92
	e.adjustment_enabled=true;e.adjustment_saturation=lerpf(L.sat,1.0,.22)*1.02;e.adjustment_contrast=1.09;we.environment=e;p.add_child(we)
	var s:=DirectionalLight3D.new();var d:=Vector3(L.sun[0],L.sun[1],L.sun[2]).normalized();s.look_at_from_position(d*50,Vector3.ZERO);s.light_color=Color(L.sunC);s.light_energy=L.sunI*.62;s.light_angular_distance=.6 if L.sunI>2 else 2.5;s.light_volumetric_fog_energy=.85*L.rays;s.shadow_enabled=true;s.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q>1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS;s.directional_shadow_max_distance=[45.0,60.0,80.0,95.0][q];s.directional_shadow_split_1=.08;s.directional_shadow_split_2=.22;s.directional_shadow_split_3=.5;s.directional_shadow_blend_splits=q>1;s.shadow_bias=.04;s.shadow_normal_bias=1.4;s.shadow_blur=1.2;p.add_child(s)
	return {"env":e,"sun":s,"d":d}
