package lib

ivec2 :: struct {
	x, y: int
}

vector :: proc(a, b: ivec2) -> ivec2 {
	return ivec2{ b.x - a.x, b.y - a.y }
}

ivec2_rot_90 :: proc(v: ivec2) -> ivec2 {
	return ivec2{ v.y, -v.x }
}

ivec2_rot_180 :: proc(v: ivec2) -> ivec2 {
	return ivec2{ -v.x, -v.y }
}

ivec2_rot_270 :: proc(v: ivec2) -> ivec2 {
	return ivec2{ -v.y, v.x }
}

ivec2_mirror_x :: proc(v: ivec2) -> ivec2 {
	return ivec2{ -v.x, v.y }
}

ivec2_mirror_y :: proc(v: ivec2) -> ivec2 {
	return ivec2{ v.x, -v.y }
}

