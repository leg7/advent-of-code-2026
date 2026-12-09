package day_9

import "core:os"
import "core:log"
import "core:fmt"
import "core:strings"
import "core:testing"

@(test)
test_mainboard_conversion :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.allocator)

	for example in examples {
		broken := mainboard_from_string(example.broken)
		broken_str := string_from_mainboard(broken)
		testing.expect_value(t, broken_str, example.broken)

		repaired := mainboard_from_string(example.repaired)
		repaired_str := string_from_mainboard(repaired)
		testing.expect_value(t, repaired_str, example.repaired)
	}
}

// Trace :: enum {
// 	Obstruction = '#',
// 	Damaged = '.',
// 	Vertical = '|',
// 	Horizontal = '-',
// 	CornerF = 'F',
// 	Corner7 = '7',
// 	CornerL = 'L',
// 	CornerJ = 'J',
// }

Trace :: enum {
	Obstruction,
	Damaged,
	Vertical,
	Horizontal,
	CornerF,
	Corner7,
	CornerL,
	CornerJ,
}

rune_from_trace :: proc(t: Trace) -> rune {
	r: rune
	switch t {
	case .Obstruction: r = '#'
	case .Damaged:     r = '.'
	case .Vertical:    r = '|'
	case .Horizontal:  r = '-'
	case .CornerF:     r = 'F'
	case .Corner7:     r = '7'
	case .CornerL:     r = 'L'
	case .CornerJ:     r = 'J'
	case: log.errorf("Unknown trace %v", t)
	}

	return r
}

trace_from_rune :: proc(r: rune) -> Trace {
	trace: Trace
	switch r {
	case '#': trace = .Obstruction
	case '.': trace = .Damaged
	case '|': trace = .Vertical
	case '-': trace = .Horizontal
	case 'F': trace = .CornerF
	case '7': trace = .Corner7
	case 'L': trace = .CornerL
	case 'J': trace = .CornerJ
	case: log.errorf("Unknown char %v", r)
	}

	return trace
}

Trace_Set :: bit_set[Trace]
TRACES_ALL         :: Trace_Set{ .Obstruction, .Damaged, .Vertical, .Horizontal, .CornerF, .Corner7, .CornerL, .CornerJ }
TRACES_OPEN_LEFT   :: Trace_Set{ .Horizontal, .Corner7, .CornerJ, .Damaged }
TRACES_OPEN_RIGHT  :: Trace_Set{ .Horizontal, .CornerF, .CornerL, .Damaged }
TRACES_OPEN_BOTTOM :: Trace_Set{ .Vertical,   .CornerF, .Corner7, .Damaged }
TRACES_OPEN_TOP    :: Trace_Set{ .Vertical,   .CornerJ, .CornerL, .Damaged }

Mainboard :: struct {
	row_count, col_count: int,
	data: [][]Trace,
}

string_from_mainboard :: proc(m: Mainboard) -> string {
	sb: strings.Builder
	strings.builder_init_len_cap(&sb, len = 0, cap = m.row_count * (m.col_count + 1))

	for row in 0..<m.row_count-1 {
		for col in m.data[row] {
			fmt.sbprint(&sb, rune_from_trace(col))
		}
		fmt.sbprint(&sb, '\n')
	}

	for col in m.data[m.row_count-1] {
		fmt.sbprint(&sb, rune_from_trace(col))
	}

	return strings.to_string(sb)
}

// Parse input basically
mainboard_from_string :: proc(input: string) -> Mainboard {
	lines := strings.split_lines(input) or_else panic("Couldn't split input into lines")
	assert(len(lines) > 0)

	m := Mainboard {
		row_count = len(lines),
		col_count = len(lines[0]),
		data = make([][]Trace, len(lines)),
	}
	for row in 0..<m.row_count {
		m.data[row] = make([]Trace, m.col_count)
	}

	for l, li in lines {
		for c, ci in l {
			m.data[li][ci] = trace_from_rune(c)
		}
	}

	return m
}

mainboard_eq :: proc(a, b: Mainboard) -> bool {
	equal := a.row_count == b.row_count
	equal &= a.col_count == b.col_count
	if equal {
		for row in 0..<a.row_count {
			for col in 0..<b.col_count {
				equal &= a.data[row][col] == b.data[row][col]
			}
		}
	}

	return equal
}

@(test)
test_repair_example :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.allocator)

	for example in examples {
		broken_mainboard   := mainboard_from_string(example.broken)
		repaired_mainboard := mainboard_from_string(example.repaired)
		repair(&broken_mainboard)

		repaired_correctly := mainboard_eq(broken_mainboard, repaired_mainboard)
		testing.expect(t, repaired_correctly)
		if !repaired_correctly{
			log.errorf("Broken mainboard:\n%v\n\nAttempted repair mainboard:\n%v\n\nProperly repaired:\n%v", example.broken, string_from_mainboard(broken_mainboard), example.repaired)
		}
	}
}

mainboard_get :: proc(m: Mainboard, c: Coord) -> Trace {
	neighbor: Trace = ---

	if c.row < 0 || c.row >= m.row_count || c.col < 0 || c.col >= m.col_count {
		neighbor = .Obstruction
	} else {
		neighbor = m.data[c.row][c.col]
	}

	return neighbor
}

Coord :: struct {
	row, col: int
}

get_singleton :: proc(set: bit_set[$T]) -> T {
	assert(card(set) == 1)
	singleton: T
	for c in set {
		singleton = c
	}
	return singleton
}

repair :: proc(m: ^Mainboard) {
	stack := make([dynamic]Coord, m.row_count * m.col_count)
	processed := make(map[Coord]bool)

	loop := 0
	for changed := true ; changed; {
		changed = false
		loop += 1
		fmt.println(loop)

		for row in 0..<m.row_count {
			for col in 0..<m.col_count {
				trace := m.data[row][col]
				if trace == .Damaged {
					top    := mainboard_get(m^, Coord{ row-1, col })
					left   := mainboard_get(m^, Coord{ row,   col-1 })
					right  := mainboard_get(m^, Coord{ row,   col+1 })
					bottom := mainboard_get(m^, Coord{ row+1, col })

					top_open    := top    in TRACES_OPEN_BOTTOM
					left_open   := left   in TRACES_OPEN_RIGHT
					right_open  := right  in TRACES_OPEN_LEFT
					bottom_open := bottom in TRACES_OPEN_TOP

					new_trace := trace
					candidates := TRACES_ALL - {.Obstruction, .Damaged}
					if !top_open {
						candidates -= TRACES_OPEN_TOP
					}
					if !right_open {
						candidates -= TRACES_OPEN_RIGHT
					}
					if !bottom_open {
						candidates -= TRACES_OPEN_BOTTOM
					}
					if !left_open {
						candidates -= TRACES_OPEN_LEFT
					}

					if card(candidates) == 1 {
						m.data[row][col] = get_singleton(candidates)
						changed = true
					} else if !changed {
						if top == .Damaged {
							candidates -= TRACES_OPEN_TOP
						}
						if right == .Damaged {
							candidates -= TRACES_OPEN_RIGHT
						}
						if bottom == .Damaged {
							candidates -= TRACES_OPEN_BOTTOM
						}
						if left == .Damaged {
							candidates -= TRACES_OPEN_LEFT
						}

						if card(candidates) == 1 {
							m.data[row][col] = get_singleton(candidates)
							changed = true
						}
					}
				}
			}
		}
	}
}

@(test)
test_print_time_from_mainboard :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.allocator)

	for example in examples {
		m := mainboard_from_string(example.repaired)
		time := print_time_from_mainboard(m)
		testing.expect_value(t, example.print_time, time)
	}
}

print_time_from_trace_switch :: proc(t: Trace) -> int {
	time: int
	switch t {
	case .Damaged:     time = 0
	case .Obstruction: time = 0
	case .Vertical:    time = 2
	case .Horizontal:  time = 3
	case .CornerF:     time = 5
	case .Corner7:     time = 7
	case .CornerL:     time = 11
	case .CornerJ:     time = 13
	}
	return time
}

print_time_from_trace_lut :: proc(t: Trace) -> int {
	lut := #sparse [Trace]int {
		.Damaged      = 0,
		.Obstruction  = 0,
		.Vertical     = 2,
		.Horizontal   = 3,
		.CornerF      = 5,
		.Corner7      = 7,
		.CornerL      = 11,
		.CornerJ      = 13,
	}
	return lut[t]
}

print_time_from_mainboard :: proc(m: Mainboard) -> int {
	time: int
	for row in 0..<m.row_count {
		for col in 0..<m.col_count {
			position_factor := 1
			position_factor += 1000 * col
			position_factor += row
			time += print_time_from_trace_lut(m.data[row][col]) * position_factor
		}
	}
	return time
}

print_time :: proc {
	print_time_from_trace_switch,
	print_time_from_mainboard,
}

main :: proc() {
	context.logger = log.create_console_logger()
	context.allocator = context.temp_allocator
	defer free_all(context.allocator)

	data, err := os.read_entire_file_from_path("input.txt", context.allocator)
	assert(err == nil)

	input := string(data)

	m := mainboard_from_string(input)
	repair(&m)
	t := print_time(m)

	fmt.println(t)
}
