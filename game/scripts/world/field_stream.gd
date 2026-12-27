class_name FieldStream
extends Node3D
## A short shower of water or a handful of kernels. Each particle records the
## position of the moving outlet when it leaves, then follows its own arc.
var target:=Vector3.ZERO
var duration:=0.
var grains:=false
var start:=0.
var flight:=0.
var next:=0
var hit:=false
var launched:=0
var drops: Array[Dictionary]=[]
var kernels: Array[MeshInstance3D]=[]
var spray:=ImmediateMesh.new()
var foam:=StandardMaterial3D.new()

func prepare(task: String,goal: Vector3,seconds: float) -> void:
	target=goal
	duration=seconds
	grains=task in ["feed","bait"]
	flight=.77 if task=="bait" else (.46 if grains else .335)
	start=.382*seconds if grains else .324*seconds
	next=0
	if grains:
		for i in 12:
			var grain:=FieldProps.item(self,"grain",Vector3.ZERO,.017+i%3*.002)
			kernels.append(grain)
			grain.hide()
	else:
		var rain:=MeshInstance3D.new()
		rain.mesh=spray
		rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rain)
		foam.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		foam.vertex_color_use_as_albedo=true
		foam.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA

func _point(drop: Dictionary,u: float) -> Vector3:
	var a: Vector3=drop.a
	var b: Vector3=drop.b
	var time: float=drop.time
	return a.lerp(b,u)+Vector3.UP*(4.9*time*time*u*(1.-u))

func emit_at(elapsed: float,origin: Vector3) -> void:
	var last:=.545 if grains else .687
	var interval:=duration*(last-start/duration)/(kernels.size() if grains else 256)
	while start+next*interval<minf(duration*last,elapsed) and (not grains or next<kernels.size()):
		var angle:=next*2.39996
		var ring:=Vector3(cos(angle),0,sin(angle))*sqrt(fmod(next*.618,1.))
		var offset:=ring*(.21 if grains else .133)
		var release:=origin+ring*(.033 if grains else .019)
		drops.append({"a":release,"b":target+offset,"when":start+next*interval,"time":flight*(1.+.067*sin(next*1.7)),"index":next})
		next+=1
	launched=next
	if not grains:
		spray.clear_surfaces()
		if drops.is_empty():return
		spray.surface_begin(Mesh.PRIMITIVE_LINES,foam)
	var keep: Array[Dictionary]=[]
	var drawn:=false
	for drop: Dictionary in drops:
		var u: float=(elapsed-drop.when)/drop.time
		var i: int=drop.index
		if u>=1.:
			hit=true
			if grains:kernels[i].hide()
			continue
		keep.append(drop)
		if grains:
			kernels[i].visible=true
			kernels[i].global_position=_point(drop,u)
			kernels[i].rotation=Vector3(u*8.,i*1.76,u*4.)
		else:
			spray.surface_set_color(Color(.66,.92,1.,.9) if i%3 else Color(1.,1.,1.,.94))
			spray.surface_add_vertex(_point(drop,u))
			spray.surface_add_vertex(_point(drop,maxf(0.,u-.116)))
			drawn=true
	if not grains:
		if not drawn:
			spray.surface_add_vertex(target)
			spray.surface_add_vertex(target)
		spray.surface_end()
	drops=keep
