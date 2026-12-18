# 布衣天下 · BuYi Tianxia

一款 Godot 制作的原创横版清版动作 RPG。汉末乱世，粮吏沈砚为流民改了一笔账，从县城逃难一路走到争夺天下。包含七章战役、四类武器、分支路线与多结局。当前是 **0.4.7-dev 开发版**，不是已发行商品。

## 在电脑上运行

1. 安装 Godot 4。这个版本用 Godot 4.7.2 验证，使用兼容性渲染器。
2. 从 Godot 项目管理器导入 `project.godot`。
3. 导入完成后按 **F5**。WASD／方向键移动，J 普攻／长按重击、空格跳、L／Shift 闪避。完整按键见 [操作说明](docs/CONTROLS.md)。

安装同版本官方导出模板后，可运行 `bash out-build.sh out/web` 导出网页版。用本地 HTTP 服务打开，浏览器需要 WebGL 2。本仓库不包含编辑器、导出模板或编译后的试玩文件。未完成 iOS／Android 真机验证。

## 工程目录

- `combat/` 战斗、武器与敌人；`world/` 关卡、波次和机关。
- `story/` 剧情；`systems/` 成长、营地与存档。
- `art/` 像素图、动画以及重建脚本；`audio/` 原创合成音乐与音效。
- [兵器连招](docs/WEAPON_FORMS.md) · [命中反馈](docs/CONTACT_FEEL.md)

## 第三方声明

原创源码、剧情、美术和音效按 [MIT](LICENSE) 授权；下列第三方素材不适用本仓库 MIT。

本项目使用 Godot（MIT；引擎说明见 `licenses/`）和 [Noto Sans CJK SC](https://github.com/notofonts/noto-cjk) 的 `BuYi Han UI` 子集（SIL OFL 1.1，见 `art/fonts/OFL.txt`）。这些第三方内容保留各自的许可与署名。
