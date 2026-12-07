#+feature dynamic-literals
package day_7

import "core:os"
import "core:fmt"
import "core:log"
import "core:strconv"
import "core:testing"
import "core:text/scanner"

import "../lib"

example :: ```
A is at 10606,13707
B is +17,-161 from A
C is -91,+60 from D
E is at 10379,13888
G is +0,-0 from H
SHOVEL is between F and C
F is at 9960,13817
D is between E and B
```

@(test)
test_solve_example :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.allocator)

	answer :: lib.ivec2{ 10185, 13797 }

	testing.expect_value(t, solve(example), answer)
}

Instruction_Kind :: enum {
	Absolute,
	Relative,
	Between,
}

// Fat struct
Instruction :: struct {
	kind: Instruction_Kind,

	absolute_value: lib.ivec2,

	relative_offset: lib.ivec2,
	relative_to: string,

	between_a, between_b: string,
}

@(test)
test_parse_input :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.allocator)

	expected := map[string]Instruction {
		"A" = { kind = .Absolute, absolute_value = { 10_606, 13_707 } },
		"B" = { kind = .Relative, relative_to = "A", relative_offset = { 17, -161 } },
		"C" = { kind = .Relative, relative_to = "D", relative_offset = { -91, 60 } },
		"E" = { kind = .Absolute, absolute_value = { 10_379, 13_888 } },
		"G" = { kind = .Relative, relative_to = "H" },
		"SHOVEL" = { kind = .Between, between_a = "F", between_b = "C" },
		"F" = { kind = .Absolute, absolute_value = { 9_960, 13_817 } },
		"D" = { kind = .Between, between_a = "E", between_b = "B" },
	}

	actual := parse_input(example)

	for k, v in expected {
		actual_v := actual[k] or_else Instruction{}
		testing.expectf(t, v == actual_v, "Values for key %q do not match\nExpected: %#v\nGot: %#v", k, v, actual_v)
	}
}

expect :: proc(s: ^scanner.Scanner, tok_type: int) -> string {
	tok := int(scanner.scan(s))
	tok_text := scanner.token_text(s)
	assert(tok == tok_type, fmt.aprintf("Expected token %d but got %d for text: %q", scanner.Ident, tok, tok_text))
	return tok_text
}

consume_text :: proc(s: ^scanner.Scanner, expected_text: string) {
	tok := scanner.scan(s)
	tok_text := scanner.token_text(s)
	assert(tok_text == expected_text, fmt.aprintf("Expected text %q but got %q", expected_text, tok_text))
}

expect_int :: proc(s: ^scanner.Scanner) -> int {
	v_str := expect(s, scanner.Int)
	v, _ := strconv.parse_int(v_str)
	return v
}

parse_input :: proc(input: string) -> map[string]Instruction {
	s: scanner.Scanner
	scanner.init(&s, input)

	instructions := make(map[string]Instruction)

	for scanner.peek_token(&s) != scanner.EOF {
		current: Instruction

		subject := expect(&s, scanner.Ident)

		consume_text(&s, "is")

		if scanner.peek_token(&s) == '+' || scanner.peek_token(&s) == '-' {
			current.kind = .Relative

			// Parse x

			sign := scanner.scan(&s)

			current.relative_offset.x = expect_int(&s)

			if sign == '-' {
				current.relative_offset.x = -current.relative_offset.x
			}

			consume_text(&s, ",")

			// Parse y

			sign = scanner.scan(&s)

			current.relative_offset.y = expect_int(&s)

			if sign == '-' {
				current.relative_offset.y = -current.relative_offset.y
			}

			// Parse relative_to target

			consume_text(&s, "from")

			current.relative_to = expect(&s, scanner.Ident)
		} else {
			keyword := expect(&s, scanner.Ident)

			switch keyword {
			case "at":
				current.kind = .Absolute

				x := expect_int(&s)
				consume_text(&s, ",")
				y := expect_int(&s)
				current.absolute_value = lib.ivec2{ x, y }
			case "between":
				current.kind = .Between

				current.between_a = expect(&s, scanner.Ident)
				consume_text(&s, "and")
				current.between_b = expect(&s, scanner.Ident)
			}
		}

		instructions[subject] = current
	}

	return instructions
}

get_coord :: proc(target: string, instructions: map[string]Instruction) -> lib.ivec2 {
	instruction := instructions[target] or_else panic("Target doesn't exist in map")
	switch instruction.kind {
	case .Absolute:
		return instruction.absolute_value
	case .Relative:
		return get_coord(instruction.relative_to, instructions) + instruction.relative_offset
	case .Between:
		a := get_coord(instruction.between_a, instructions)
		b := get_coord(instruction.between_b, instructions)
		coord := (a + b) / 2
		return coord
	}
	return 0
}

solve :: proc(input: string) -> (shovel_coord: lib.ivec2) {
	instructions := parse_input(input)
	return get_coord("SHOVEL", instructions)
}

main :: proc() {
	context.logger = log.create_console_logger()
	context.allocator = context.temp_allocator
	defer free_all(context.allocator)

	data, err := os.read_entire_file_from_path("input.txt", context.allocator)
	assert(err == nil, "Could not read file input.txt")

	input := string(data)
	result := solve(input)

	fmt.printf("%d,%d", result.x, result.y)
}
