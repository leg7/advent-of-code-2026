package day_11

import "core:slice"
import "core:fmt"
import "core:os"
import "core:log"
import "core:testing"
import "core:text/scanner"
import "core:strconv"

example_program :: ```
acc = acc + 48 if acc < 460
acc = 1538 - acc
acc = 2109 - acc if acc > 1055
acc = acc + 513
acc = acc + -8 if acc > 1554
acc = 3937 - acc
acc = 4773 - acc if acc > 2385
acc = acc + 1 if acc > 2380
acc = 4765 - acc if acc < 2382
acc = acc + -1 if acc < 2384
acc = 4769 - acc if acc < 2385
acc = acc + -359
```

example_input :: 2026

Condition :: enum {
	None,
	GreaterThan,
	LessThan,
}

Instruction_Kind :: enum {
	Accumulate,
	Subtract,
}

Instruction :: struct {
	kind: Instruction_Kind,
	operand: int,
	condition: Condition,
	condition_operand: int,
}

expect_ident :: proc(s: ^scanner.Scanner) {
	tok := scanner.scan(s)
	assert(tok == scanner.Ident)
}

read_int :: proc(s: ^scanner.Scanner) -> int {
	sign := 1
	tok := scanner.scan(s)
	if tok == '-' {
		sign = -1
		tok = scanner.scan(s)
	}

	assert(tok == scanner.Int)
	operand_text := scanner.token_text(s)
	x, _ := strconv.parse_int(operand_text)
	return x * sign
}

read_ident :: proc(s: ^scanner.Scanner) -> string {
	expect_ident(s)
	t := scanner.token_text(s)
	return t
}

consume_ident :: proc(s: ^scanner.Scanner, text: string) {
	t := read_ident(s)
	assert(t == text)
}

consume_char :: proc(s: ^scanner.Scanner, char: rune) {
	tok := scanner.scan(s)
	assert(tok == char)
}

parse_program :: proc(program: string) -> [dynamic]Instruction {
	s: scanner.Scanner
	scanner.init(&s, program)

	instructions: [dynamic]Instruction

	for scanner.peek_token(&s) != scanner.EOF {
		ins: Instruction

		consume_ident(&s, "acc")
		consume_char(&s, '=')

		if scanner.peek_token(&s) == scanner.Ident {
			ins.kind = .Accumulate
			consume_ident(&s, "acc")
			consume_char(&s, '+')
			ins.operand = read_int(&s)
		} else {
			ins.kind = .Subtract
			ins.operand = read_int(&s)

			consume_char(&s, '-')
			consume_ident(&s, "acc")
		}

		if scanner.peek(&s) != '\n' && scanner.peek_token(&s) != scanner.EOF {
			consume_ident(&s, "if")
			consume_ident(&s, "acc")

			condition := scanner.scan(&s)
			switch condition {
			case '<': ins.condition = .LessThan
			case '>': ins.condition = .GreaterThan
			case: panic("")
			}

			ins.condition_operand = read_int(&s)
		}

		append(&instructions, ins)
	}

	return instructions
}

@(test)
test_parse_program :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.temp_allocator)

	expected := []Instruction {
		{ .Accumulate, 48,   .LessThan,    460 },
		{ .Subtract,   1538, .None,        0 },
		{ .Subtract,   2109, .GreaterThan, 1055 },
		{ .Accumulate, 513,  .None,        0 },
		{ .Accumulate, -8,   .GreaterThan, 1554 },
		{ .Subtract,   3937, .None,        0 },
		{ .Subtract,   4773, .GreaterThan, 2385 },
		{ .Accumulate, 1,    .GreaterThan, 2380 },
		{ .Subtract,   4765, .LessThan,    2382 },
		{ .Accumulate, -1,   .LessThan,    2384 },
		{ .Subtract,   4769, .LessThan,    2385 },
		{ .Accumulate, -359, .None,        0 },
	}

	program := parse_program(example_program)

	testing.expect_value(t, len(program), len(expected))

	for index in 0..<len(expected) {
		testing.expect_value(t, program[index], expected[index])
	}
}

@(test)
test_item_from_location :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.temp_allocator)

	program := parse_program(example_program)
	actual := item_from_location(program, example_input)
	expected :: 3545
	testing.expect_value(t, actual, expected)
}

item_from_location :: proc(program: [dynamic]Instruction, location_id: int) -> (item_id: int) {
	acc := location_id

	for instruction in program {
		execute: bool = ---
		switch instruction.condition {
		case .None:        execute = true
		case .LessThan:    execute = acc < instruction.condition_operand
		case .GreaterThan: execute = acc > instruction.condition_operand
		}

		if execute {
			switch instruction.kind {
			case .Accumulate: acc += instruction.operand
			case .Subtract:   acc = instruction.operand - acc
			}
		}
	}

	return acc
}

Range :: struct {
	lb, ub: int
}

locations_from_item :: proc(program: [dynamic]Instruction, item_id: int) -> [dynamic]Range {
	ys := [dynamic]Range{}
	xs := [dynamic]Range{}
	xs_compressed := [dynamic]Range{}
	append(&ys, Range{ item_id, item_id })

	#reverse for instruction in program {
		for &y in ys {
			assert(y.lb <= y.ub)

			x: Range = ---
			switch instruction.kind {
			case .Accumulate:
				x.lb = y.lb - instruction.operand
				x.ub = y.ub - instruction.operand
			case .Subtract:
				x.lb = instruction.operand - y.lb
				x.ub = instruction.operand - y.ub
				if x.lb > x.ub {
					x.lb, x.ub = x.ub, x.lb
				}
			}

			switch instruction.condition {
			case .None:
				append(&xs, x)
			case .LessThan:
				if x.lb < instruction.condition_operand {
					if x.ub >= instruction.condition_operand {
						x.ub = instruction.condition_operand - 1
					}
					append(&xs, x)
				}

				if y.ub >= instruction.condition_operand {
					if y.lb <= instruction.condition_operand {
						y.lb = instruction.condition_operand
					}
					append(&xs, y)
				}
			case .GreaterThan:
				if x.ub > instruction.condition_operand {
					if x.lb <= instruction.condition_operand {
						x.lb = instruction.condition_operand + 1
					}
					append(&xs, x)
				}

				if y.lb <= instruction.condition_operand {
					if y.ub >= instruction.condition_operand {
						y.ub = instruction.condition_operand
					}
					append(&xs, y)
				}
			}
		}

		slice.sort_by_cmp(xs[:], proc(a, b: Range) -> slice.Ordering {
			if a.lb <= b.lb {
				return .Less
			} else {
				return .Greater
			}
		})

		assert(len(xs) > 0)
		compressing := xs[0]
		for index in 1..<len(xs) {
			candidate := xs[index]
			assert(candidate.lb >= compressing.lb)

			if compressing.ub >= candidate.lb - 1 { // fuse with candidate
				if compressing.ub < candidate.ub {
					compressing.ub = candidate.ub
				}
			} else {
				append(&xs_compressed, compressing)
				compressing = candidate
			}
		}
		append(&xs_compressed, compressing)

		xs, xs_compressed = xs_compressed, xs
		clear(&xs_compressed)

		ys, xs = xs, ys
		clear(&xs)
	}

	xs = ys
	return xs
}

count_from_ranges :: proc(ranges: []Range) -> int {
	count := 0
	for r in ranges {
		count += r.ub - r.lb + 1
	}
	return count
}

expected_ranges :: []Range {
	Range { 412, 412 },
	Range { 415, 416 },
	Range { 421, 424 },
	Range { 429, 430 },
	Range { 433, 433 },
	Range { 438, 438 },
	Range { 441, 442 },
	Range { 447, 450 },
	Range { 455, 456 },
	Range { 459, 460 },
	Range { 463, 464 },
	Range { 469, 472 },
	Range { 477, 478 },
	Range { 481, 481 },
	Range { 486, 486 },
	Range { 489, 490 },
	Range { 495, 498 },
	Range { 503, 504 },
	Range { 507, 507 },
}

@(test)
test_count_from_ranges :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.temp_allocator)

	count := count_from_ranges
	testing.expect_value(t, count_from_ranges(expected_ranges), 40)
}

@(test)
test_location_from_item :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.temp_allocator)

	program := parse_program(example_program)
	actual := locations_from_item(program, example_input)
	testing.expect(t, slice.equal(actual[:], expected_ranges))
}

main :: proc() {
	context.logger = log.create_console_logger()
	context.allocator = context.temp_allocator
	defer free_all(context.temp_allocator)

	data, err := os.read_entire_file_from_path("input.txt", context.allocator)
	assert(err == nil)

	input := string(data)
	program := parse_program(input)

	part_1 := item_from_location(program, 2026)

	locations := locations_from_item(program, 2026)
	count := count_from_ranges(locations[:])

	fmt.println(part_1, count)
}
