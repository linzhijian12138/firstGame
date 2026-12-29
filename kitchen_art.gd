extends RefCounted

# 每个字符是一格像素，背包、冰箱和灶台共用图标。
const PALETTE := {"#":"43273a","w":"fffbdf","s":"abd5dd","b":"43829a","t":"267067","g":"72bd4b","l":"d1ed66","r":"ec5033","d":"b73532","o":"ff9440","y":"ffda60","p":"e87791","a":"efb176","u":"ae643c"}
const PIXELS := {
	"apple": ["...##...##...", "...#u###g#...", "....#ulgg#...", "..###u###....", ".#roo#orr##..", "#rowrrrrrrd#.", "#rwyrrrrrrd#.", "#orrrrrrrrd#.", "#rrrrrrrrdd#.", ".#rrrrrrdd#..", ".#drrddddd#..", "..###..###..."],
	"tomato": ["......##.....","..##.#g#.##..","..#l#lg#lg#..","..##ggggt##..",".#oo#g#rrrd#.","#owrrrrrrrrd#","#oyrrrrrrrrd#","#rrrrrrrrrrd#","#rrrrrrrrrdd#",".#rrrrrrddd#.","..##ddddd##..","....#####...."],
	"egg": ["....####....","...#wwww#...","..#wwwwwa#..",".#wwwwwwwa#.",".#wwwwwwwa#.","#wwwwwwwwaa#","#wwwwwwwwaa#","#wwwwwwwaaa#",".#wwwwwaau#.",".#aaaaaauu#.","..##uuu###..","....###....."],
	"milk": ["..######....","..#bbss#....",".#wwww#s#...","#wwwwww#b#..","#ssssss#bb#.","#sbwbbs#bb#.","#swwwbs#bb#.","#sbbbbs#bb#.","#ssssss#bb#.","#wwwwww#ss#.","#swwwws#bs#.","##########.."],
	"herb": ["........##..","....##.#lg#.","...#lg#lg#..","...#gg#gt###","..#llggt#gg#","..#gggt#gt#.","..#ggt#gt#..",".#wwgtgg#...",".#sw#gt#....","#sw#wg#.....","#s#sw#......",".####......."],
	"rice": ["..##..##....",".#aa##aa#...","..#uuuu#....","..#yyyy#....",".#auuuua#...","#aaaawaaa#..","#aawwwwaa#..","#awwwwwau#..","#aaawwuuu#..","#uaaaauuu#..","#uuuuuuuu#..",".########..."],
	"flower": ["...##.##....","..#ww#ww#...",".##wwwww##..","#wwyyyywww#.","#wwyoyywww#.",".##wwwws##..","..#ws#ws#...","...##g##.##.","..##.g###g#.","..#glgggg#..","...##g###...",".....g......"],
	"soap": ["..##....##..",".#sw#..#sw#.","..##.##.##..","....#sw#....","..######....",".#wwpppp##..","#wpppppppp#.","#ppppppppp#.","#sppppppps#.","#bsssssssb#.",".#bbbbbbb#..","..#######..."],
	"towel": ["..########..",".#wwwwwwws#.","#wwwwwwwss#.","#sbbbbbbss#.","#swwwwwwss#.","#swwwwwwss#.","#swwwwwwss#.","#sbbbbbbss#.","#swwwwwwss#.","#ssssssssb#.",".#########.."],
	"juice": [".........##.",".......##r#.",".......#r#..",".#######r##.","#wwwwwwwwww#",".#yoyyyoyo#.",".#oyoyyyoo#.",".#owyyoyoo#.","..#oyoyoo#..","..#oooyoo#..","..#ssssss#..","...######..."],
	"fried": [".....#...#....","....#...#.....","...##yy##.....","..#ywgowy###..",".#gyoyywygyy#.","#yyyyowyyogyw#","#wwwwwwwwwwww#",".#swwwwwwwss#.",".#bsbbbsbbsb#.","..#bssssssb#..","...##bbbb##...","....######...."],
	"soup": ["...#....#.....","....#....#....","..##########..",".#oyyywrryyo#.","#orgywrrrryyo#","#ooorrryooryo#","#wwwwwwwwwwww#",".#swwwwwwwss#.",".#bsbbbsbbsb#.","..#bssssssb#..","...##bbbb##...","....######...."],
	"porridge": ["...........##.","..........#u#.","..########u#..",".#wwaawwwua#..","#wwwwwwawwaww#","#awwwwawwawwa#","#wwwwwwwwwwww#",".#swwwwwwwss#.",".#bsbbbsbbsb#.","..#bssssssb#..","...##bbbb##...","....######...."]
}
static var cached := {}

static func icon(id: String) -> Texture2D:
	if cached.has(id):
		return cached[id]
	var image := Image.create(16,16,false,Image.FORMAT_RGBA8)
	var rows: Array = PIXELS[id]
	for y in rows.size():
		for x in rows[y].length():
			var cell: String = rows[y][x]
			if cell != ".":
				image.set_pixel(x+1,y+2,Color(PALETTE[cell]))
	cached[id] = ImageTexture.create_from_image(image)
	return cached[id]

static func show_icon(parent: Node, id: String, x: float, y: float, pixels: float) -> TextureRect:
	var image := TextureRect.new()
	image.position = Vector2(x,y)
	image.size = Vector2.ONE * pixels
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.texture = icon(id)
	parent.add_child(image)
	return image
