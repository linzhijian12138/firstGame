# 罐头历险记 · 1.4.0

> 「那个电脑是公司配的吧」
>
> 「配的呀，剪辑都是高配，白色海景房。」

罐头去流影传媒报到。工牌拿到了，07 号工位找到了，显示器下面还垂着根视频线。至于主机，小乔去问了半天，说是前天晚上让人偷了。

这时主管发来消息，下午要看一版。

[下载 Windows 64 位免安装版](https://github.com/linzhijian12138/firstGame/raw/refs/heads/downloads/MyFirstGame-win64.zip)　·　[校验文件](https://github.com/linzhijian12138/firstGame/raw/refs/heads/downloads/MyFirstGame-win64.zip.sha256)　·　[操作说明](操作说明.txt)　·　[更新记录](CHANGELOG.md)

![罐头历险记主菜单](docs/screenshots/v14-title.png)

## 第一次玩

解压后双击 **MyFirstGame.exe**，确认右下角是 **v1.4.0**。第一次选「新游戏」，按 **E** 翻看入职前夜的聊天。第二天从卧室往右下角走，在玄关按 **E** 出门。按住 **M**，跟着金色的「流影传媒」去报到。

单人离线游戏，不需要安装 Godot，也不需要登录。这个版本使用独立进度，旧版存档不会带入新故事。诊所支线包含黑色幽默和虚构死亡情节，手机任务用到预置影像。

### 第一章　良心企业

领工牌，去靠窗的工位看一眼，记下设备标签。按 **B** 翻失窃清单，选一件缺的配件，再按 **E** 追踪。八件东西里只有两件能在街上直接捡到。剩下的得查公司单据、找人核对订单，或帮镇上的人办点事。顺序自己定。

![重绘后的蓝顶屋和松风镇街道](docs/screenshots/v14-town.png)

![流影传媒前台和靠窗的 07 号工位](docs/screenshots/v14-office.png)

### 第二章　点亮

带齐八件东西回公司，在 07 号工位按 **E**。拆侧板、放置配件、固定硬件、接线，最后通电自检。能转的风扇和能亮的屏幕是两回事。看到故障灯可以直接回到相应部件检修。自检通过后，还要选好启动盘和安装盘。

![八路线束和十个接口](docs/screenshots/v14-wires.png)

点亮后能继续逛镇子、回家做饭、睡觉或练习装机。主管发来的招聘片需求是本次剧情的结尾。

## 常用操作

| 操作 | 按键 |
| --- | --- |
| 移动、缩放 | WASD 或方向键，鼠标滚轮 |
| 互动、对话、切换身边的目标 | E、Tab |
| 户型、镇上路线、公司平面图 | 按住 M |
| 失窃清单、生活物品、街坊去向 | B、I、按住 J |
| 装配、检修、查提示或接线手册 | 鼠标左键、H |
| 帮助、暂停和存档 | F1、Esc |

## 开发与测试

用 **Godot 4.7.2 stable** 导入 `project.godot`，按 F5 从主菜单开始。工程名和可执行文件名沿用 MyFirstGame。主线、地图和装机分别从 `story/first_day.gd`、`story/directory.gd` 和 `story/bench.gd` 读起。硬件依赖和开机判断在 `computer_build.gd`。

仓库已包含生成好的图集。美术脚本和源文件见 [美术记录](docs/ART.md)。测试方式、覆盖范围和限制见 [测试记录](docs/TESTING.md)。发行包附带 [Godot 许可](GODOT-LICENSE.txt)。
