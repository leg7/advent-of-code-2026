package day_9

Example :: struct {
	broken, repaired: string,
	print_time: int
}

examples := []Example {
	{
		broken = ```
		...#..
		......
		F...F.
		L..7..
		......
		...#..
		```,
		repaired = ```
		F-7#F7
		L.....
		F..JF.
		L..7..
		F.....
		L-J#LJ
		```,
		print_time = 290_521
	},
	{
		broken = ```
		..........
		.|.F..|...
		..|....-..
		...L.F-..J
		L...#...-.
		.....-...|
		..7#L..|..
		|.........
		..||..-.-.
		..........
		```,
		repaired = ```
		F7F-.....7
		|||F..|L..
		..||FJL-..
		...LJF-..J
		L..7#L..-7
		F..JF-.F7|
		|F7#L..|||
		|||F...JLJ
		||||..---7
		LJLJL----J
		```,
		print_time = 1_853_455,
	},
	{
		broken = ```
		F-7
		|#|
		L-J
		```,
		repaired = ```
		F-7
		|#|
		L-J
		```,
		print_time = 50_104
	}
}

