extends RefCounted

## Amber faces in a polished seam. Only the cut faces take an image. The
## spalled caps, stepped returns and exposed veins remain opaque stone.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")

static func build(s: Shapes, root: Node3D, sky: VoxelAmbience, w: float, d: float, look: Dictionary) -> void:
	var h := float(look.get("height",3.4))
	var palette: Array = look["colors"]
	var rng := Shapes.spot_rng(root.position, 22)
	var gloss := ShaderMaterial.new()
	gloss.shader = preload("res://presentation/voxel/shaders/polished_seam.gdshader")
	if sky != null:
		sky.walker_materials.append(gloss)
	s.compact[root] = true
	for column: int in 15:
		var pitch := w/15
		var height := h*(1.0 - 0.072*maxi(0,absi(column-7)-3))*rng.randf_range(0.88,1.07)
		var depth := d*rng.randf_range(0.89,1.05)
		var p := Vector3(pitch*(column-7.0),0,0)
		var last := 0.0
		for layer: int in 9:
			var top := height*(layer+1)/9.0
			var reach := depth*rng.randf_range(0.84,0.98)
			var hex := String(palette[rng.randi()%palette.size()])
			s.box(root,p+Vector3(0,(last+top)*0.5,(reach-depth)*0.5),Vector3(pitch,top-last,reach),hex)
			if layer in [0,7] or rng.randf()<0.11:
				s.box(root,p+Vector3(0,top,reach-depth*0.5),Vector3(pitch,0.04,0.057),"ffcd77:gloss")
			last=top
		# Recesses around the polished panels and a stair of broken rock
		# tying the seam into the high ground behind it.
		for i: int in 5:
			var rise := height*rng.randf_range(0.79,1.18)
			var back := p+Vector3(0,rise*0.5,-(0.33+i*0.38)*d)
			s.box(root,back,Vector3(pitch+0.003,rise,d*0.42),String(palette[(column+i)%palette.size()]))
			if i==0:
				s.box(root,back+Vector3(0,rise*0.5,0),Vector3(pitch,0.08,d*0.4),"857443")
		for chip: int in rng.randi_range(1,4):
			var foot := p+Vector3(rng.randf_range(-pitch*0.45,pitch*0.45),0.075,depth*0.49)
			s.box(root,foot,Vector3(pitch*0.62,rng.randf_range(0.2,0.5),0.21),String(palette[chip]))
		var face := MeshInstance3D.new()
		var pane := QuadMesh.new()
		pane.size = Vector2(pitch*0.991, height*0.71)
		face.mesh = pane
		face.position=p+Vector3(0,height*0.41,depth*0.5+0.006)
		face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		face.material_override=gloss
		root.add_child(face)
