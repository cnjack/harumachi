class_name PoleGrip
extends SkeletonModifier3D
## Solve only the two arms. The imported seated lower body stays planted.
var grips: Array[Node3D]=[]


func _process_modification() -> void:
	var sk:=get_skeleton()
	if not sk or grips.size()!=2:return
	for i in 2:
		var side: String=".L" if i==0 else ".R"
		var palm:=LivingPose.bone(sk,"hand"+side)
		var goal:=sk.to_local(grips[i].global_position+Vector3.UP*.042)
		var fore:=LivingPose.bone(sk,"fore"+side)
		var arm:=LivingPose.bone(sk,"upper"+side)
		for n in 9:
			for joint: int in [fore,arm]:
				var xf:=sk.get_bone_global_pose(joint)
				var current:=xf.affine_inverse()*sk.get_bone_global_pose(palm).origin
				var target:=xf.affine_inverse()*goal
				if current.length()<.001 or target.length()<.001:continue
				var delta:=Quaternion(current.normalized(),target.normalized())
				sk.set_bone_pose_rotation(joint,sk.get_bone_pose_rotation(joint)*delta)
