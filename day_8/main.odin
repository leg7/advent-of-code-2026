package day_8

import "core:math"
import "core:os"
import "core:log"
import "core:fmt"
import "core:strconv"
import "core:strings"
import "core:testing"

example :: ```
Seed: abcde
Password start: 60
Password length: 8
```
part_2_offset :: 100_000_000_000_000

@(test)
test_parse_input :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.allocator)

	result := parse_input(example)
	expected := Parameter {
		seed = "abcde",
		password_start = 59,
		password_len = 8,
	}
	testing.expect_value(t, result, expected)
}

@(test)
test_solve_example_part_1 :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.allocator)

	param := parse_input(example)
	result := solve(param)
	testing.expect_value(t, result, `dceacbed`)
}

@(test)
test_solve_example_part_2 :: proc(t: ^testing.T) {
	context.allocator = context.temp_allocator
	defer free_all(context.allocator)

	param := parse_input(example)
	param.password_start += part_2_offset
	result := solve(param)

	testing.expect_value(t, result, `edebcaac`)
}


Parameter :: struct {
	seed: string,
	password_start, password_len: int
}

parse_input :: proc(input: string) -> Parameter {
	p: Parameter

	fields := strings.split(input, "\n")
	assert(len(fields) >= 3)

	seed_line := fields[0]
	seed_fields := strings.split(seed_line, ": ")
	assert(len(seed_fields) == 2)
	p.seed = seed_fields[1]

	password_start_line := fields[1]
	password_start_fields := strings.split(password_start_line, ": ")
	assert(len(password_start_fields) == 2)
	p.password_start = strconv.parse_int(password_start_fields[1]) or_else panic(fmt.aprintf("Couldn't convert %v to int", password_start_fields[1]))
	p.password_start -= 1 // To convert it to 0 based indexing

	password_len_line := fields[2]
	password_len_fields := strings.split(password_len_line, ": ")
	assert(len(password_len_fields) == 2)
	p.password_len = strconv.parse_int(password_len_fields[1]) or_else panic(fmt.aprintf("Couldn't convert %v to int", password_len_fields[1]))

	return p
}

// [start:end[
substr :: proc(seed: string, start, end: int) -> string {
	seed_len := len(seed)
	steps_required_lb := strlen_to_steps(seed_len, start+1)
	steps_required_ub := strlen_to_steps(seed_len, end)
	steps_span := steps_required_ub - steps_required_lb

	if steps_span == 0 && steps_required_lb == 0 {
		return seed[start:end]
	} else if steps_span == 0 { // && steps_required_ub > 0
		step_index_start := steps_to_strlen(seed_len, steps_required_lb - 1)
		step_index_end   := steps_to_strlen(seed_len, steps_required_lb)
		offset_in_step := start - step_index_start

		source_end := (steps_required_lb - 1) + steps_required_lb
		new_end := source_end - offset_in_step
		substr_len := end - start
		new_start := new_end - substr_len
		return strings.reverse(substr(seed, new_start, new_end))
	} else { // steps_span > 0
		substrs := make([]string, steps_span+1)

		step := steps_required_lb
		step_index := 0

		substr_start := start
		for index in start..=end {
			steps_required := strlen_to_steps(seed_len, index+1)
			if steps_required != step || index == end {
				substr_end := index
				substrs[step_index] = substr(seed, substr_start, substr_end)

				step_index += 1
				step += 1
				substr_start = index
			}
		}

		return strings.concatenate(substrs)
	}
}

solve :: proc(parameter: Parameter) -> string {
	seed_len := len(parameter.seed)
	end := parameter.password_start + parameter.password_len

	return substr(parameter.seed, parameter.password_start, end)
}

/*
	0 -> 8
	1 -> 9
	2 -> 11
	3 -> 14
	4 -> 18
	5 -> 23
	6 -> 29
	7 -> 36
	8 -> 44
	9 -> 53
	10 -> 63
	11 -> 73

	0 -> 0
	1 -> 1
	2 -> 3
	4 -> 7
	5 -> 13

	1 -> y
	2 -> y + 2
	3 -> y + 3
	f(1) -> f(0) + 1 ->


	f(x) = f(x-1) + x
	f(x) = f(x-2) + (x-1) + x
	f(x) = f(x-3) + (x-2) + (x-1) + x
	f(x) = f(x-4) + (x-3) + (x-2) + (x-1) + x
	f(5) = f(4) + 5
	f(5) = f(3) + 4 + 5
	f(5) = f(2) + 3 + 4 + 5
	f(5) = f(1) + 2 + 3 + 4 + 5
	f(5) = f(0) + 1 + 2 + 3 + 4 + 5
	f(5) =    0 + 1 + 2 + 3 + 4 + 5

	f(x) = x(x+1) / 2

	f(x) = 8 + (x(x+1) / 2)
	f(x, y) = y + (x(x+1) / 2)
	f(x, y) = y + ((x2 + x) / 2)

	I made this function so that I can calculate the inverse function to know how long of a str I need to generate to find the password
*/
steps_to_strlen :: proc(seed_len, steps: int) -> int {
	// assert(step > 0)
	generated_characters := ((steps*steps + steps) / 2)
	return seed_len + generated_characters
}

strlen_to_steps :: proc(seed_len, index: int) -> int {
	if index < seed_len {
		return 0
	}

	result := (math.sqrt(f32(8*index - 8*seed_len + 1)) - 1) / 2
	rounded := math.ceil(result)
	return int(rounded)
}

main :: proc() {
	context.logger = log.create_console_logger()
	context.allocator = context.temp_allocator
	defer free_all(context.allocator)

	data, err := os.read_entire_file_from_path("input.txt", context.allocator)
	assert(err == nil)

	input := string(data)
	parameter := parse_input(input)
	result_1 := solve(parameter)
	fmt.println(result_1)

	parameter.password_start += part_2_offset
	result_2 := solve(parameter)
	fmt.println(result_2)

	return
}
