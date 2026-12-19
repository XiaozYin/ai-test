# 车辆展示 Demo（Godot 4）

一个用 Godot 内置图元搭出来的「车辆展示间」：两台用方块和圆柱拼成的车，配合环绕相机、地面倒影、换色、截屏和一套底部控制坞 UI。

![引擎](https://img.shields.io/badge/Godot-4.7-478CBF) ![渲染](https://img.shields.io/badge/Renderer-Forward%2B-478CBF)

## 快速开始

1. 用 **Godot 4.7**（Forward+ 渲染）打开本目录的 `project.godot`
2. 按 `F5` 运行，主场景是 `res://scenes/start_menu.tscn`
3. 在菜单里点「进入车辆展示」进入 3D 场景

> 项目里的 `addons/godot_ai` 是开发期用来做 AI 辅助编辑的插件，不影响运行；不需要可以直接在 `project.godot` 的 `[editor_plugins]` 里关掉。

## 操作说明

**开始菜单**

| 操作 | 效果 |
| --- | --- |
| 点击「进入车辆展示」 | 切换到 3D 车辆场景 |
| 鼠标悬停按钮 | 按钮放大 + 高亮 |

**车辆场景**

| 操作 | 效果 |
| --- | --- |
| 按住鼠标左键拖动 | 绕车旋转相机（相机始终对准车） |
| 鼠标滚轮 | 拉近 / 拉远 |
| 「返回菜单」（左上） | 回到开始菜单 |
| 「截屏」（右上） | 保存当前画面到 `res://picture/<时间戳>.png`，顶部弹出「截图已保存」提示 |
| 「切换车辆 1/2」（底部左） | 在两款车型之间切换，倒影同步切换 |
| 底部 5 个色块 | 切换车漆颜色（红 / 蓝 / 绿 / 黄 / 紫），悬停会显示颜色名称 |
| 「自动旋转」（底部右） | 打开后相机会自动缓慢环绕，关闭则完全静止 |

## 项目结构

```
ai-test/
├── project.godot            # 项目配置（主场景、输入映射、渲染器）
├── scenes/
│   ├── start_menu.tscn      # 主场景：开始菜单
│   ├── car_demo.tscn        # 车辆展示场景（车、倒影、灯光、相机、UI）
│   └── main.tscn            # 2D 小 Demo：角色左右移动
├── scripts/
│   ├── start_menu.gd        # 菜单按钮与场景切换
│   ├── hover_button.gd      # 通用悬停动效（放大 + 变色）
│   ├── orbit_camera.gd      # 环绕相机（拖拽 / 缩放 / 自动旋转）
│   ├── car_scene_ui.gd      # 车辆场景 UI 逻辑（换色、换车、截屏、Toast）
│   └── player.gd            # 2D 角色左右移动
├── shaders/
│   └── reflection_fade.gdshader  # 倒影淡出着色器
├── materials/
│   ├── env_main.tres        # 环境（反射天空、ACES、SSAO、辉光）
│   ├── wheel.tres           # 轮胎 / 尾翼材质
│   └── reflection_*.tres    # 倒影用的 ShaderMaterial
├── ui/icons/                # 按钮图标（由 Pixso 设计稿导出的 SVG）
├── picture/                 # 截屏输出目录
└── addons/godot_ai/         # 开发期 AI 辅助插件（可移除）
```

## 实现原理

### 1. 车辆模型：只用内置图元

没有外部模型资源：车身和车顶是两个缩放过的 `BoxMesh`，四个轮子是绕 X 轴旋转 90° 的 `CylinderMesh`，第二台车额外加了一个尾翼方块。整个车挂在一个 `Node3D`（`Car` / `CarB`）下，切换车型时只是切换这两个节点的 `visible`。

因为几何体都是平面，质感完全靠**灯光 + 材质**堆出来（见第 5 节）。

### 2. 环绕相机：`scripts/orbit_camera.gd`

相机不挂在车上，而是自己维护一组球坐标参数（水平角 `yaw`、俯仰角 `pitch`、距离 `distance`），每帧根据这三个值算出相机位置，再 `look_at()` 到目标点：

- **拖拽旋转**：`InputEventMouseMotion` 里把鼠标位移累加到 `yaw / pitch`，`pitch` 限制在 `min_elevation_degrees` 以上，避免穿到地面以下
- **滚轮缩放**：把滚轮事件累加到 `distance` 并做上下限钳制
- **自动环绕**：`auto_orbit_enabled` 为真且没有在拖拽时，每帧给 `yaw` 增加一个很小的角度
- 进入场景时 `auto_orbit_enabled = false`，也就是画面是静止的，只有打开开关才转

### 3. 地面倒影：镜像节点 + 自定义着色器

没有用 `ReflectionProbe`，而是用最省性能的「镜像复制」做法：

1. `CarReflection` / `CarBReflection` 是车辆的完整副本，父节点 `scale = (1, -1, 1)`，相当于沿地面对折
2. 副本统一换成 `ShaderMaterial`（`shaders/reflection_fade.gdshader`），这样倒影颜色可以单独控制
3. 地面是一个 400×400 的半透明 `PlaneMesh`，盖在倒影上方，倒影透过地面的 alpha 显示出来

着色器关键点：

```glsl
render_mode unshaded, cull_disabled, depth_draw_always;
// unshaded           倒影不受灯光影响，颜色纯靠 tint 控制
// cull_disabled      镜像后三角形绕序反转，必须关掉背面剔除
// depth_draw_always  让倒影自身写深度，车身和轮子之间不会因透明排序抖动而闪烁
```

`fragment()` 里按顶点世界坐标的 y 值做 `smoothstep` 淡出：越远离地面越透明，所以倒影只在车底附近可见、边缘自然消失，不会出现「一块硬邦邦的红色贴纸」。**地面高度为 0，正负两侧分别是车和倒影，车永远不会跑到倒影下面。**

### 4. 换色与截屏：`scripts/car_scene_ui.gd`

**换色**：车身用的是 `StandardMaterial3D`，直接改 `material_override.albedo_color`；倒影是 `ShaderMaterial`，改的是 uniform `tint`。两者一起改才能保证倒影跟着变色。色彩按钮用 `self_modulate` 表示选中（当前色 1.0，其余 0.55）。

**截屏**：

```gdscript
ui.visible = false                              # 先隐藏 UI，保证截图干净
await RenderingServer.frame_post_draw           # 等这一帧真正画完
var img := get_viewport().get_texture().get_image()
img.save_png("res://picture/%s.png" % Time.get_datetime_string_from_system().replace(":", "-"))
ui.visible = true
```

文件名直接取系统时间（冒号替换成短横线，否则 Windows 下不合法），保存后顶部弹一个 `Toast` 提示。

### 5. 灯光与车漆质感

场景里有四盏灯，分工明确：

| 灯 | 类型 | 作用 |
| --- | --- | --- |
| `Sun` | DirectionalLight3D | 主光，**唯一投射阴影**的灯，负责接触阴影 |
| `KeySpot` | SpotLight3D | 右上方的舞台聚光，负责车身高光和地面光斑，不开阴影避免出现双重影子 |
| `RimLight` | DirectionalLight3D | 冷色轮廓光，勾出车身侧面剪影 |
| `FillLight` | DirectionalLight3D | 暖色补光，抬起暗部 |

车漆（`Body` 的 `material_override`）：`metallic 0.3` / `roughness 0.22` / `clearcoat 1.0` + `clearcoat_enabled` / `clearcoat_roughness 0.06` / `rim 0.35`。注意 **`clearcoat` 只设数值不会生效，必须同时把 `clearcoat_enabled` 设为 true**。

`materials/env_main.tres` 负责环境：用一张程序化天空提供金属漆的反射和环境光（`ambient_light_source = Sky`、`reflected_light_source = Sky`），ACES 色调映射 + SSAO（压出接触暗部）+ 很弱的辉光；背景色压成和地面同色调的深色，做成「暗棚」效果。

> 金属度较高的材质如果没有环境可反射，看起来就是一块死黑——这是把 `Environment` 从纯色背景换成带天空的关键原因。

### 6. UI

先在 Pixso 里做设计稿（1152×648 基准），再回写到 Godot，全部用内联 `StyleBoxFlat` 实现毛玻璃按钮（`bg_color` 带 alpha + 1px 白色描边 + 圆角 + 阴影），按钮图标是从 Pixso 导出的 SVG（`ui/icons/`），通过 `Button.icon` + `h_separation` + `icon_max_width` 贴上去。

底部控制坞是 `UI/ControlDock`（一个透明 `Panel`，`mouse_filter = IGNORE` 以免吞掉下层按钮的点击），三组组件关于屏幕中心严格镜像对称：

```
[切换车辆 176]  16 | 16  [色块 260]  16 | 16  [自动旋转 176]     坞宽 726
```

几个踩过的坑：

- Control 上残留 `custom_minimum_size` 会让 `size / offset` 改不动，必须先清零
- 只有图标没有文字的 Button，图标默认是**左对齐**的（`icon_alignment` 默认 LEFT），需要设成居中
- `StyleBoxFlat` 的 `content_margin` 会挤压内容，加图标后按钮要相应加宽，否则文字会溢出到框外

## 2D 小 Demo

`scenes/main.tscn` 是一个独立的 2D 场景：一个 `CharacterBody2D` 用 `move_left` / `move_right`（A/D 或方向键）左右移动，用来验证基础输入和物理流程。主场景入口不指向它，需要时可以手动运行或在 `project.godot` 里改 `run/main_scene`。

## 约定

- 设计基准分辨率 1152×648，窗口拉伸模式 `canvas_items` + `expand`
- 截屏输出到 `res://picture/`，该目录下的 PNG 不进版本库（见 `.gitignore`）
