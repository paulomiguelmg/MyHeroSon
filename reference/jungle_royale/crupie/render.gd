extends "../seguranca/render.gd"

# Mesma iluminação e pós-processamento do Segurança, com enquadramento
# próprio. O baralho fica separado para acompanhar as duas mãos no jogo.
func _render() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not args[0].is_absolute_path() or args[0].get_extension() != "png" or FileAccess.file_exists(args[0]):
		push_error("Informe o caminho absoluto de um novo arquivo .png depois de --")
		quit(1)
		return
	var path = get_script().resource_path.get_base_dir().path_join("crupie.glb")
	var state := GLTFState.new()
	var doc := GLTFDocument.new()
	if doc.append_from_file(path, state) != OK:
		push_error("Falha ao abrir " + path)
		quit(1)
		return
	var studio := _studio()
	var camera := studio.get_child(0) as Camera3D
	camera.size = 2.48
	camera.position.x = 0
	var pivot := Node3D.new()
	studio.add_child(pivot)
	var model := doc.generate_scene(state) as Node3D
	pivot.add_child(model)
	var mesh := model.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var box := mesh.global_transform * mesh.get_aabb()
	pivot.scale = Vector3.ONE * (2.0 / box.size[box.size.max_axis_index()])
	model.position -= box.get_center()
	var rig := _material("crupie.gdshader")
	rig.set_shader_parameter("tex", mesh.get_active_material(0).albedo_texture)
	mesh.material_override = rig

	var finish := _finish()
	var sprite := finish.get_child(0) as Sprite2D
	var sheet := Image.create(1536, 1152, false, Image.FORMAT_RGBA8)
	for i in 12:
		var f := i / 11.0
		pivot.rotation_degrees.y = -57 + 16 * f
		rig.set_shader_parameter("reach", 0.16 * f)
		rig.set_shader_parameter("angle", -0.24 - 1.6 * f)
		rig.set_shader_parameter("other", 0.24 + 1.68 * f)
		await process_frame
		await RenderingServer.frame_post_draw
		var raw := studio.get_texture().get_image()
		raw.convert(Image.FORMAT_RGBA8)
		raw.fix_alpha_edges()
		raw.generate_mipmaps()
		sprite.texture = ImageTexture.create_from_image(raw)
		await process_frame
		await RenderingServer.frame_post_draw
		var im := finish.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.fix_alpha_edges()
		im.resize(384,384,Image.INTERPOLATE_LANCZOS)
		var bounds := im.get_used_rect()
		if not bounds.has_area() or not Rect2i(1,1,382,382).encloses(bounds):
			push_error("Quadro vazio ou cortado em %d" % i)
			quit(1)
			return
		sheet.blit_rect(im, Rect2i(0,0,384,384), Vector2i(i%4, floori(i/4.0))*384)
	var result := sheet.save_png(args[0])
	if result != OK:
		push_error(error_string(result))
	quit(result)
