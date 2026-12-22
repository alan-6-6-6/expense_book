# 门店费用簿（expense_book）

门店店长使用的费用记录网页应用（Flutter Web）。第一版只做网页版，用于记录门店日常支出、查看本月总额与备用金、区分本机保存与同步状态。

## 简介

- 首页显示本月总额、固定备用金（3000 元）、超支提示、本机保存与同步状态、最近费用列表。
- 点击「记一笔」弹出底部表单，只填写费用说明与金额，校验失败时在对应字段下方提示。
- 费用记录保存在当前设备当前浏览器的本地存储中（shared_preferences），刷新页面或重启应用后仍然存在。
- 第一版没有服务器，所有记录始终处于「待同步」状态，最后同步时间固定显示「尚未同步」，不会伪造云端同步。

完整需求见 [docs/spec.md](docs/spec.md)，拍照能力平台清单见 [docs/platform-capabilities.md](docs/platform-capabilities.md)。

## 技术栈

- Flutter Web（Flutter 3.50.3，Dart SDK `^3.14.3`）
- 状态管理：Flutter 内置 `ChangeNotifier` + `ListenableBuilder`
- 本机存储：`shared_preferences`
- 架构：View / ViewModel / Repository / Service 四层分离，纯业务规则位于 `lib/domain/`
- 测试：`flutter_test`（单元测试 + Widget Test）
- CI：GitHub Actions（`flutter analyze`、`flutter test`、gitleaks 密钥扫描）

## 功能清单

- 首页：
  - 应用标题「门店费用簿」
  - 本月总额（只统计设备本地时区当前自然月的费用记录）
  - 备用金固定 `¥3,000.00`
  - 超支判断：本月总额严格大于备用金时标红并显示「已超出备用金 ¥xxx」；等于不算超支；不显示「剩余」
  - 最后同步时间「尚未同步」、待同步数量（等于本机全部费用记录条数）、说明「数据仅保存在本机，尚未开启云端同步」
  - 最近费用列表：按发生时间倒序，每行显示说明、金额、发生时间与「待同步」标记
  - 空状态提示「还没有费用，点下方按钮记一笔」
  - 唯一主按钮「记一笔」
- 费用表单（底部弹层）：
  - 费用说明：保存前去掉首尾所有空白字符（含空格、换行、制表符），处理后不能为空且不超过 100 字
  - 金额：单位为元，最多两位小数，必须大于 0，上限 999999.99 元
  - 错误提示显示在对应字段下方，修改字段后该字段错误立即清除；校验失败不关闭表单
  - 点击遮罩或下滑关闭丢弃未保存内容
- 保存与持久化：
  - 保存成功关闭表单，新记录置顶，提示「已保存在本机」，本月总额与待同步数量更新
  - 发生时间取保存成功时的设备当前时间
  - 刷新页面或重启应用后记录仍在
  - 读取损坏数据时不崩溃、显示错误状态，且不覆盖原始数据
- 自适应布局：宽窗口内容列居中且最大宽度 480 逻辑像素，窄窗口无横向溢出

## 目录结构

```
lib/
├── main.dart                                      # 组装根：Service → Repository → ViewModel → App
├── domain/
│   └── expense_rules.dart                         # 费用记录模型与纯业务规则
├── views/
│   ├── home_view.dart                             # 首页界面
│   ├── expense_form_sheet.dart                    # 底部表单界面
│   └── widgets/
│       ├── expense_row.dart                       # 费用行
│       └── summary_item.dart                      # 汇总项
├── viewmodels/
│   ├── home_view_model.dart                       # 首页状态与操作
│   └── expense_form_view_model.dart               # 表单草稿、校验与提交值
├── repositories/
│   ├── expense_repository.dart                    # 费用记录读写抽象
│   └── local_expense_repository.dart              # JSON 序列化与损坏数据检测
└── services/
    ├── key_value_store.dart                       # 键值存储抽象
    └── shared_preferences_key_value_store.dart    # shared_preferences 适配器
test/
├── expense_rules_test.dart                        # 业务规则单元测试
├── expense_form_view_model_test.dart              # 表单 ViewModel 单元测试
├── local_expense_repository_test.dart             # Repository 与存储适配器测试
└── widget_test.dart                               # 首页/表单/保存/同步/布局 Widget Test
docs/
├── spec.md                                        # 第一版需求文档
└── platform-capabilities.md                       # 拍照功能平台能力清单（仅列清单）
.github/workflows/ci.yml                           # CI：analyze、test、gitleaks
```

## 运行说明

环境要求：已安装 Flutter 3.50.3（或兼容的 stable 版本），已启用 Web 支持。

```bash
# 安装依赖
flutter pub get

# 本地在 Chrome 中运行
flutter run -d chrome

# 静态检查
flutter analyze

# 运行全部测试（单元测试 + Widget Test）
flutter test
```

## 已知问题

- 没有服务器与云端同步：不连接任何后端，所有费用记录始终标记「待同步」，最后同步时间固定显示「尚未同步」。
- 数据仅保存在当前设备当前浏览器的本地存储中；不保证跨浏览器、跨设备自动共享或恢复，清除浏览器网站数据可能导致记录丢失。
- 不保证断网后网页仍可重新加载和启动（未实现 PWA 离线缓存）。
- 第一版只支持新增和查看费用记录，不支持编辑、删除、分类、搜索、筛选和导出。
- 备用金固定为 3000 元，不能修改；表单不能选择费用发生日期（使用保存成功时的设备当前时间）。
- 仅支持 Web，不包含 Android / iOS 工程与移动端功能；拍照功能只输出平台能力清单，尚未实现。
- 读取到损坏的本机数据时会显示错误状态并禁止修改，避免覆盖原始数据。
- 金额以「分」为整数存储，显示统一为 `¥` + 千分位 + 两位小数；单笔上限 999999.99 元。
