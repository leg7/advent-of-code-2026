package day_3

import "core:slice"
import "core:log"
import "core:strconv"
import "core:strings"
import "core:os"
import "core:testing"
import "core:fmt"

test_examples_in_directory :: proc(t: ^testing.T, directory_path: string, solve: proc(string) -> int) {
	defer free_all(context.temp_allocator)

	fis, err := os.read_all_directory_by_path(directory_path, context.temp_allocator)
	if err != nil {
			testing.fail_now(t, fmt.aprint("Could not read the directory: ", directory_path))
	}

	for f in fis {
		data, err := os.read_entire_file(f.fullpath, context.temp_allocator)
		if err != nil {
			testing.fail_now(t, fmt.aprint("Could not open example file ", f.fullpath))
		}

		separator := "\n\n"
		input, split_err := strings.split(string(data), separator, context.temp_allocator)
		if split_err != nil {
			testing.fail_now(t, fmt.aprint("Could not allocate split string slice for ", f.fullpath))
		}

		testing.expect(t, len(input) >= 2, fmt.aprintf("The example file %s could not be split by %s or is missing a component", f.fullpath, separator))

		squares_expected, ok := strconv.parse_int(input[0])
		if !ok {
			testing.fail_now(t, fmt.aprint("Could not convert the expected number of squares to an integer: ", input[0]))
		}

		for instance in input[1:] {
			squares_counted := solve(instance)
			testing.expectf(t, squares_counted == squares_expected, "Counted %d squares but expected %d for input \n%s", squares_counted, squares_expected, instance)
		}
	}
}

@(test)
solve_part_1_test_examples :: proc(t: ^testing.T) {
	test_examples_in_directory(t, "examples_part_1", solve_part_1)
}

@(test)
solve_part_2_test_examples :: proc(t: ^testing.T) {
	test_examples_in_directory(t, "examples_part_2", solve_part_2)
}

Tree :: struct {
	row, col: int
}

last :: proc(dynamic_slice: $T/[dynamic]$E) -> E {
	len := len(dynamic_slice)
	assert(len > 0)
	return dynamic_slice[len - 1]
}

solve_part_1 :: proc(input: string) -> (squares_counted: int) {
	context.allocator = context.temp_allocator

	trees_on_row := make(map[int][dynamic]^Tree)
	trees_on_col := make(map[int][dynamic]^Tree)
	trees := make([dynamic]Tree)

	row := 0
	col := 0
	for character in input {
		switch character {
		case '\n':
			row += 1
			col = 0
		case '#':
			append(&trees, Tree{ row = row, col = col })
			t := &trees[len(trees)-1]
			if !(row in trees_on_row) {
				trees_on_row[row] = make([dynamic]^Tree)
			}
			if !(col in trees_on_col) {
				trees_on_col[col] = make([dynamic]^Tree)
			}
			append(&trees_on_row[row], t)
			append(&trees_on_col[col], t)
			col += 1
		case '.':
			col += 1
		}

	}

	/*
		A square of trees will be defined by trees A, B, C, and D
		A---D
		|   |
		|   |
		|   |
		B---C

		The algorithm will walk all available trees, set them as A, search rightwards until a potential D tree is found, then search downwards until finding an equidistant B.
		If that is not possible we try finding an equidistant D again until we run out of options.

		if two equidistant trees to A are found we check if C exists.
	*/

	for a in trees {
		b_candidates := trees_on_col[a.col]
		d_candidates := trees_on_row[a.row]

		if a == last(b_candidates)^ || a == last(d_candidates)^ {
			continue
		}

		di := 0
		bi := 0
		square_length := 1

		d_search: for ; di < len(d_candidates); di += 1 {
			d := d_candidates[di]
			ad := d.col - a.col
			if ad < square_length {
				continue
			} else if ad > square_length {
				square_length = ad
			}

			for ; bi < len(b_candidates); bi += 1 {
				b := b_candidates[bi]
				ab := b.row - a.row
				if ab < square_length {
					continue
				} else if ab > square_length {
					square_length = ab
					continue d_search
				} else { // ab_distance == ad_distance
					for c in trees_on_row[b.row] {
						if c.col == d.col {
							squares_counted += 1
							break
						}
					}
				}
			}
		}
	}

	return squares_counted
}

manhattan_distance :: proc(a, b: Tree) -> int {
	return abs(b.col - a.col) + abs(b.row - a.row)
}

Vec2 :: struct {
	x, y: int
}

vector :: proc(a, b: Tree) -> Vec2 {
	return Vec2{ b.col - a.col, b.row - a.row }
}

vec2_rotate_90 :: proc(v: Vec2) -> Vec2 {
	return Vec2{ -v.y, v.x }
}

solve_part_2 :: proc(input: string) -> (squares_counted: int) {
	context.allocator = context.temp_allocator

	trees: [dynamic]Tree

	row := 0
	col := 0
	for character in input {
		switch character {
		case '\n':
			row += 1
			col = 0
		case '#':
			append(&trees, Tree{row, col})
			col += 1
		case '.':
			col += 1
		case:
			log.warnf("Unknown character in input %c at position (%d,%d), skipping", character, row, col)
			col += 1
		}
	}

	Square :: struct {
		a, b, c, d: Tree
	}
	squares: [dynamic]Square

	for a, ai in trees[:len(trees)-3] {
		candidates := trees[ai+1:]

		search: for b in candidates {
			if (b.col < a.col) {
				continue
			}

			v_ab := vector(a, b)
			v_bc := vec2_rotate_90(v_ab)
			c := Tree{ b.row + v_bc.y, b.col + v_bc.x }

			for c_candidate in candidates {
				if (c_candidate != c) {
					continue
				}

				v_cd := vec2_rotate_90(v_bc)
				d := Tree{ c.row + v_cd.y, c.col + v_cd.x }

				for d_candidate in candidates {
					if (d_candidate != d) {
						continue
					}

					squares_counted += 1
					continue search
				}
			}
		}
	}

	return squares_counted
}

main :: proc() {
	defer free_all(context.temp_allocator)
	data, err := os.read_entire_file("input.txt", context.temp_allocator)
	if err != nil {
		os.exit(1)
	}

	input := string(data)
	part_1 := solve_part_1(input)
	part_2 := solve_part_2(input)
	fmt.printf("%d %d\n", part_1, part_2)
}
