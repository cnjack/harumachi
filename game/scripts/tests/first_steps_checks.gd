extends RefCounted
## A fresh slot must allow a companion pair, with the rest visibly fallow.
func run(t: Node) -> void:
	var g:=GameState
	var scene: Node=t.main
	var saved:=g.to_dict().duplicate(true)
	var paused:=g.clock_paused
	g.new_game()
	g.clock_paused=true
	scene.refresh_plots()
	g.plots_changed.emit()
	var beds: Array=scene.world.harvest.beds
	var locked:=0
	var clean:=true
	for container: Array in [beds,scene.world.farm.plot_views.values(),scene.world.house.yard_plots.values(),scene.world.harvest.north.beds.values()]:
		for bed: PlotView in container:
			if g.plot_state(bed.pid)!="locked":continue
			locked+=1
			clean=clean and g.plots[bed.pid].crop=="" and not bed.glow.visible and not bed.weeds.visible and not bed.bed.visible
	t.check("FIRST","only two adjoining garden beds are open",locked==50 and g.plot_state("bed0")=="tilled" and g.plot_state("bed1")=="tilled",str(locked))
	t.check("FIRST","locked fields have no raised soil, weed props or harvest glow",clean)
	var hills: Node3D=scene.world.harvest.grain_rows
	t.check("FIRST","the rice flats and neighbouring crops stay fallow until their grants",not hills.visible and not scene.world.farm.neighbour_crops.visible and g.expand_farm()!="" and not g.plots.farm4.open)
	var lane:=scene.world.get_node("VillagePath0") as MeshInstance3D
	var branch:=scene.world.farm.get_node("FarmPath1") as MeshInstance3D
	var road:=branch.material_override as ShaderMaterial
	t.check("FIRST","the village and T-junction use continuous grass margins",road.get_shader_parameter("join_count")>0 and road.get_shader_parameter("verge_width")>.4 and lane.material_override.get_shader_parameter("verge_width")>.4 and beds[0].margin.visible)
	TerraceGarden.seed_box()
	var before:=g.count("seed_carrot")
	var minute:=g.minute
	TerraceGarden.work("bed3","sow","seed_carrot")
	var draft:=GardenPlan.check({"bed4":"carrot"})
	t.check("FIRST","locked beds refuse direct work and seed plans without a charge",g.plot_state("bed3")=="locked" and g.count("seed_carrot")==before and minute==g.minute and draft!="")
	var desk:=Vector3(VillageTeam.DESK.x,0,VillageTeam.DESK.y)
	VillageTeam.sign_card(desk,0)
	t.check("FIRST","a refused work card keeps the garden fallow",g.plot_state("bed5")=="locked")
	var old:=g.to_dict().duplicate(true)
	g.flags.harvests=1
	VillageTeam.sign_card(desk,0)
	t.check("FIRST","signing for the first harvest opens four more beds only",VillageTeam.stage()==1 and g.plots.bed5.open and beds[5].bed.visible and not g.plots.yard0.open and not g.plots.team0.open)
	var rice_ok:=hills.visible and hills.get_child_count()==7
	for batch: MultiMeshInstance3D in hills.get_children():
		rice_ok=rice_ok and batch.multimesh.mesh==FieldProps.mesh("CL_rice") and batch.multimesh.instance_count>=30 and batch.material_override.shader==preload("res://shaders/field_breeze.gdshader")
	t.check("FIRST","one signed card brings back the seven wind-responsive Rodin paddies",rice_ok)
	g.from_dict(g.to_dict().duplicate(true))
	t.check("FIRST","the grant survives reload",g.plot_state("bed5")=="tilled" and VillageTeam.stage()==1)
	for pid: String in TerraceGarden.BEDS:
		old.plots[pid].open=true
		old.plots[pid].tilled=true
	old.plots.bed5.merge({"crop":"carrot","days":2,"water":true},true)
	g.from_dict(old)
	t.check("FIRST","an older occupied garden keeps its original grants and growth",g.plots.bed5.open and g.plots.bed5.crop=="carrot" and g.plots.bed5.days==2 and g.plots.bed5.water and g.plots.bed3.open)
	var plot: PlotView=beds[4]
	g.plots.bed4.merge({"crop":"tomato","days":10},true)
	plot.refresh()
	var last:=PlotView.visitor
	PlotView.visitor=plot.global_position+Vector3(.34,0,0)
	var stem: Node3D=plot.crops.get_child(plot.crops.get_child_count()-3)
	var fruit: Node3D=plot.crops.get_child(plot.crops.get_child_count()-2)
	var before_stem:=stem.transform
	var socket:=stem.transform.affine_inverse()*fruit.transform
	g.clock_paused=false
	plot._sway(.08)
	var bends:=stem.position.distance_to(before_stem.origin)>.07
	var held:=socket.is_equal_approx(stem.transform.affine_inverse()*fruit.transform)
	plot.awaiting_contact=true
	plot._sway(.08)
	t.check("FIRST","a passing player bends a tomato at the root, with the socket intact and a stable picking pose",bends and held and before_stem.is_equal_approx(stem.transform))
	plot.awaiting_contact=false
	PlotView.visitor=last
	g.from_dict(saved)
	g.clock_paused=paused
	scene.refresh_plots()
	g.plots_changed.emit()
