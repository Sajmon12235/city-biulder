# Zmniejszona Ziemia. Gra liczy wszystko na płaskiej siatce, a tu (i w shaders/planet.gdshaderinc)
# płaskie współrzędne są nawijane na kulę. Środek mapy leży na górze kuli w punkcie (0,0,0).
extends RefCounted

const R := 45.0                          # musi być takie samo jak PR w planet.gdshaderinc
const CENTER := Vector3(0, -R, 0)

static func bend(f: Vector3) -> Vector3:
	var d := Vector2(f.x, f.z).length()
	if d < 0.0001: return f
	var u := Vector2(f.x, f.z)/d
	var a := d/R
	return Vector3(u.x*sin(a)*(R+f.y), cos(a)*(R+f.y) - R, u.y*sin(a)*(R+f.y))

# układ lokalny (prawo, góra, przód) w punkcie mapy, bez zniekształceń
static func frame(f: Vector3) -> Basis:
	var up := (bend(Vector3(f.x, 1, f.z)) - bend(Vector3(f.x, 0, f.z))).normalized()
	var x := bend(Vector3(f.x+0.05, 0, f.z)) - bend(Vector3(f.x-0.05, 0, f.z))
	x = (x - up*x.dot(up)).normalized()
	return Basis(x, up, x.cross(up))

static func place(f: Vector3) -> Transform3D:
	return Transform3D(frame(f), bend(f))

# pudełko obejmujące po zagięciu płaski prostopadłościan (do odsiewania niewidocznych obiektów)
static func bounds(from: Vector3, to: Vector3) -> AABB:
	var box := AABB(bend(from), Vector3.ZERO)
	for i in 5:
		for j in 5:
			for y in [from.y, to.y]:
				box = box.expand(bend(Vector3(lerpf(from.x, to.x, i/4.0), y, lerpf(from.z, to.z, j/4.0))))
	return box

# punkt mapy trafiony promieniem (x,z); Vector2(INF,INF) gdy promień mija kulę
static func pick(o: Vector3, dir: Vector3) -> Vector2:
	var m := o - CENTER
	var b := m.dot(dir)
	var disc := b*b - (m.length_squared() - R*R)
	if disc < 0.0 or -b - sqrt(disc) < 0.0: return Vector2(INF, INF)
	var q := (m + dir*(-b - sqrt(disc)))/R
	var flat_ := Vector2(q.x, q.z)
	if flat_.length() < 0.000001: return Vector2.ZERO
	return flat_.normalized()*acos(clampf(q.y, -1.0, 1.0))*R
