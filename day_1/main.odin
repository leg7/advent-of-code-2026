package day_1

import "core:fmt"
import "core:os"
import "core:strings"
import "core:strconv"
import "core:slice"

mul :: proc(arr: []slice.Map_Entry(int, int)) -> (accumulator: int) {
	accumulator = 1
	for v in arr {
		accumulator *= v.key
	}
	return
}

main :: proc() {
	data, err := os.read_entire_file(os.stdin, context.allocator)
	defer delete(data)
	if err != nil {
		os.exit(1)
	}

	it := string(data)

	counter := make(map[int]int)
	defer delete(counter)

	for line in strings.split_lines_iterator(&it) {
		num, ok := strconv.parse_int(line)
		if !ok {
			fmt.eprintln("Error parsing input, value is not an integer: ", line)
			os.exit(2)
		}

		counter[num] += 1
	}

	entries, err2 := slice.map_entries(counter)
	defer delete(entries)
	if err2 != nil {
		fmt.eprintln(err)
		os.exit(3)
	}

	cmp :: proc(i, j: slice.Map_Entry(int, int)) -> slice.Ordering {
		if i.value > j.value {
			return .Greater
		} else if i.value < j.value {
			return .Less
		} else {
			return .Equal
		}
	}
	slice.reverse_sort_by_cmp(entries, cmp)

	top_3 := entries[:3]
	fmt.println("Top 3: ", mul(top_3))

	sub_3 := entries[len(entries)-3:]
	fmt.println("Sub 3: ", mul(sub_3))
}
