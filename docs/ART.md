# 松风小筑 1.2.0 美术素材记录

龙师傅、玛茜和大爷的头像由玩家提供，分别放在 `assets/town/long.png`、`assets/town/masi.jpg` 和 `assets/town/uncle.jpg`。八方向角色与对战动作以 `arcade/cast.gd` 中的像素绘制和关节动画实现。

游戏使用内置图像生成工具制作了以下两张图集，未使用外部图像 API。游戏内按格取图，人物年龄和回复均由剧本预设。

## 相册

文件为 `assets/town/album.png`。生成提示词如下。

> Use case: photorealistic-natural. Create ONE texture atlas for a fictional in-game fashion magazine. Portrait sheet with exactly 4 equal columns and 6 equal rows of 24 SQUARE distinct waist-up editorial fashion photographs, edge-to-edge, perfect regular grid with no padding or borders, no text, no labels, no watermark. 1024x1536. Each square contains one different poised clearly adult professional woman between age 23 and 40 in elegant fully clothed glamorous cocktail fashion, confidently modelling silk, draped evening dresses, chic tailoring in varied rich colors under soft flattering natural light. Distinct backgrounds, haircuts and personalities. Mostly East Asian women, some diverse models. Show full heads with breathing space, face and upper torso centered in each cell. Row 1 young adult models age 24, row 2 mature elegant women age 38, row 3 slim athletic women age 27 in sharp jackets, row 4 curvy hourglass women age 28 in fitted modest elegant dresses, row 5 age 35 chic evening fashion, row 6 women age 25 in editorial outfits. Use tasteful adult styling, non-explicit and fully clothed. No minors or youthful styling. Crisp real fashion photography. All 24 cells identical size.

## 便利店、话筒与街机

文件为 `assets/town/stops.png`，使用 `errands/signs.gdshader` 配合地图像素网格显示。生成提示词如下。

> Use case: stylized-concept. A single transparent PNG sprite atlas for an original cozy 2:1 isometric pixel art life sim, wide horizontal 3:1 sheet, 3 equally spaced, separate objects centered in three equal square cells across one row. Exactly one object in each cell, completely isolated with real transparent background. Each item fills 86% of the height of its own cell, no part crosses cells. Retro 16-bit chunky clean pixel clusters, stepped outlines in dark eggplant, warm sunlit colors with bold shading and glints. Left cell: charming tiny village convenience store exterior seen at 45 degrees with a sea-green tiled roof, red, cream and orange striped canvas awning, wood trim, large blue reflective windows filled with colorful tiny goods, one glass door, a potted plant, cute hanging shopping basket pictogram sign. Middle cell: charming street karaoke rig with a standing microphone on a tripod beside a tall chunky indigo boombox with two speakers and a small orange open songbook. Right cell: beautiful teal and red two-player retro joystick arcade cabinet with cyan lit screen and a fighting game with two tiny pixel fighters, yellow star symbol on top, colorful side stripes. No characters outside screen. No typography, no lettering, no logos, no opaque floor or background. True transparent cutout. Exact even separation, 3 objects.
