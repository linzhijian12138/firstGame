# 罐头历险记 · 美术记录

## 角色与城镇

标题画面 `assets/town/first_day.png` 为这版游戏生成的像素风插画。罐头戴着青绿色监听耳机，有一头蓝紫色短发。游戏里的短外套、工牌和橘色挎包延续了主菜单的配色。

`tools/dots.gd` 提供像素绘图方法。`portraits.gd` 绘制角色，`scenery.gd` 绘制镇上道路、树篱、花草和建筑，`office_art.gd` 绘制流影传媒的内部与办公道具。图集已经随源码提交。需要调整美术时，在工程根目录运行下面的命令。第一条会重写这些脚本生成的 PNG 文件，第二条重新导入。

```powershell
& $Godot --headless --path . --script res://tools/bake.gd
& $Godot --headless --path . --import
```

`$Godot` 指向 Godot 4.7.2 控制台程序。脚本按固定种子作画。主菜单插画、原有住宅家具和手机素材不在这套生成脚本里。

每个人物占 `assets/town/crew.png` 的五行，每帧 32 × 36。每行前四列为待机表情，后八列为步态。正面、斜前、正侧、斜后和背面结合水平翻转组成八个方向。人物行顺序对应 `story/people.gd` 中的 NAMES。玩家动画使用 `assets/player_frames.tres`，头像、地图标签和其余角色共用同一套图。

柚子穿着虎斑连帽衫。头像 assets/town/yuzu.png 由玩家提供，story/people.gd 只取照片区域。对话和地图缩略图使用多级纹理过滤。大老吴的坐姿、鱼竿、鱼漂、钓凳和收音机由 errands/fishing.gd 按像素绘制。

龙师傅、玛茜和大老吴沿用玩家提供的头像作为设计参考。下方保留相册和街边道具的早期制作记录。从 1.4.2 起，手机外框、头像和按钮保留像素风。照片和视频单独显示原有颜色和细节，按 F 切换到等高大图。

## 柚子倒地

第四拳的收尾在 `errands/knockdown.gd`。柚子的头和帽子取自现有图集，手脚和衣服按倒地姿势绘制。地面影子独立于身体旋转。罐头走近后，从嘴的位置发出液滴，沿弧线落在柚子身旁。

`assets/audio` 下的 `tumble.wav`、`spit.wav` 和 `splat.wav` 分别对应摔倒、吐气和落地溅开。用 `& $Godot --headless --path . --script res://tools/chase_sfx.gd` 可以重新合成这三个短音效，之后重新导入即可。

## 龙师傅的相册

使用内置图像生成工具制作六张图集，每张包含四幅独立的 3∶2 横幅照片。照片里的人物均为虚构的中国成年女性。参考照片仅供把握构图、光线和氛围，未随项目分发。游戏按照片编号读取年龄和回复，离线即可运行。

在 `errands/phone.gd` 中，每格原始大小为 768 × 512，横边各留 6 像素、竖边各留 4 像素，预览画幅为 756 × 504。六张图集按无损模式导入。相册缩略图用多级纹理缩小，预览和大图沿用同一区域。驴踢的竖屏视频从玩家提供的 MP4 按 544 × 960、每秒 29 帧重新转为 Theora，保留现有 Vorbis 声轨。每次生成使用下面的共用提示词，后面接上各组自己的提示词。

### 共用提示词

> Use case: photorealistic-natural. Produce ONE precise 1536 × 1024 borderless photographic contact sheet for an in-game gallery. Exactly TWO columns by TWO rows of four different landscape 3:2 photographs, all cells exactly 768 × 512. Hard straight joins exactly at the horizontal and vertical midlines, zero padding, no white lines, no gutters. No letters, captions, watermarks, branding or graphics. Each quadrant is a separately photographed scene featuring a DIFFERENT fictional, clearly adult Chinese woman. No likeness to any real individual.
>
> 视觉核心：顶级华语电影女主角选角大片，四位虚构的中国成年女性，四种一眼能分辨的绝色美人，优雅动人，有鲜活的神情。写实中国人像摄影师精心捕捉的私服写真。注重国风审美的骨相与皮相，清透柔润，眼底有光，细腻的眉睫和微妙唇色，发丝轻轻落在颊边，五官精致且协调，清晰自然的皮肤纹理和柔光光泽。不同脸型、眼型、眉眼间距、鼻型、唇形和发式，像四个不同电影里不同演员的定格。妆面采用现代中国精致的清透妆、淡淡的腮红，禁用欧美浓妆、网红整容模板、塑料皮肤、假人感。每张只出现一人，脸部清晰，大小占各自画面高度约三分之一到二分之一。以脸和神态为焦点，也保留肩颈、身姿动作和上身穿搭。人物和动作不越出各自画框。
>
> 夜晚家中，有生活痕迹的深色虚化室内背景，温暖的小灯散景，浅景深。柔和明亮的中性偏冷色侧光勾亮干净白皙的面颊、发丝、锁骨和缎面的细腻高光。肤色白里透粉，背景暗处沉稳，避免整张图发黄发棕，避免呆板的正面站姿和一律歪头微笑。真实相机直出感，50mm f/1.6，明眸锐利对焦，镜头有呼吸感。成年人得体的精致晚装，丝绸光泽和细蕾丝滚边，衣料不透、穿戴完好。No nudity, no transparent garments, no explicit poses, no minors, no anime, no illustration.

### 第 1 组 · 晚风

[`assets/town/album.png`](../assets/town/album.png)

> 主题「晚风」四位23至25岁的中国成年女演员，清新灵动，清纯甜美，青春感来自从容明快的神采，都是成熟的成年人。
>
> 左上：小巧鹅蛋脸，清澈灵动的杏眼、微翘唇角，栗色松散丸子头带碎发，象牙白蕾丝边缎面吊带连衣裙，细钻坠链。走过公寓过道时侧身回眸，身体朝画面右边，眼神轻轻往镜头望，右侧是朦胧米灰墙面，左侧深暗的厨房，安静的近景。
>
> 右上：一位圆润小脸、笑起来有梨涡、弯弯月牙眼的美人，天蓝色缎面露肩一字领上衣。坐在窗边沙发上侧着身子，抬起手拂开长发，会心地笑，看向窗外，发梢有微风吹动，远处是朦胧蓝色城市夜景。
>
> 左下：气质清冷的江南美人，修长秀眉，微挑内双眼和精巧下巴，乌黑齐肩直发，珍珠耳钉，墨绿真丝细肩带裙。手指轻轻抚过靠墙钢琴上的琴键，忽然抬眸看向高机位相机，浅色侧光，深色背景。
>
> 右下：面庞柔美的甜美系美人，水灵的桃花眼，饱满花瓣唇，深茶色波浪长发，淡樱粉缎面有白色蕾丝滚边，斜倚沙发，双手环着怀里一只浅色小靠垫，下巴轻靠垫顶，神情俏皮，背景是几颗散焦的暖色小灯。

### 第 2 组 · 夜上海

[`assets/town/album_02.png`](../assets/town/album_02.png)

> 主题「夜上海」四位37、38、39、40岁左右风采出众的中国成熟女性。优雅华贵，气质舒展，面部有轻柔真实的年龄细节，展现成熟女演员最动人的神韵，妆容精致有分寸。
>
> 左上：黑色复古波浪发，流畅长脸颊，高鼻梁，明艳饱满的红唇，墨绿色斜肩丝缎裙，正侧身低头戴一只珍珠耳环，目光看向画外梳妆镜，墙灯的暖光在发梢上。
>
> 右上：面部轮廓端庄柔和，丹凤眼，眉尾细长，浓亮低髻，身着深酒红色丝绒细肩带长裙，珍珠项链，手扶落地窗的纱帘，回头迎向相机，深蓝夜景和金色虚光。
>
> 左下：英气美人，骨相大气，立体颧骨，短黑发露出耳朵，笑起来有眼尾细纹，穿一件米白色堆领真丝礼服，懒懒地坐在深色扶手椅上，一臂搭在椅背，正发自内心地开怀大笑，看向画面左边。
>
> 右下：一位文静古典美人，柔和杏仁眼，饱满脸颊，暖棕长发盘成发髻，鬓发自然散落，银灰色法式蕾丝边缎面裙。低机位抓拍她站在深木色书架前，把一本小书合到胸前，目光温和落向镜头。

### 第 3 组 · 月光

[`assets/town/album_03.png`](../assets/town/album_03.png)

> 主题「月光」四位26至29岁清丽出众的中国成年女演员。纤细苗条的体态，气质如兰，修长肩颈。自然的丝绸衣料贴合线条。
>
> 左上：古典清冷美人，素净瓜子脸，修长微扬的眼，墨色长直发偏分，细细的长耳坠，雾蓝色细肩带绸裙。侧身站在薄纱帘边，手臂抬起轻轻将帘拉开，眼神透过窗外望向远处，面庞侧面沾着柔白月光。
>
> 右上：鲜活的灵气美人，俏丽偏短的鹅蛋脸，短发刚过下巴，左脸颊有一颗小痣，漂亮的明眸，奶白蕾丝缎面方领上衣，斜靠在暗色胡桃木餐桌前，用手背托着一侧脸颊，抬眸微笑，桌上白色瓷杯虚焦。
>
> 左下：眉如远山的长脸美人，柔和棕眼，柔润花瓣唇，长卷发在颈后松松束起，薰衣草色真丝褶皱裙。背向观者在过道自然回头，手指轻捻左耳发丝，远处一盏圆形吊灯虚化成光斑。
>
> 右下：阳光明艳的都市丽人，立体浓颜，剑眉星眸，浅棕带红的随意高马尾，黑色极细蕾丝吊带缎面裙。坐在沙发沿，单手捧一小束淡黄色洋桔梗，低头看花，笑容灿烂，背景金色烛光细碎。

### 第 4 组 · 微醺夜色

[`assets/town/album_04.png`](../assets/town/album_04.png)

> 主题「微醺夜色」四位26至29岁的倾城中国成年女演员，在华语电影中各自担任不同女主角的气质。身材曲线优美、丰盈有致，穿修身不透的法式蕾丝边低领丝缎连衣裙，细吊带，精巧坠链。近距离半身写真。
>
> 左上：非常精致漂亮的江南清纯系成年美人，柔美小鹅蛋脸，灵气逼人的大杏眼，纤细自然眉，精巧鼻尖和粉润小巧唇，颊上一颗小痣。暖棕色长发扎成有碎发的松散丸子头，象牙白色有精美蕾丝花边的心形领口缎面裙，银色小水滴项链。站在夜里的公寓门口，身子微微斜过来，自然抱着自己的胳膊，低头抬眼安静直视镜头，柔白光在脸颊和肩头投下微妙阴影，左边是暗掉的厨房，右边是虚焦的灰白墙。
>
> 右上：明艳浓颜的中国大美人，眉骨立体，黑亮上挑桃花眼，红润饱满的唇，乌黑的大波浪长发，酒红缎面裙。侧身坐在窗台旁，手指随意整理耳边卷发，看向镜头旁的人，微微笑，窗外城市灯火散景。
>
> 左下：干净温柔的知性美人，清晰颌线、挺直鼻梁，柔和的内双长眼，巧克力棕的锁骨发，黑色蕾丝滚边丝缎裙配珍珠耳钉。坐在胡桃木桌前，自然靠向椅背，一只手拿小小的白色咖啡杯，笑着抬眸，画面有层次，桌灯柔光。
>
> 右下：甜美妩媚的圆脸美人，精巧凤眼和梨涡，玫瑰色唇，高盘发散着发丝，浅香槟粉缎面连衣裙。站在落地灯旁，双手抬到后脑整理发髻，视线望向右侧，笑容生动，有动态的抓拍。

### 第 5 组 · 流金

[`assets/town/album_05.png`](../assets/town/album_05.png)

> 主题「流金」四位30至36岁的中国成熟女性电影明星气质，风格迥异，气场与优雅并存。
>
> 左上：约35岁，气质温婉的长发美人，细弯新月眉，眼神温润，颧骨饱满，笑起来眼角有极浅细纹。侧身坐在米色长沙发上，穿藕粉丝质露肩礼服，一臂松搭在沙发靠背上，轻回眸望向相机，背景极暗。
>
> 右上：约33岁，极其漂亮冷艳的美人，略方的精致下颌，神采飞扬的凤眼，乌黑顺滑的直发低马尾，细细金色长耳线，深蓝色贴身缎面细肩带裙，手持玻璃水杯站在中岛台旁，轻笑着往镜头外看，窗外深夜冷光点点。
>
> 左下：约30岁，明眸善睐的中国古典美人，楚楚动人，栗色长卷发，银白色蕾丝滚边小礼服，抬起下巴用指尖轻点项链坠子，在梳妆镜旁凝视镜头，背景朦胧金色光线。
>
> 右下：约36岁，艳丽大方，黑色长斜刘海的耳下短发，细长的眼睛，红唇，酒红色丝绒一字领，宽松烟灰色披肩搭在臂弯，忽然向左转身开怀一笑，发丝随之飞起。深色木门旁一盏暖黄阅读灯。

### 第 6 组 · 夏夜

[`assets/town/album_06.png`](../assets/town/album_06.png)

> 主题「夏夜」四位二十五岁左右的中国成年女演员，清爽温柔，淡妆，皮肤清透，神态生动，生活感强。
>
> 左上：脸型精巧的小脸美人，有着浅梨涡和修长清秀的眉目，深茶色松松的侧马尾，穿白色缎面细肩带连衣裙。坐在木地板上的抱枕旁，把一只胳膊搭在沙发边，略微仰脸大方地看向俯拍镜头，背后是落地灯的金色散景。
>
> 右上：一位清丽的黑长直发美人，秀气鹅蛋脸，细长的桃花眼，精致的鼻梁，轻透樱桃色唇，淡鹅黄色蕾丝边缎面裙。侧身站在半开的阳台门内，双手聚到脑后将长发束起，目光看向窗外，风吹起碎发，三分之二侧脸。
>
> 左下：俏丽的短卷发美人，杏仁眼里有小小的灯光，肤色干净白皙，细细的珍珠项链，一袭深墨绿色法式方领缎面裙。坐在桌边，偏过脸闻一支白玉兰，带笑的眼神看向一旁，角落的小灯把花瓣微微照亮。
>
> 右下：五官秀丽而英气，浓眉，漂亮的深色眼眸，鼻尖有颗痣，内扣的栗子色长发，淡紫色丝质细肩带裙。在灯光昏暗的家中厨房前，手里捏着一只橘子，回头时绽开笑颜，眼睛弯弯。

## 便利店与早期街边道具

原图集为 `assets/town/stops.png`，当前只取便利店一格。使用 `errands/signs.gdshader` 配合地图像素网格显示。生成提示词如下。

> Use case: stylized-concept. A single transparent PNG sprite atlas for an original cozy 2:1 isometric pixel art life sim, wide horizontal 3:1 sheet, 3 equally spaced, separate objects centered in three equal square cells across one row. Exactly one object in each cell, completely isolated with real transparent background. Each item fills 86% of the height of its own cell, no part crosses cells. Retro 16-bit chunky clean pixel clusters, stepped outlines in dark eggplant, warm sunlit colors with bold shading and glints. Left cell: charming tiny village convenience store exterior seen at 45 degrees with a sea-green tiled roof, red, cream and orange striped canvas awning, wood trim, large blue reflective windows filled with colorful tiny goods, one glass door, a potted plant, cute hanging shopping basket pictogram sign. Middle cell: charming street karaoke rig with a standing microphone on a tripod beside a tall chunky indigo boombox with two speakers and a small orange open songbook. Right cell: beautiful teal and red two-player retro joystick arcade cabinet with cyan lit screen and a fighting game with two tiny pixel fighters, yellow star symbol on top, colorful side stripes. No characters outside screen. No typography, no lettering, no logos, no opaque floor or background. True transparent cutout. Exact even separation, 3 objects.
