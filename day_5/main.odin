package day_5

import "core:os"
import "core:fmt"
import "core:strings"
import "core:strconv"
import "core:log"
import "core:slice"
import "core:testing"

example :: "[9] [*9] [/2] [1->9] [oct] [bksp]"

@(test)
test_solve_part_1 :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.temp_allocator)

	result := solve_part_1(example)
	testing.expect_value(t, result, 4_268)
}

@(test)
test_solve_part_2 :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.temp_allocator)

	result := solve_part_2(example)
	testing.expect_value(t, result, 35_332_647)
}

@(test)
test_parse_operations :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.temp_allocator)

	ops := parse_operations(example)
	expected_ops := []Operation{
		Operation_Binary { operator = .Append, right_operand = 9 },
		Operation_Binary { operator = .Mul, right_operand = 9 },
		Operation_Binary { operator = .Div, right_operand = 2 },
		Operation_Replace { old = 1, new = 9 },
		Operation_Unary.Oct,
		Operation_Unary.Back,
	}

	testing.expect_value(t, len(ops), len(expected_ops))

	for index in 0..<len(ops) {
		testing.expect_value(t, ops[index], expected_ops[index])
	}
}

Operator_Binary :: enum {
	Nop,
	Mul,
	Div,
	Append,
}

Operation_Binary :: struct {
	operator: Operator_Binary,
	right_operand: int
}

Operation_Unary :: enum {
	Nop,
	Oct,
	Back,
}

Operation_Replace :: struct {
	old, new: int
}

Operation :: union {
	Operation_Binary, Operation_Unary, Operation_Replace
}

parse_operations :: proc(input: string) -> (operations: [dynamic]Operation) {
	context.allocator = context.temp_allocator

	State :: enum {
		Start,
		Unary,
		Binary,
		Replace,
		End,
	}
	state := State.End

	string_from_state :: proc(s: State) -> string {
		switch s {
		case .Start:   return "Start"
		case .Unary:   return "Unary"
		case .Binary:  return "Binary"
		case .Replace: return "Replace"
		case .End:     return "End"
		}
		return ""
	}

	op_binary_builder: Operation_Binary
	op_replace_builder: Operation_Replace
	string_builder := strings.builder_make_len(3)

	for character in input {
		switch character {
		case '[':
			state = .Start
			op_binary_builder = {}
			op_replace_builder = {}
			strings.builder_reset(&string_builder)
		case ']':
			switch state {
			case .Unary:
				op_string := strings.to_string(string_builder)
				op_unary: Operation_Unary
				if op_string == "oct" {
					op_unary = .Oct
				} else if op_string == "bksp"{
					op_unary = .Back
				} else {
					log.fatalf("Unkown unary operation %s, aborting", op_string)
					return operations
				}

				append(&operations, op_unary)
			case .Binary:
				if op_binary_builder.operator == .Nop {
					op_binary_builder.operator = .Append
				}
				append(&operations, op_binary_builder)
			case .Replace:
				append(&operations, op_replace_builder)
			case .Start, .End:
				log.fatalf("Malformed input, cannot transition from state %s to state %s", string_from_state(state), string_from_state(.End) )
				return operations
			}

			state = .End
		case '*':
			state = .Binary
			op_binary_builder.operator = .Mul
		case '/':
			state = .Binary
			op_binary_builder.operator = .Div
		case '0'..='9':
			digit, _ := strconv.digit_to_int(character)
			#partial switch state {
			case .Start:
				op_binary_builder.right_operand = digit
				op_replace_builder.old = digit
				state = .Binary
			case .Binary:
				op_binary_builder.right_operand = digit
				op_replace_builder.old = digit
			case .Replace:
				op_replace_builder.new = digit
			case:
				log.fatalf("Cannot be in state %s while reading a digit %c", string_from_state(state), character)
				return operations
			}
		case '-':
			state = .Replace
		case '>':
			if state != .Replace {
				log.fatalf("Cannot read > while not in Replace state")
				return operations
			}
		case ' ', '\n', '\r':
			continue
		case 'a'..='z':
			state = .Unary
			fmt.sbprintf(&string_builder, "%c", character)
		case:
			log.errorf("Invalid character %c, ignoring", character)
		}
	}

	return operations
}

octal_from_decimal :: proc(decimal: int) -> int {
	assert(decimal >= 0)

	m := 1
	o := 0

	for q := decimal; q != 0; q /= 8 {
		r := q % 8
		o += m * r
		m *= 10
	}

	return o
}

@(test)
test_octal_from_decimal :: proc(t: ^testing.T) {
	ivec2 :: struct {
		x, y: int
	}

	decimal_octal := []ivec2 {
		{ 0, 0 },
		{ 1, 1 },
		{ 7, 7 },
		{ 8, 10 },
		{ 9, 11 },
		{ 23, 27 },
		{ 15_815, 36_707 },
	}

	for v in decimal_octal {
		octal_conversion := octal_from_decimal(v.x)
		testing.expect_value(t, octal_conversion, v.y)
	}
}

operation_apply :: proc(op: Operation, value: int) -> (new_value: int) {
	new_value = value

	switch t in op {
	case Operation_Binary:
		binary_op := op.(Operation_Binary)
		switch binary_op.operator {
		case .Mul:
			new_value *= binary_op.right_operand
		case .Div:
			new_value /= binary_op.right_operand
		case .Append:
			new_value *= 10
			new_value += binary_op.right_operand
		case .Nop:
			log.fatalf("Illegal Nop operation found in operations table, check your parse_operation function for a mistake")
			return 0
		}
		case Operation_Unary:
			unary_op := op.(Operation_Unary)
			switch unary_op {
			case .Oct:
				new_value = octal_from_decimal(value)
			case .Back:
				new_value /= 10
			case .Nop:
				log.fatalf("Illegal Nop operation found in operations table, check your parse_operation function for a mistake")
				return 0
			}
			case Operation_Replace:
				// I should just do this with math instead of allocating strings and walking through them
				replace_op := op.(Operation_Replace)
				old := fmt.tprint(replace_op.old)
				new := fmt.tprint(replace_op.new)
				value_str := fmt.tprint(value)
				value_str_replaced, _ := strings.replace(value_str, old, new, -1)
				new_value, _ = strconv.parse_int(value_str_replaced)
	}

	return new_value
}

solve_part_1 :: proc(input: string) -> int {
	operations := parse_operations(input)

	op_1_candidates: [dynamic]Operation
	op_2_candidates: [dynamic]Operation

	for op in operations {
		switch t in op {
		case Operation_Binary:
			binary_op := op.(Operation_Binary)
			if binary_op.operator == .Append {
				append(&op_1_candidates, binary_op)
			}
			append(&op_2_candidates, binary_op)
		case Operation_Unary:
			unary_op := op.(Operation_Unary)
			if unary_op != .Back {
				append(&op_2_candidates, op)
			}
		case Operation_Replace:
			replace_op := op.(Operation_Replace)
			if replace_op.old == 0 {
				append(&op_1_candidates, op)
			}
			append(&op_2_candidates, op)
		}
	}

	possible_values := make(map[int]bool)

	for op_1 in op_1_candidates {
		a := operation_apply(op_1, 0)

		for op_2 in op_2_candidates {
			b := operation_apply(op_2, a)

			for op_3 in operations {
				value := operation_apply(op_3, b)
				possible_values[value] = true
			}
		}
	}

	sum := 0
	for value in possible_values {
		sum += value
	}

	return sum
}

solve_part_2_rec :: proc(value: int, operations: []Operation, values_found: ^map[int]bool) {
	for op in operations {
		new_value := operation_apply(op, value)
		if new_value / 10_000 > 0 {
			new_value = value
		}
		if new_value in values_found {
			continue
		} else {
			values_found[new_value] = true
		}
		solve_part_2_rec(new_value, operations, values_found)
	}
}

solve_part_2 :: proc(input: string) -> int {
	operations := parse_operations(input)

	possible_values := make(map[int]bool)
	possible_values[0] = true
	solve_part_2_rec(0, operations[:], &possible_values)

	sum := 0
	for value in possible_values {
		sum += value
	}

	return sum
}

main :: proc() {
	context.logger = log.create_console_logger()
	defer free_all(context.temp_allocator)

	data, err := os.read_entire_file_from_path("input.txt", context.temp_allocator)
	if err != nil {
		log.fatal("Could not read file input.txt")
		os.exit(1)
	}

	input := string(data)
	result := solve_part_1(input)
	result_2 := solve_part_2(input)
	fmt.printf("%d %d", result, result_2)
}
