# 录屏搜题 App 设计文档

## 1. 概述

### 1.1 项目目标
开发一款 Android 手机应用，支持导入题库、录屏自动搜题、浮窗显示答案。

### 1.2 核心功能
- 导入 Excel/CSV 题库
- 录屏时自动识别屏幕题目并搜索答案
- 悬浮窗显示题目和答案
- 后台运行支持

### 1.3 技术栈
- **框架**：Flutter + 原生插件
- **录屏**：Android MediaProjection API
- **OCR**：Google ML Kit
- **数据库**：SQLite
- **浮窗**：Android Overlay Window

## 2. 系统架构

### 2.1 架构图

```
┌─────────────────────────────────────────────────────────────┐
│                      Flutter UI 层                          │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐    │
│  │ 首页     │  │ 题库管理 │  │ 搜题记录 │  │ 设置     │    │
│  └──────────┘  └──────────┘  └──────────┘  └──────────┘    │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                      业务逻辑层                              │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────┐ │
│  │ 录屏服务管理    │  │ OCR 识别引擎    │  │ 题库搜索引擎│ │
│  │ (Platform Channel) │  │ (ML Kit)       │  │ (SQLite)    │ │
│  └─────────────────┘  └─────────────────┘  └─────────────┘ │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                      原生 Android 层                        │
│  ┌───────────────┐  ┌───────────────┐  ┌───────────────┐   │
│  │ MediaProjection│  │ Foreground    │  │ Overlay       │   │
│  │ (录屏 API)    │  │ Service       │  │ Window        │   │
│  └───────────────┘  └───────────────┘  └───────────────┘   │
└─────────────────────────────────────────────────────────────┘
```

### 2.2 模块职责

| 模块 | 职责 | 技术实现 |
|------|------|----------|
| 录屏服务 | 捕获屏幕内容 | MediaProjection + Platform Channel |
| OCR 识别 | 提取屏幕文字 | Google ML Kit Text Recognition |
| 题库搜索 | 匹配题目答案 | SQLite + 模糊匹配算法 |
| 浮窗管理 | 显示搜索结果 | Android Overlay Window |
| 前台服务 | 保持后台运行 | Android Foreground Service |

## 3. 核心流程

### 3.1 录屏搜题流程

```
用户点击"开始录屏"
        │
        ▼
┌───────────────────┐
│ 请求录屏权限      │
│ (MediaProjection) │
└───────────────────┘
        │
        ▼
┌───────────────────┐
│ 启动前台服务      │
│ 显示通知栏        │
└───────────────────┘
        │
        ▼
┌───────────────────┐
│ 开始屏幕截图      │
│ 每秒捕获一帧      │
└───────────────────┘
        │
        ▼
┌───────────────────┐
│ OCR 文字识别      │
│ 提取题目文字      │
└───────────────────┘
        │
        ▼
┌───────────────────┐
│ 题库匹配搜索      │
│ 模糊匹配 + 关键词 │
└───────────────────┘
        │
        ▼
┌───────────────────┐
│ 浮窗显示结果      │
│ 题目 + 答案       │
└───────────────────┘
```

### 3.2 关键设计点

- **截图频率**：每秒1帧，平衡性能和识别准确性
- **识别区域**：可配置识别整个屏幕或指定区域
- **去重处理**：避免重复识别相同题目
- **后台运行**：使用前台服务保活，通知栏显示状态

## 4. 功能模块设计

### 4.1 题库管理

#### 4.1.1 支持格式
- Excel (.xlsx)
- CSV (.csv)

#### 4.1.2 文件格式要求
```
| 题目 | 选项A | 选项B | 选项C | 选项D | 答案 |
|------|-------|-------|-------|-------|------|
| 1+1=? | 1 | 2 | 3 | 4 | B |
```

#### 4.1.3 搜索策略
1. **精确匹配**：完全相同的题目
2. **模糊匹配**：关键词相似度 > 80%
3. **智能匹配**：去除数字、标点后匹配
4. **联网搜索**：本地无结果时调用 API

### 4.2 浮窗设计

#### 4.2.1 状态
- **收起状态**：圆形浮动按钮，可拖拽
- **展开状态**：显示题目和答案

#### 4.2.2 功能特性
- 可拖拽移动位置
- 可调整大小（拖拽右下角）
- 支持透明度调节
- 记住位置和大小
- 手动关闭（点击 ✕）

#### 4.2.3 显示内容
- 题目内容
- 答案内容
- 来源题库名称

### 4.3 录屏服务

#### 4.3.1 权限要求
- `FOREGROUND_SERVICE`：前台服务
- `MEDIA_PROJECTION`：录屏权限
- `SYSTEM_ALERT_WINDOW`：浮窗权限

#### 4.3.2 服务特性
- 前台服务保活
- 通知栏显示状态
- 支持暂停/恢复

### 4.4 设置页面

#### 4.4.1 录屏设置
- 截图频率（0.5秒/1秒/2秒）
- 识别区域（全屏/指定区域）
- 自动开始录屏

#### 4.4.2 浮窗设置
- 默认大小（小/中/大）
- 透明度（0-100%）
- 记住位置和大小

#### 4.4.3 搜索设置
- 匹配模式（精确/模糊/智能）
- 联网搜索开关
- 显示相似题目

## 5. 数据库设计

### 5.1 题库表 (question_bank)
```sql
CREATE TABLE question_bank (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  import_time DATETIME DEFAULT CURRENT_TIMESTAMP,
  question_count INTEGER DEFAULT 0
);
```

### 5.2 题目表 (questions)
```sql
CREATE TABLE questions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  bank_id INTEGER NOT NULL,
  question TEXT NOT NULL,
  option_a TEXT,
  option_b TEXT,
  option_c TEXT,
  option_d TEXT,
  answer TEXT NOT NULL,
  FOREIGN KEY (bank_id) REFERENCES question_bank(id)
);
```

### 5.3 搜索记录表 (search_history)
```sql
CREATE TABLE search_history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  question TEXT NOT NULL,
  answer TEXT,
  source TEXT,
  search_time DATETIME DEFAULT CURRENT_TIMESTAMP,
  is_found BOOLEAN DEFAULT TRUE
);
```

## 6. 项目结构

```
auto_souti/
├── android/
│   └── app/
│       └── src/
│           └── main/
│               ├── kotlin/
│               │   └── com/example/auto_souti/
│               │       ├── MainActivity.kt
│               │       ├── services/
│               │       │   ├── ScreenCaptureService.kt
│               │       │   └── OverlayService.kt
│               │       └── utils/
│               │           ├── OcrHelper.kt
│               │           └── DatabaseHelper.kt
│               └── AndroidManifest.xml
├── lib/
│   ├── main.dart
│   ├── screens/
│   │   ├── home_screen.dart
│   │   ├── question_bank_screen.dart
│   │   ├── search_history_screen.dart
│   │   └── settings_screen.dart
│   ├── services/
│   │   ├── screen_capture_service.dart
│   │   ├── ocr_service.dart
│   │   └── question_search_service.dart
│   ├── models/
│   │   ├── question_bank.dart
│   │   ├── question.dart
│   │   └── search_result.dart
│   └── utils/
│       ├── platform_channel.dart
│       └── file_import.dart
├── docs/
│   └── superpowers/
│       └── specs/
│           └── 2026-05-23-soutu-app-design.md
└── pubspec.yaml
```

## 7. 依赖库

### 7.1 Flutter 依赖
```yaml
dependencies:
  flutter:
    sdk: flutter
  sqflite: ^2.3.0
  path_provider: ^2.1.0
  file_picker: ^6.1.0
  permission_handler: ^11.0.0
  shared_preferences: ^2.2.0
```

### 7.2 Android 原生依赖
```gradle
dependencies {
    implementation 'com.google.mlkit:text-recognition:16.0.0'
    implementation 'com.google.mlkit:text-recognition-chinese:16.0.0'
    implementation 'org.apache.poi:poi:5.2.5'
    implementation 'org.apache.poi:poi-ooxml:5.2.5'
}
```

## 8. 待定事项

### 8.1 联网搜索 API
- **方案**：使用百度搜题 API 或自建搜索服务
- **实现**：第一阶段先实现本地搜索，联网搜索作为可选功能
- **配置**：用户可在设置中配置 API 密钥和接口地址

### 8.2 识别区域配置
- **全屏模式**：默认模式，识别整个屏幕内容
- **区域模式**：用户可拖拽选择屏幕上的特定区域
- **实现**：使用浮窗叠加层显示选择区域，保存坐标配置

### 8.3 性能优化
- OCR 识别性能优化：限制识别区域、降低截图频率
- 题库搜索索引优化：为题目字段建立索引
- 内存管理优化：及时释放截图资源

## 9. 里程碑

### 阶段一：基础功能
- [x] 项目初始化
- [ ] 题库导入功能
- [ ] 本地搜索功能
- [ ] 基础 UI 界面

### 阶段二：录屏功能
- [ ] 录屏服务实现
- [ ] OCR 识别集成
- [ ] 浮窗显示功能

### 阶段三：完善功能
- [ ] 联网搜索功能
- [ ] 设置页面完善
- [ ] 性能优化
