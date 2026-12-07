package day_6

import "core:strings"
import "core:fmt"
import "core:os"
import "core:log"
import "core:strconv"
import "core:testing"

@(test)
test_solve_example :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.allocator)

	example := ```
	7-8
	6-9,8
	1-4,6
	5-7,6,2
	9-2,4
	3-1
	8-3
	```

	result := solve(&example)
	testing.expect_value(t, result, 6)
}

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

solve :: proc(input: ^string) -> (id: int) {
	// - Parse the input

	neighbors_of := make(map[int][dynamic; 4]int)

	for line in strings.split_lines_iterator(input) {
		split, err := strings.split(line, "-")
		if err != nil {
			log.fatalf("Could not allocate buffer to split the string\n")
			os.exit(2)
		}

		assert(len(split) == 2)

		node, ok := strconv.parse_int(split[0])
		assert(ok)

		neighbor_nodes_str, err2 := strings.split(split[1], ",")
		for neighbor_str in neighbor_nodes_str {
			neighbor, ok := strconv.parse_int(neighbor_str)
			assert(ok)

			a := neighbors_of[node]
			al := append(&a, neighbor)
			assert(al != 0)
			neighbors_of[node] = a

			b := neighbors_of[neighbor]
			bl := append(&b, node)
			assert(bl != 0)
			neighbors_of[neighbor] = b
		}
	}

	for n, nn in neighbors_of {
		log.debugf("%d -> %d", n, nn)
	}

	// - Allocate the grid

	corner_node: int
	corner_node_found := false
	edge_node_count := 0
	for node, neighbors in neighbors_of {
		if len(neighbors) == 2 {
			corner_node_found = true
			corner_node = node
		} else if len(neighbors) == 3 {
			edge_node_count += 1
		}
	}
	assert(corner_node_found)

	grid_len := edge_node_count / 4 + 2
	assert(grid_len % 2 != 0)

	grid := make([][]int, grid_len)
	for index in 0..<grid_len {
		grid[index] = make([]int, grid_len)
	}

	// - Fill the grid

	grid[0][0] = corner_node
	grid[0][1] = neighbors_of[corner_node][0]
	grid[1][0] = neighbors_of[corner_node][1]

	// -- Fill the first row

	for col in 1..<grid_len-1 {
		current_node := grid[0][col]
		left_neighbor := grid[0][col-1]

		right_neighbor: int
		right_neighbor_found := false
		for n in neighbors_of[current_node] {
			if n != left_neighbor && len(neighbors_of[n]) < 4 {
				right_neighbor = n
				right_neighbor_found = true
				break
			}
		}
		assert(right_neighbor_found)

		grid[0][col+1] = right_neighbor
	}

	// -- Fill in the first column

	for row in 1..<grid_len-1 {
		current_node := grid[row][0]
		top_neighbor := grid[row-1][0]

		bottom_neighbor: int
		bottom_neighbor_found := false
		for n in neighbors_of[current_node] {
			if n != top_neighbor && len(neighbors_of[n]) < 4 {
				bottom_neighbor = n
				bottom_neighbor_found = true
				break
			}
		}

		grid[row+1][0] = bottom_neighbor
	}

	// -- Fill the other rows

	for row in 1..<grid_len {
		for col in 0..<grid_len-1 {
			current_node  := grid[row][col]
			top_neighbor := grid[row-1][col]
			top_right_neighbor := grid[row-1][col+1]

			right_neighbor: int
			right_neighbor_found := false
			outer: for n in neighbors_of[current_node] {
				if n == top_neighbor {
					continue
				}

				for nn in neighbors_of[top_right_neighbor] {
					if n == nn {
						right_neighbor = n
						right_neighbor_found = true
						break outer
					}
				}
			}
			if !right_neighbor_found {
				x := 1
				assert(right_neighbor_found)
			}

			grid[row][col+1] = right_neighbor
		}
	}

	middle_index := grid_len / 2
	middle := grid[middle_index][middle_index]

	// - Part 2
	// I'm kinda brute forcing this but it works *shrug*

	id1_grid_coord, id2_grid_coord, id3_grid_coord, id2026_grid_coord: ivec2

	for row in 0..<grid_len {
		for col in 0..<grid_len {
			switch grid[row][col] {
			case 1: id1_grid_coord = ivec2{ row, col }
			case 2: id2_grid_coord = ivec2{ row, col }
			case 3: id3_grid_coord = ivec2{ row, col }
			case 2026: id2026_grid_coord = ivec2{ row, col }
			}
		}
	}

	id1_abs_coord := ivec2{ 47, 30 }
	id2_abs_coord := ivec2{ 29, 59 }
	id3_abs_coord := ivec2{ 56, 35 }

	// cv -> correct_vector
	// av -> actual_vector

	cv_1_2 := vector(id1_abs_coord, id2_abs_coord)
	cv_2_3 := vector(id2_abs_coord, id3_abs_coord)
	cv_3_1 := vector(id3_abs_coord, id1_abs_coord)

	av_1_2 := vector(id1_grid_coord, id2_grid_coord)
	av_2_3 := vector(id2_grid_coord, id3_grid_coord)
	av_3_1 := vector(id3_grid_coord, id1_grid_coord)

	av_1_2026 := vector(id1_grid_coord, id2026_grid_coord)
	cv_1_2026 := av_1_2026

	avs := []ivec2{ av_1_2, av_2_3, av_3_1 }
	cvs := []ivec2{ cv_1_2, cv_2_3, cv_3_1 }

	cv := cv_2_3
	av := av_2_3

	done := false
	attempts := 0
	for !done {
		switch cv {
		case av:
			log.info("Nothing to do")
			done = true
		case ivec2_rot_90(av):
			log.info("90d right rot")
			cv_1_2026 = ivec2_rot_90(cv_1_2026)
			done = true
		case ivec2_rot_180(av):
			log.info("180d rot")
			cv_1_2026 = ivec2_rot_180(cv_1_2026)
			done = true
		case ivec2_rot_270(av):
			log.info("90d left rot")
			cv_1_2026 = ivec2_rot_270(cv_1_2026)
			done = true
		case ivec2_mirror_x(av):
			log.info("horizontal flip")
			cv_1_2026 = ivec2_mirror_x(cv_1_2026)
			done = true
		case ivec2_mirror_y(av):
			log.info("vert flip")
			cv_1_2026 = ivec2_mirror_y(cv_1_2026)
			done = true
		case:
			log.info("Couldn't correct orientation")
			log.info("Attempting to flip the grid and then rotate it")
			switch attempts {
			case 0:
				log.info("X flip")
				av = ivec2_mirror_x(av)
				cv_1_2026 = ivec2_mirror_x(cv_1_2026)
			case 1:
				log.info("Y flip")
				av = ivec2_mirror_x(av)
				cv_1_2026 = ivec2_mirror_x(cv_1_2026)
				av = ivec2_mirror_y(av)
				cv_1_2026 = ivec2_mirror_y(cv_1_2026)
			case 2:
				log.info("XY flip")
				av = ivec2_mirror_x(av)
				cv_1_2026 = ivec2_mirror_x(cv_1_2026)
			case:
				assert(false)
			}
			attempts += 1
		}
	}

	coord_2026 := ivec2{ id1_abs_coord.x + cv_1_2026.x, id1_abs_coord.y + cv_1_2026.y }
	log.infof("2026 (%d, %d)", coord_2026.x, coord_2026.y)

	return middle
}

main :: proc() {
	// context.logger = log.create_console_logger()
	context.allocator = context.temp_allocator
	defer free_all(context.allocator)

	data, err := os.read_entire_file_from_path("input.txt", context.allocator)
	if err != nil {
		log.errorf("Could not read input.txt file")
		os.exit(1)
	}

	input := string(data)
	result := solve(&input)
	// fmt.println(result)
}
