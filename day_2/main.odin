package day_2

import "core:os"
import "core:fmt"

Color :: enum i8 {
	Red,
	Orange,
	Yellow,
	Green,
	Blue,
	Violet,
}

distance :: proc(a, b: Color) -> i8 {
	if a < b {
		return i8(b - a)
	} else {
		return i8(len(Color)) - i8(a) + i8(b)
	}
}

/*
   A lazier solution would've been to simply sort the input by our color order
   to get the longest possible path and then feed it to part 1's algorithm to
   count the max distance. However the complexity of that solution would've
   been n*log(n) + n compared to n + 5.

   It would've been simpler but less efficient
 */
solve :: proc(input: string) -> (distance_traveled: int, longest_possible_distance: int) {
	occurrences : [Color]int

	current_color := Color.Red
	occurrences[current_color] += 1

	for char in input {
		next_color: Color = ---
		switch char {
		case 'r': next_color = .Red
		case 'o': next_color = .Orange
		case 'y': next_color = .Yellow
		case 'g': next_color = .Green
		case 'b': next_color = .Blue
		case 'v': next_color = .Violet
		case '\n', '\r':
			continue
		case:
			fmt.eprintln("Character with no corresponding color found in input: ", char)
			fmt.eprintln("Aborting")
			os.exit(2)
		}

		occurrences[next_color] += 1
		distance_traveled += int(distance(current_color, next_color))
		current_color = next_color
	}

	// Part 2

	longest_possible_distance += (occurrences[.Red] - 1) * len(Color)
	current_color = .Red
	for next_color_index := len(Color) - 1; next_color_index != int(Color.Red); next_color_index -= 1 {
		next_color := Color(next_color_index)
		next_color_occurrences := occurrences[next_color]

		if next_color_occurrences == 0 {
			continue
		}

		longest_possible_distance += int(distance(current_color, next_color))
		longest_possible_distance += (next_color_occurrences - 1) * len(Color)
		current_color = next_color
	}

	return distance_traveled, longest_possible_distance
}

main :: proc() {
	data, err := os.read_entire_file("input.txt", context.allocator)
	if err != nil {
		fmt.eprintln("Error reading file, aborting")
		os.exit(1)
	}

	input := string(data)

	fmt.eprintln(solve(input))
}
