import bpy
import math
import sys
from mathutils import Vector, noise

shot, out, size = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
preferences = bpy.context.preferences.addons['cycles'].preferences
preferences.compute_device_type = 'METAL'
preferences.get_devices()
for device in preferences.devices:
    device.use = device.type == 'METAL'
scene.cycles.device = 'GPU'
scene.cycles.samples = 96
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = int(size)
scene.view_settings.view_transform = 'Standard'
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = out
world = scene.world = bpy.data.worlds.new('world')
world.use_nodes = True


def linear(code):
    values = [int(code[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in values), 1)


def sky(low, high, strength=1.0, start=0.45, end=0.75):
    nodes, links = world.node_tree.nodes, world.node_tree.links
    window, split, ramp = nodes.new('ShaderNodeTexCoord'), nodes.new('ShaderNodeSeparateXYZ'), nodes.new('ShaderNodeValToRGB')
    links.new(window.outputs['Window'], split.inputs[0])
    links.new(split.outputs['Y'], ramp.inputs[0])
    links.new(ramp.outputs[0], nodes['Background'].inputs[0])
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[0].color = start, linear(low)
    ramp.color_ramp.elements[1].position, ramp.color_ramp.elements[1].color = end, linear(high)
    nodes['Background'].inputs[1].default_value = strength


def paint(colour, rough=0.6, metal=0.0, coat=0.0, glow=0.0):
    made = bpy.data.materials.new('paint')
    made.use_nodes = True
    shader = made.node_tree.nodes['Principled BSDF']
    shader.inputs['Base Color'].default_value = linear(colour)
    shader.inputs['Roughness'].default_value = rough
    shader.inputs['Metallic'].default_value = metal
    shader.inputs['Coat Weight'].default_value = coat
    shader.inputs['Coat Roughness'].default_value = 0.04
    if glow:
        shader.inputs['Emission Color'].default_value = linear(colour)
        shader.inputs['Emission Strength'].default_value = glow
    return made


def place(mesh, look, location=(0, 0, 0), smooth=True):
    mesh.materials.append(look)
    for face in mesh.polygons:
        face.use_smooth = smooth
    thing = bpy.data.objects.new('thing', mesh)
    scene.collection.objects.link(thing)
    thing.location = location
    return thing


def ball(location, radius, look, squash=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=128, ring_count=64, radius=radius, location=location)
    thing = bpy.context.object
    thing.scale = squash
    thing.data.materials.append(look)
    bpy.ops.object.shade_smooth()
    return thing


def ground(height, look, across=400, span=24.0, depth=30.0, front=-6.0):
    points = []
    for row in range(across + 1):
        for column in range(across + 1):
            x, y = span * (column / across - 0.5), front + depth * row / across
            points.append((x, y, height(x, y)))
    wide = across + 1
    faces = [(r * wide + c, r * wide + c + 1, (r + 1) * wide + c + 1, (r + 1) * wide + c) for r in range(across) for c in range(across)]
    mesh = bpy.data.meshes.new('ground')
    mesh.from_pydata(points, [], faces)
    return place(mesh, look)


def lamp(kind, location, target, power, colour='ffffff', extent=1.0):
    data = bpy.data.lights.new('lamp', kind)
    data.energy, data.color = power, linear(colour)[:3]
    if kind == 'AREA':
        data.size = extent
    if kind == 'SUN':
        data.angle = math.radians(extent)
    thing = bpy.data.objects.new('lamp', data)
    scene.collection.objects.link(thing)
    thing.location = location
    thing.rotation_euler = (Vector(target) - Vector(location)).to_track_quat('-Z', 'Y').to_euler()


def look_from(location, target, lens):
    data = bpy.data.cameras.new('camera')
    data.lens = lens
    thing = bpy.data.objects.new('camera', data)
    scene.collection.objects.link(thing)
    thing.location = location
    thing.rotation_euler = (Vector(target) - Vector(location)).to_track_quat('-Z', 'Y').to_euler()
    scene.camera = thing


def dunes():
    sky('ff9a4d', '7d1f2a', 1.0, 0.4, 0.95)

    def height(x, y):
        bend = x + 2.2 * noise.noise(Vector((x * 0.12, y * 0.12, 3)))
        ridge = 1 - abs(math.sin(y * 0.42 + bend * 0.32))
        wind = 0.02 * math.sin((y + 0.5 * bend) * 13 + 3 * noise.noise(Vector((x * 0.5, y * 0.5, 0))))
        return 1.9 * ridge ** 1.6 * (0.55 + 0.45 * noise.noise(Vector((x * 0.15, y * 0.1, 7)))) + wind

    ground(height, paint('d9662b', 0.85), 700)
    ball((1.0, 40, 7.2), 6.6, paint('ffd9a0', glow=1.0))
    lamp('SUN', (-9, 6, 3.4), (0, 0, 0), 4.2, 'ffb070', 1.5)
    look_from((0, -8, 3.1), (0, 10, 2.6), 42)


def arches():
    sky('eef0ee', 'dfe6ea', 0.75)
    tones = ['f4ede2', 'e9d9c6', 'c9d6dc', 'f1e6d8', '9fb6c1']
    for step, tone in enumerate(tones):
        radius, thick, legs = 2.7 - step * 0.5, 0.5, 2.4
        outer = [(radius * math.cos(a), legs + radius * math.sin(a)) for a in (math.pi * i / 96 for i in range(97))]
        inner = [((radius - thick) * math.cos(a), legs + (radius - thick) * math.sin(a)) for a in (math.pi * i / 96 for i in range(97))]
        shape = [(radius, 0)] + outer + [(-radius, 0)], [(radius - thick, 0)] + inner + [(thick - radius, 0)]
        count, near, far = len(shape[0]), -0.1 + step * 0.42, 3.0
        points = [(x, y, z) for y in (near, far) for ring in shape for x, z in ring]
        faces = []
        for i in range(count - 1):
            a, b, c, d = i, i + 1, count + i, count + i + 1
            e = 2 * count
            faces += [(a, b, d, c), (a + e, c + e, d + e, b + e), (a, a + e, b + e, b), (c, d, d + e, c + e)]
        mesh = bpy.data.meshes.new('arch')
        mesh.from_pydata(points, [], faces)
        place(mesh, paint(tone, 0.9), smooth=False)
    ground(lambda x, y: 0, paint('efe4d5', 0.9), 4)
    ball((1.25, -1.15, 0.52), 0.52, paint('d9744a', 0.45))
    wall = bpy.data.meshes.new('wall')
    wall.from_pydata([(-20, 2.6, -1), (20, 2.6, -1), (20, 2.6, 20), (-20, 2.6, 20)], [], [(0, 1, 2, 3)])
    place(wall, paint('dfe6e8', 0.9))
    lamp('SUN', (-6, -6, 7), (0, 0, 0), 3.0, 'fff1dc', 0.6)
    look_from((0, -15, 2.7), (0, 0, 2.5), 78)


def ferry():
    sky('33406f', '070b1c', 1.0, 0.42, 0.9)

    def height(x, y):
        return 0.10 * noise.noise(Vector((x * 0.7, y * 1.6, 1))) + 0.045 * noise.noise(Vector((x * 2.2, y * 5, 5))) + 0.015 * noise.noise(Vector((x * 7, y * 14, 9)))

    ground(height, paint('0a1130', 0.09, 0.0, 1.0), 800, 60, 60, -8)
    ball((0.5, 50, 12.6), 5.4, paint('ffe9c8', glow=1.15))
    hull, lit = paint('0b0f22', 0.5), paint('ffc46b', glow=3.2)
    for x, z, wide, tall in ((-2.2, 0.42, 4.6, 0.5), (-2.3, 0.95, 3.5, 0.5), (-2.6, 1.42, 1.9, 0.42), (-3.0, 1.9, 0.36, 0.6)):
        bpy.ops.mesh.primitive_cube_add(size=1, location=(x, 16, z))
        bpy.context.object.scale = (wide, 1.2, tall)
        bpy.context.object.data.materials.append(hull)
    for z, first, last in ((0.98, -3.9, -0.7), (1.44, -3.4, -1.8)):
        x = first
        while x <= last:
            bpy.ops.mesh.primitive_cube_add(size=1, location=(x, 15.35, z))
            bpy.context.object.scale = (0.17, 0.06, 0.17)
            bpy.context.object.data.materials.append(lit)
            x += 0.31
    lamp('SUN', (2, 30, 9), (0, 0, 0), 0.5, 'ffe2b8', 2)
    look_from((0, -8, 2.1), (0, 16, 2.9), 48)


def moons():
    sky('b48cff', '1c0b4a', 1.0, 0.05, 1.0)
    ball((-0.35, 0, 0.1), 1.7, paint('6a35e8', 0.32, 0.0, 0.5))
    ball((1.25, -1.7, 1.0), 0.52, paint('f3ecff', 0.04, 1.0))
    ball((-1.45, -1.75, -0.95), 0.2, paint('ffb3e2', 0.25, 0.0, 0.6))
    lamp('AREA', (-4.5, -4, 4.5), (0, 0, 0), 620, 'ffc6ee', 3)
    lamp('AREA', (4.5, 2.5, -1.5), (0, 0, 0), 560, '6fd0ff', 3)
    look_from((0, -10, 0), (0, 0, 0), 78)


def cherries():
    sky('ff9ab8', 'ffc4d3', 1.0, 0.1, 0.9)
    red = paint('c20a24', 0.16, 0.0, 1.0)
    stalk = paint('4d7a2c', 0.5)
    spots = ((-0.85, 0, 0.82), (0.82, -0.25, 0.8))
    for spot in spots:
        ball(spot, 0.85, red, (1.04, 1.0, 0.96))
    for x, y, z in spots:
        curve = bpy.data.curves.new('stalk', 'CURVE')
        curve.dimensions, curve.bevel_depth, curve.bevel_resolution = '3D', 0.042, 8
        line = curve.splines.new('BEZIER')
        line.bezier_points.add(1)
        start, end = line.bezier_points
        start.co, start.handle_left, start.handle_right = (x, y, z + 0.74), (x, y, z), (x * 0.95, y, z + 1.7)
        end.co, end.handle_left, end.handle_right = (0.45, 0, 3.75), (0.15, 0, 3.2), (0.7, 0, 4.2)
        curve.materials.append(stalk)
        scene.collection.objects.link(bpy.data.objects.new('stalk', curve))
    floor = paint('ff8fb0', 0.4)
    nodes, links = floor.node_tree.nodes, floor.node_tree.links
    check, where = nodes.new('ShaderNodeTexChecker'), nodes.new('ShaderNodeTexCoord')
    check.inputs['Color1'].default_value, check.inputs['Color2'].default_value = linear('ff7fa6'), linear('fff0f2')
    check.inputs['Scale'].default_value = 1.1
    links.new(where.outputs['Object'], check.inputs['Vector'])
    links.new(check.outputs['Color'], nodes['Principled BSDF'].inputs['Base Color'])
    ground(lambda x, y: -0.0, floor, 4, 60, 40, -8)
    lamp('AREA', (-4, -4, 6), (0, 0, 1), 620, 'fff4f0', 2.2)
    lamp('AREA', (4, 1, 4), (0, 0, 1), 180, 'ffc0d8', 2)
    look_from((0, -11, 3.5), (0, 0, 2.2), 66)


{'dunes': dunes, 'arches': arches, 'ferry': ferry, 'moons': moons, 'cherries': cherries}[shot]()
bpy.ops.render.render(write_still=True)
