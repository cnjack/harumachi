class_name TrailArt
extends Node3D
## Local metre-scale scenery. Batch repeated props in small spatial groups
## so terrain outside the player's field of view doesn't send whole forests to the GPU.
var builder: WorldBuilder
var paints := {}
var counts := {}
var _instances := {}
var _meshes := {}


func paint(code: String, glow:=0.) -> StandardMaterial3D:
	var key:=code+str(glow)
	if paints.has(key):return paints[key]
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(code)
	m.diffuse_mode=BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	if glow>0:
		m.emission_enabled=true
		m.emission=Color(code)
		m.emission_energy_multiplier=glow
	paints[key]=m
	return m


func prop(key: String, pos: Vector3, yaw:=0., size:=1., holder: Node3D=null) -> Node3D:
	var id:=key if key.begins_with("RV_") else "MT_"+key
	var model:=builder.spawn(id,pos,yaw,0,holder if holder else self,size)
	counts[key]=int(counts.get(key,0))+1
	model.name="%s_%02d"%[id,counts[key]]
	return model


func box(pos: Vector3, size: Vector3, tint: String, holder: Node3D=null, yaw:=0.) -> MeshInstance3D:
	var m:=BoxMesh.new()
	m.size=size
	var out:=piece(m,pos,paint(tint),holder)
	out.rotation.y=deg_to_rad(yaw)
	return out


func piece(mesh: Mesh, at: Vector3, mat: Material, holder: Node3D=null) -> MeshInstance3D:
	var out:=MeshInstance3D.new()
	out.mesh=mesh
	out.material_override=mat
	out.position=at
	(holder if holder else self).add_child(out)
	return out


func cylinder(p: Vector3,r: float,h: float,mat: Material,holder: Node3D=null,taper:=1.) -> MeshInstance3D:
	var mesh:=CylinderMesh.new()
	mesh.height=h
	mesh.radial_segments=20
	mesh.rings=1
	mesh.top_radius=r*taper
	mesh.bottom_radius=r
	return piece(mesh,p,mat,holder)


func barrier(pos: Vector3,size: Vector3,layer:=WorldBuilder.L_SOLID,angle:=0.) -> StaticBody3D:
	var b:=StaticBody3D.new()
	b.collision_layer=layer
	b.collision_mask=0
	b.set_meta("model_part",true)
	add_child(b)
	b.position=pos
	b.rotation.y=deg_to_rad(angle)
	var hit:=CollisionShape3D.new()
	var block:=BoxShape3D.new()
	block.size=size
	hit.shape=block
	b.add_child(hit)
	return b


func letters(holder: Node3D, value: String, pos: Vector3, pixels:=.0055, ink:="fff0b6") -> Label3D:
	var label:=Label3D.new()
	label.font=preload("res://assets/fonts/LXGWWenKai-Medium.ttf")
	label.text=value
	label.font_size=48
	label.outline_size=0
	label.pixel_size=pixels
	label.modulate=Color(ink)
	label.position=pos
	label.double_sided=false
	label.visibility_range_end=28
	holder.add_child(label)
	return label


func craft(key: String, pos: Vector3, yaw:=0., size:=1., holder: Node3D=null) -> Node3D:
	var model:=builder.spawn("CC_"+key,pos,yaw,0,holder if holder else self,size)
	counts[key]=int(counts.get(key,0))+1
	model.name="CC_%s_%02d"%[key,counts[key]]
	return model


func trail_sign(value: String, pos: Vector3, yaw: float, width:=1.7, hue:="20605a") -> Node3D:
	# On the bends the downhill lip of the carved post is lower than its centre.
	var embed:=.008
	if CloudTrail.on_hill(pos):
		var low:=CloudTrail.height_at(pos.x,pos.z-.15)
		var high:=CloudTrail.height_at(pos.x,pos.z+.15)
		embed+=minf(.046,absf(high-low)*.47)
	var root:=craft("sign",pos-Vector3.UP*embed,yaw)
	var span:=clampf(width+.25,1.58,2.36)
	root.scale=Vector3(span/1.92,1.04,.86)
	var ink:=letters(root,value,Vector3(0,1.069,.131),.0059)
	ink.name="RouteText"
	ink.rotation.x=-.008
	ink.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ClearSignage.fit(ink,Vector2(1.45,.423),.024)
	# Preserve the location colour without staining the carved eaves.
	if hue!="20605a":
		var mesh:=WorldBuilder.find_meshes(root)[0]
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://shaders/cloud_enamel.gdshader")
		var base:=mesh.mesh.surface_get_material(0) as StandardMaterial3D
		mat.set_shader_parameter("paint",base.albedo_texture)
		mat.set_shader_parameter("lacquer",Color(hue))
		mesh.set_surface_override_material(0,mat)
	barrier(pos+Vector3.UP*.87,Vector3(.33,1.74,.29),WorldBuilder.L_BLOCK,yaw)
	return root


func repeat_model(key: String, pose: Transform3D, reach:=60) -> void:
	if not _meshes.has(key):_meshes[key]=WorldBuilder.YARD.mesh_for(builder,key)
	_enqueue(key,pose,reach)
	counts[key]=int(counts.get(key,0))+1


func _enqueue(key: String, xf: Transform3D, distance: int) -> void:
	var p:=xf.origin
	var group: String="%s_%d_%d" % [key,floori(p.x/28.),floori(p.z/28.)]
	if not _instances.has(group):
		_instances[group]={"mesh":_meshes[key],"poses":[],"end":distance}
	_instances[group].poses.append(xf)


func plant(key: String, pos: Vector3, yaw: float, size: float, distance:=108) -> void:
	if not _meshes.has(key):
		var root:=builder.spawn("MT_"+key,Vector3.ZERO,0,0,self)
		var pieces:=WorldBuilder.find_meshes(root)
		assert(pieces.size()==1)
		var mesh:=pieces[0].mesh.duplicate() as Mesh
		for i in mesh.get_surface_count():
			mesh.surface_set_material(i,pieces[0].get_active_material(i))
		_meshes[key]=mesh
		root.free()
	_enqueue(key,Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size),pos),distance)
	counts[key]=int(counts.get(key,0))+1


func rock(p: Vector3, size: Vector3, _tint: String) -> void:
	var s:=Vector3(size.x*1.67,size.y*1.84,size.z*1.77)
	var pose:=Basis(Vector3.UP,p.x*p.z)*Basis.from_scale(s)
	repeat_model("stone",Transform3D(pose,p-Vector3.UP*size.y*.44),54 if size.x>.4 else 29)


func stick(a: Vector3,b: Vector3,r: float,tint: String,taper:=1.) -> void:
	var key:="rail_"+tint+str(taper)
	if not _meshes.has(key):
		var mesh:=CylinderMesh.new()
		mesh.radial_segments=7
		mesh.rings=1
		mesh.height=1
		mesh.top_radius=taper
		mesh.bottom_radius=1
		mesh.material=paint(tint)
		_meshes[key]=mesh
	var orientation:=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	_enqueue(key,Transform3D(orientation*Basis.from_scale(Vector3(r,a.distance_to(b),r)),(a+b)*.5),65)


func flush() -> void:
	for key: String in _instances:
		var group: Dictionary=_instances[key]
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=group.mesh
		batch.instance_count=group.poses.size()
		for i in batch.instance_count:batch.set_instance_transform(i,group.poses[i])
		var stand:=MultiMeshInstance3D.new()
		stand.multimesh=batch
		stand.name=key.replace(".","_")
		stand.set_meta("module",key.get_slice("_",0))
		stand.visibility_range_end=group.end
		stand.visibility_range_end_margin=6
		if group.end<50:stand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(stand)
	_instances.clear()
	_meshes.clear()
