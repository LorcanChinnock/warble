import bpy, json, math, sys
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector

args = sys.argv[sys.argv.index('--') + 1:]
shot, out, width, height, samples, wallpaper = args[0], args[1], int(args[2]), int(args[3]), int(args[4]), (args[5] if len(args) > 5 else '')

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
preferences = bpy.context.preferences.addons['cycles'].preferences
preferences.compute_device_type = 'METAL'
preferences.get_devices()
for device in preferences.devices:
    device.use = device.type == 'METAL'
scene.cycles.device = 'GPU'
scene.cycles.samples = samples
scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = width, height
scene.view_settings.view_transform = 'Standard'
world = bpy.data.worlds.new('world')
scene.world = world
world.use_nodes = True
background = world.node_tree.nodes['Background']

def material(name, colour, metal=0.0, rough=0.4, coat=0.0, emit=None):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    shader = made.node_tree.nodes['Principled BSDF']
    shader.inputs['Base Color'].default_value = (*colour, 1)
    shader.inputs['Metallic'].default_value = metal
    shader.inputs['Roughness'].default_value = rough
    shader.inputs['Coat Weight'].default_value = coat
    shader.inputs['Coat Roughness'].default_value = 0.08
    if emit:
        texture = made.node_tree.nodes.new('ShaderNodeTexImage')
        texture.image = bpy.data.images.load(emit[0])
        made.node_tree.links.new(texture.outputs['Color'], shader.inputs['Emission Color'])
        shader.inputs['Emission Strength'].default_value = emit[1]
        shader.inputs['Base Color'].default_value = (0, 0, 0, 1)
        shader.inputs['Roughness'].default_value = 0.12
    return made

def linear(code):
    values = [int(code[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in values)

def outline(w, d, r, steps=14):
    points = []
    for cx, cy, start in ((w / 2 - r, d / 2 - r, 0), (-w / 2 + r, d / 2 - r, 90), (-w / 2 + r, -d / 2 + r, 180), (w / 2 - r, -d / 2 + r, 270)):
        for step in range(steps + 1):
            angle = math.radians(start + 90 * step / steps)
            points.append((cx + r * math.cos(angle), cy + r * math.sin(angle)))
    return points

def solid(name, points, z0, z1, bevel, look, parent=None, offset=(0, 0, 0), segments=5):
    n = len(points)
    vertices = [(x, y, z0) for x, y in points] + [(x, y, z1) for x, y in points]
    faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(look)
    thing = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(thing)
    thing.location = offset
    thing.parent = parent
    if bevel:
        modifier = thing.modifiers.new('bevel', 'BEVEL')
        modifier.width, modifier.segments, modifier.limit_method, modifier.angle_limit = bevel, segments, 'ANGLE', math.radians(50)
    for face in mesh.polygons:
        face.use_smooth = True
    smooth = thing.modifiers.new('normals', 'WEIGHTED_NORMAL')
    smooth.keep_sharp = True
    return thing

def light(location, target, size, power, colour=(1, 1, 1), size_y=None):
    data = bpy.data.lights.new('area', 'AREA')
    data.energy, data.size, data.color = power, size, colour
    if size_y:
        data.shape, data.size_y = 'RECTANGLE', size_y
    thing = bpy.data.objects.new('area', data)
    scene.collection.objects.link(thing)
    thing.location = location
    thing.rotation_euler = (Vector(target) - Vector(location)).to_track_quat('-Z', 'Y').to_euler()
    return thing

def camera(location, target, lens, fstop=None, focus=None, shift_y=0.0, roll=0.0):
    data = bpy.data.cameras.new('camera')
    data.lens, data.shift_y = lens, shift_y
    thing = bpy.data.objects.new('camera', data)
    scene.collection.objects.link(thing)
    thing.location = location
    turn = (Vector(target) - Vector(location)).to_track_quat('-Z', 'Y').to_euler()
    turn.rotate_axis('Z', roll)
    thing.rotation_euler = turn
    if fstop:
        data.dof.use_dof, data.dof.aperture_fstop, data.dof.focus_distance = True, fstop, (Vector(focus) - Vector(location)).length
    scene.camera = thing
    return thing

def laptop(tilt, body, strength):
    metal = material('metal', body, 1.0, 0.36)
    edge = material('edge', (0.0, 0.0, 0.0), 0.0, 0.5)
    edge.node_tree.nodes['Principled BSDF'].inputs['Specular IOR Level'].default_value = 0.0
    key = material('key', (0.012, 0.012, 0.014), 0.0, 0.5)
    well = material('well', tuple(v * 0.28 for v in body), 1.0, 0.5)
    pad = material('pad', tuple(v * 0.94 for v in body), 1.0, 0.28)
    solid('base', outline(3.12, 2.18, 0.14), 0.03, 0.135, 0.022, metal)
    solid('well', outline(2.74, 1.08, 0.05), 0.1352, 0.1362, 0, well, offset=(0, 0.36, 0))
    unit = 2.68 / 14.5
    for row in range(6):
        depth = unit * (0.56 if row == 5 else 0.9)
        y = -0.14 + row * unit * 0.965 - (0.03 if row == 5 else 0)
        sizes = [1.25, 1, 1, 1.25, 5.5, 1.25, 1, 1.15, 1.1] if row == 0 else {1: [2.35] + [1] * 10 + [2.15], 2: [1.9] + [1] * 11 + [1.6], 3: [1.6] + [1] * 12 + [0.9], 4: [1] * 13 + [1.5], 5: [1.04] * 13 + [0.98]}[row]
        total = sum(sizes)
        x = -1.34
        for size in sizes:
            span = 2.68 * size / total
            solid('key', outline(span - 0.028, depth - 0.02, 0.022, 4), 0.136, 0.156, 0.006, key, offset=(x + span / 2, y, 0), segments=2)
            x += span
    solid('pad', outline(1.28, 0.78, 0.05), 0.1352, 0.1366, 0, pad, offset=(0, -0.62, 0))
    hinge = bpy.data.objects.new('hinge', None)
    scene.collection.objects.link(hinge)
    hinge.location = (0, 1.05, 0.13)
    hinge.rotation_euler = (math.radians(tilt), 0, 0)
    solid('lid', outline(3.12, 2.1, 0.14), -0.055, 0.0, 0.016, metal, hinge, (0, 1.07, 0))
    solid('bezel', outline(3.075, 2.055, 0.125), 0.0, 0.004, 0.002, edge, hinge, (0, 1.07, 0))
    w, h = 2.94, 2.94 / 1.5455
    glass = solid('glass', outline(w, h, 0.075), 0.0045, 0.0052, 0, material('screen', (0, 0, 0), emit=(wallpaper, strength)), hinge, (0, 1.085, 0))
    layer = glass.data.uv_layers.new()
    for loop in glass.data.loops:
        x, y, _ = glass.data.vertices[loop.vertex_index].co
        layer.data[loop.index].uv = (x / w + 0.5, y / h + 0.5)
    return glass, w, h

def corners(glass, w, h, eye):
    bpy.context.view_layer.update()
    found = []
    for x, y in ((-w / 2, h / 2), (w / 2, h / 2), (w / 2, -h / 2), (-w / 2, -h / 2)):
        seen = world_to_camera_view(scene, eye, glass.matrix_world @ Vector((x, y, 0.0052)))
        found.append([round(seen.x, 5), round(1 - seen.y, 5)])
    with open(out.rsplit('.', 1)[0] + '.json', 'w') as file:
        json.dump(found, file)

scene.render.film_transparent = True
if shot in ('macro', 'macrolight'):
    bright = shot == 'macrolight'
    background.inputs[0].default_value = (0.9, 0.92, 0.96, 1) if bright else (0.02, 0.024, 0.035, 1)
    background.inputs[1].default_value = 0.92 if bright else 0.35
    glass, w, h = laptop(76, linear('d9dbdf' if bright else '8e9299'), 1.0)
    light((-5, 4.5, 3.4), (0, 1, 1.4), 1.2, 60 if bright else 420, (1, 1, 1) if bright else (0.72, 0.83, 1), 4)
    light((4.5, 3.4, 4.2), (0.8, 1.4, 1.8), 1.2, 40 if bright else 160, (1, 1, 1) if bright else (1, 0.8, 0.66))
    eye = camera((-1.75, -2.55, 1.95), (-0.28, 1.45, 1.62), 41, shift_y=0.02)
    eye.data.shift_x = -0.25
    corners(glass, w, h, eye)
elif shot in ('whole', 'wholelight'):
    bright = shot == 'wholelight'
    background.inputs[0].default_value = (0.9, 0.92, 0.96, 1) if bright else (0.05, 0.06, 0.08, 1)
    background.inputs[1].default_value = 0.92 if bright else 0.5
    glass, w, h = laptop(73, linear('d9dbdf' if bright else '8e9299'), 1.0)
    glass.data.materials[0].node_tree.nodes['Principled BSDF'].inputs['Specular IOR Level'].default_value = 0.0
    light((-4, 3.4, 4.4), (0, 0.2, 0.4), 2, 70 if bright else 330, (1, 1, 1) if bright else (0.72, 0.83, 1), 4)
    light((4, 3, 4), (0.4, 0, 0.4), 2, 50 if bright else 170, (1, 1, 1) if bright else (1, 0.8, 0.66))
    eye = camera((0, -22.6, 7.95), (0, 0.35, 0.89), 238)
    corners(glass, w, h, eye)
scene.render.filepath = out
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGBA'
bpy.ops.render.render(write_still=True)
