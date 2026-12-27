"""Blender render of the same painted collector used in the rubber grove."""
import sys
from pathlib import Path
import bpy
from mathutils import Vector
sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'rongwan'))
from workshop import MODELS, material, reset

reset()
bpy.ops.import_scene.gltf(filepath=str(MODELS/'MT_cup.glb'))
bpy.ops.mesh.primitive_cylinder_add(vertices=56,radius=.127,depth=.006,location=(0,0,.139))
bpy.context.object.data.materials.append(material('Fresh latex','fffcef'))
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.samples=20
scene.render.film_transparent=True
scene.render.resolution_x=scene.render.resolution_y=256
scene.render.resolution_percentage=100
scene.view_settings.view_transform='Standard'
scene.world=bpy.data.worlds.new('Clouds')
scene.world.color=(.94,.88,.98)
bpy.ops.object.light_add(type='SUN',rotation=(.43,-.69,-.22))
bpy.context.object.data.energy=2.25
bpy.ops.object.camera_add(location=(.35,-.99,.67))
camera=bpy.context.object
camera.data.type='ORTHO'
camera.data.ortho_scale=.328
camera.rotation_euler=(Vector((0,0,.105))-camera.location).to_track_quat('-Z','Y').to_euler()
scene.camera=camera
scene.render.filepath=str(MODELS.parent/'ui/icons/raw_latex.png')
bpy.ops.render.render(write_still=True)
