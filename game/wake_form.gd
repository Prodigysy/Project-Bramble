extends "res://game/cradle_mesh.gd"

const UP: Vector3 = Vector3.UP
const SIDE: Vector3 = Vector3.RIGHT
const FACE: Vector3 = Vector3.BACK

var coords: PackedVector2Array = PackedVector2Array()


func build(material: Material) -> ArrayMesh:
	if coords.is_empty():
		return super(material)
	var mesh: ArrayMesh = ArrayMesh.new()
	var data: Array = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = indices
	data[Mesh.ARRAY_TEX_UV] = coords
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,material)
	return mesh


func panel(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, uv: Rect2 = Rect2(0,0,1,1)) -> void:
	face(a,b,c,d,tint)
	coords.append(uv.position)
	coords.append(Vector2(uv.end.x,uv.position.y))
	coords.append(uv.end)
	coords.append(Vector2(uv.position.x,uv.end.y))


func beam(a: Vector3, b: Vector3, width: float, height: float, tint: Color) -> void:
	var direction: Vector3 = a.direction_to(b)
	if direction.is_zero_approx():
		return
	var z: Vector3 = direction.cross(UP if absf(direction.y) < 0.999 else FACE).normalized()
	box((a+b)*0.5, Vector3(a.distance_to(b),height,width),tint,Basis(direction,z.cross(direction),z))


func ring(pos: Vector3, radius: float, thickness: float, height: float, tint: Color, steps: int = 24) -> void:
	var outer: float = radius + thickness * 0.5
	var inner: float = radius - thickness * 0.5
	var dy: Vector3 = UP * height
	for i: int in steps:
		var a: Vector3 = SIDE.rotated(UP, -TAU*i/steps)
		var b: Vector3 = SIDE.rotated(UP, -TAU*(i+1)/steps)
		face(pos+a*inner+dy,pos+a*outer+dy,pos+b*outer+dy,pos+b*inner+dy,tint)
		face(pos+a*outer,pos+b*outer,pos+b*outer+dy,pos+a*outer+dy,tint.darkened(0.16))
		face(pos+a*inner,pos+a*inner+dy,pos+b*inner+dy,pos+b*inner,tint.darkened(0.25))


func viaduct(a: Vector3, b: Vector3, foot: float, curb: Color, flank: Color) -> void:
	var span: Vector3 = b-a
	if span.length_squared() < 0.05:
		return
	var out: Vector3 = span.normalized().cross(UP)
	var rise: float = minf(foot*0.77,span.length()*0.43)
	var root: Vector3 = (a+b)*0.5 - UP*foot
	var trim: Vector3 = out * 0.22
	var depth: Vector3 = -out * 0.46
	for index: int in 10:
		var p: float = PI*index/10.0
		var q: float = PI*(index+1)/10.0
		var x: Vector3 = root - span*0.5*cos(p) + UP*rise*sin(p)
		var y: Vector3 = root - span*0.5*cos(q) + UP*rise*sin(q)
		var high_x: Vector3 = x + UP*(a.y - x.y)
		var high_y: Vector3 = y + UP*(a.y - y.y)
		face(x, y, high_y, high_x, flank)
		face(x+trim, x+depth, y+depth, y+trim, flank.darkened(0.23))
		var extra_x: Vector3 = (x-root).normalized()*0.22
		var extra_y: Vector3 = (y-root).normalized()*0.22
		var color: Color = curb.darkened((index%3) * 0.046)
		face(x+trim, y+trim, y+trim+extra_y, x+trim+extra_x, color)
		face(x+trim+extra_x,y+trim+extra_y,y+extra_y,x+extra_x,color)
	for endpoint: Vector3 in [a,b]:
		rod(endpoint-UP*(foot+0.31),endpoint,0.39,0.27,flank,8)
		rod(endpoint-UP*0.47,endpoint,0.4,0.45,curb,8,true)


func column(base: Vector3, height: float, width: float, shaft: Color, trim: Color) -> void:
	var top: Vector3 = base+UP*height
	box(base+UP*0.16,Vector3(width*3.05,0.32,width*3.05),shaft)
	rod(base+UP*0.29,top,width,width*0.85,shaft,10,true)
	for i: int in 8:
		var ray: Vector3 = SIDE.rotated(UP,TAU*i/8.0)
		rod(base+UP*0.32+ray*width,top+ray*width*0.86,0.16*width,0.11*width,shaft.lightened(0.074),5)
	for dy: float in [0.35,0.51,height-0.44,height-0.25]:
		rod(base+UP*dy,base+UP*(dy+0.118),width*1.28,width*1.29,trim,10,true)
	box(top,Vector3(width*2.81,0.24,width*2.81),shaft.lightened(0.06))


func chain(a: Vector3, b: Vector3, slack: float, thick: float, tint: Color) -> void:
	var path: PackedVector3Array = PackedVector3Array()
	var widths: PackedFloat32Array = PackedFloat32Array()
	for i: int in 9:
		path.append(a.lerp(b, i/8.0) - UP*(sin(PI*i/8.0)*slack))
		widths.append(thick)
	tube(path,widths,tint,5)


func barrel(pos: Vector3, radius: float, height: float, oak: Color, iron: Color) -> void:
	rod(pos,pos+UP*height*0.5,radius*0.86,radius,oak,12,true)
	rod(pos+UP*height*0.5,pos+UP*height,radius,radius*0.86,oak,12,true)
	for t: float in [0.086,0.298,0.704,0.914]:
		rod(pos+UP*height*t,pos+UP*(height*t+0.054),radius*(1.022-0.27*absf(t-0.5)),radius*(1.022-0.27*absf(t-0.5)),iron,12,true)
	rod(pos+UP*height,pos+UP*(height+0.016),radius*0.746,radius*0.746,oak.darkened(0.12),12,true)


func crate(pos: Vector3, radius: float, turn: float, oak: Color, iron: Color) -> void:
	var basis: Basis = Basis(UP,turn)
	box(pos+UP*radius,Vector3.ONE*radius*1.98,oak.darkened(0.22),basis)
	for side: int in [-1,1]:
		for z: int in [-1,1]:
			var corner: Vector3 = pos + basis*Vector3(side*radius,0,z*radius)
			beam(corner,corner+UP*radius*2.0,0.08,0.08,oak)
		var edge: Vector3 = pos + basis.x * (side*radius)
		beam(edge-basis.z*radius,edge+basis.z*radius+UP*radius*2.0,0.068,0.095,oak)
		edge += UP*radius*2.0
		beam(edge-basis.z*radius,edge+basis.z*radius,0.11,0.06,iron)
		var front: Vector3 = pos + basis.z * (side*radius)
		beam(front-basis.x*radius,front+basis.x*radius+UP*radius*2.0,0.068,0.095,oak)
		front += UP*radius*2.0
		beam(front-basis.x*radius,front+basis.x*radius,0.11,0.06,iron)
	beam(pos+UP*2.0*radius-(basis.x+basis.z)*radius,pos+UP*2.0*radius+(basis.x+basis.z)*radius,0.099,0.074,oak)
