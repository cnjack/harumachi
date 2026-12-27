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


func trail_sign(value: String, pos: Vector3, yaw: float, width:=1.7, hue:="20605a") -> Node3D:
	var root:=Node3D.new()
	root.position=pos
	root.rotation.y=deg_to_rad(yaw)
	add_child(root)
	box(Vector3(0,.67,0),Vector3(.107,1.46,.11),"88532e",root)
	box(Vector3(0,1.26,0),Vector3(width+.07,.49,.112),"a5703f",root)
	box(Vector3(0,1.26,.052),Vector3(width,.414,.042),hue,root)
	box(Vector3(0,1.526,0),Vector3(width+.19,.065,.24),"713f29",root)
	for side in [-1.,1.]:
		box(Vector3(side*(width*.5-.1),1.26,.08),Vector3(.072,.072,.04),"f9b445",root).rotation.z=PI*.25
	letters(root,value,Vector3(0,1.26,.08),minf(.0058,(width-.38)/maxi(value.length(),1)/48))
	barrier(pos+Vector3.UP*.7,Vector3(.13,1.44,.13),WorldBuilder.L_BLOCK)
	return root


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


func rock(p: Vector3, size: Vector3, tint: String) -> void:
	var key:="stone_"+tint
	if not _meshes.has(key):
		var mesh:=SphereMesh.new()
		mesh.radial_segments=7
		mesh.rings=3
		mesh.height=2.
		mesh.radius=1.
		mesh.material=paint(tint)
		_meshes[key]=mesh
	_enqueue(key,Transform3D(Basis(Vector3.UP,p.x*p.z)*Basis.from_scale(size),p),63)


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
		stand.visibility_range_end=group.end
		stand.visibility_range_end_margin=6
		if group.end<50:stand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(stand)
	_instances.clear()
	_meshes.clear()
