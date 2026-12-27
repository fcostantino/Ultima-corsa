extends SceneTree
# Bake opaque street geometry into spatial tiles for frustum culling on mobile.
func _initialize():
	for key in ["A0","G0","A1","G1","A2","G2","prize","barrier","tram","shade"]:
		var bytes:=FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://../work/milano_sorgenti/"+key+".bin"))
		assert(bytes.size()>0)
		var data:=bytes.to_float32_array()
		var groups:={}
		for j in range(0,data.size(),72):
			var block:=floori(data[j+4]/48.) if key[0] in ["A","G"] else 0
			if not groups.has(block):groups[block]=[]
			groups[block].append(j)
		var scene:=Node3D.new()
		scene.name="District"
		for block in groups:
			var verts:=PackedVector3Array()
			var uv:=PackedVector2Array()
			var uv2:=PackedVector2Array()
			var colors:=PackedColorArray()
			for j in groups[block]:
				for i in range(j,j+72,12):
					verts.append(Vector3(data[i],data[i+1],-data[i+2]))
					uv.append(Vector2(data[i+9],data[i+10]))
					uv2.append(Vector2(data[i+3],data[i+4]))
					colors.append(Color(data[i+6],data[i+7],data[i+8],data[i+11]/255.))
			var ar:=[]
			ar.resize(Mesh.ARRAY_MAX)
			ar[Mesh.ARRAY_VERTEX]=verts
			ar[Mesh.ARRAY_TEX_UV]=uv
			ar[Mesh.ARRAY_TEX_UV2]=uv2
			ar[Mesh.ARRAY_COLOR]=colors
			var mesh:=ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
			var part:=MeshInstance3D.new()
			part.mesh=mesh
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.name="Chunk_"+str(block)
			scene.add_child(part)
			part.owner=scene
		var packed:=PackedScene.new()
		var status:=packed.pack(scene)
		assert(status==OK)
		var err:=ResourceSaver.save(packed,"res://milano/"+key+".scn",ResourceSaver.FLAG_COMPRESS)
		assert(err==OK)
		scene.free()
	print("BAKED")
	quit()
