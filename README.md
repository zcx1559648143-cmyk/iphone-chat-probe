# iPhone 聊天识别验证 v0.1

**源代码已通过 GitHub 云端 Xcode 编译，并生成包含 App 与键盘扩展的未签名 IPA；尚未签名或经过 iPhone 实测，不能直接安装。**

[成功构建 #2 与安装包下载](https://github.com/zcx1559648143-cmyk/iphone-chat-probe/actions/runs/50492619723)。源代码提交为 `da735c5fbad7399d2785d5b3fbc1ed8a01bddbdb`。构建产物按工作流配置保留一天，过期后可手动重新构建。

目标是先验证：主动开启一次系统屏幕共享后，手机能否持续识别微信画面；切到微信中的自定义键盘时，能否看到最近识别结果，并点击填入固定测试文字。通过这两个实测后才值得接入 AI。

## 免费优先的路线

- 开发和源代码：本项目没有付费依赖。
- 编译：计划使用 GitHub 公开仓库中的标准 `xcode-27` runner。工作流仅手动触发，私有仓库不执行，不配置付费 runner，不使用签名密码或 Apple 账号。
- 构建产物：工作流成功后产生未签名开发 IPA，保留一天；**未签名 IPA 不能直接安装**。
- 安装：候选路线是在 Windows 上通过 Sideloadly 使用免费 Apple 账号签名安装。此项目的 App Groups、屏幕采集权限和键盘扩展是否能正确签入，仍须实机验证，不能根据工具一般支持免费账号就断言本项目一定可用。
- 维护：免费个人开发签名通常 7 天到期。需要定期打开 Windows 电脑续签，不必在平时聊天时一直开机。
- AI：本原型不调用 AI，不上传画面、不联网。后续接入 AI 时，模型额度和服务费用单独判断，不能承诺所有 API 免费。

先不购买开发者会员、不租 Mac、不订阅付费构建服务。本验证项目已获得用户同意公开，仓库为 https://github.com/zcx1559648143-cmyk/iphone-chat-probe 。项目没有聊天记录、Apple 账号、设备序列号、API 密钥，也不包含现有 Windows 助手。最新云编译结果以仓库 Actions 为准。

## 当前代码包含什么

| 部分 | 用途 | 现状 |
| --- | --- | --- |
| App/CaptureProbe.swift | iOS 27 ScreenCaptureKit 采样，Vision 本地 OCR | 编译通过，未实机采集 |
| Shared/ProbeSnapshot.swift | 与自身键盘共享一份最近文字，带会话、时间及过期判断 | 编译通过，未实测共享签名 |
| Keyboard/KeyboardViewController.swift | 预览最近文字、固定测试按钮填入微信输入框 | 编译通过，未验证微信是否正常承载 |
| project.yml | 生成含 App 和键盘扩展的 Xcode 工程 | 云端 XcodeGen 生成通过 |
| .github/workflows/build-unsigned.yml | 手动免费标准 runner 编译与打包 | 构建 #2 成功，未签名产物已生成 |

原型只支持 iOS 27+ 和竖屏；按 iPhone 14 画面比例配置。识别区域避开状态栏和下方键盘，具体裁剪与识别速度需要实机调整。它只显示识别到的文字，不推断消息发送人，不自动绑定联系人，不保存完整历史，不生成 AI 回复。停止共享时清空当前文字；超过约 8 秒未更新时，键盘不再展示旧内容，也不能点击测试填入。

## 云端编译

1. 公开仓库只放本目录内容；不加入聊天数据、账号凭据或现有助手的数据目录。
2. 将本目录作为仓库根目录；用完整 Git 上传，以保留 `.github/workflows`。
3. 仓库 Actions → `Build local-only iPhone probe (unsigned)` → Run workflow。
4. 成功后下载 `ChatProbe-unsigned-for-local-signing`。若编译失败，先修复编译，不能进入安装阶段。
5. 若免费账号签名明确拒绝必要权限，停止并记录错误；不尝试绕过系统签名或权限限制，也不自动改成付费。

工作流配置只读仓库权限、最长 15 分钟、保留一份产物 1 天。GitHub 标准公开仓库计算资源与产物存储额度是两项规则，仍应避免反复保留大型产物。当前已完成一次成功构建；未开通付费构建机器或新增付费服务。

## 安装后的实机验证

只有成功编译、完整签名并安装以后才执行以下步骤；目前没有完成这些步骤。

1. 打开“聊天验证”，启动屏幕共享，按系统提示选择共享内容。不要开启麦克风。
2. 回微信的文件传输助手，用普通测试文字检查识别是否变化。不需要逐条截图。
3. 在设置 → 通用 → 键盘 → 键盘 → 添加新键盘中启用“聊天验证键盘”。本版不请求“允许完全访问”。
4. 回微信输入框，长按地球图标切到“聊天验证键盘”。确认预览与当前画面一致。
5. 点击明确标为“测试填入”的按钮，只填入“收到，我看一下，稍后回复你。”，不会点击发送。
6. 检查停止共享、切换聊天、横屏、锁屏后是否清除或让旧内容过期。此阶段切换联系人只观察文字，不做跨联系人记忆。
7. 连续观察 10 分钟，记录文字延迟、发热、识别错误及系统是否中止共享。通过后再决定是否实现真正的建议、联系人隔离和消息去重。

## 本地与构建检查

在任何有 Python 3 的电脑上运行：

```text
python scripts/check_project.py
```

该检查只验证源文件和配置边界，不会编译 Swift，不验证 OCR，也不代表可安装。

在安装了 iOS 27 SDK 和 XcodeGen 的 Mac / 云 runner 上：

```sh
xcodegen generate --spec project.yml
python3 scripts/check_project.py --generated
xcodebuild -project ChatProbe.xcodeproj -scheme ChatProbe -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
python3 scripts/package_unsigned.py
```

## 原始资料

- [Apple：iOS 屏幕采集示例](https://developer.apple.com/documentation/screencapturekit/capturing-screen-content-on-ios)
- [Apple：键盘共享容器与开放访问](https://developer.apple.com/documentation/uikit/configuring-open-access-for-a-custom-keyboard)
- [Apple：免费个人账号的期限和数量限制](https://developer.apple.com/help/account/basics/about-your-developer-account)
- [GitHub：Actions 计费与免费规则](https://docs.github.com/en/billing/concepts/product-billing/github-actions)
- [GitHub：Xcode 27 构建机器](https://blog.github.com/changelog/2026-10-15-xcode-27-runner-image-generally-available/)
- [Sideloadly：安装和续签说明](https://sideloadly.io/faq)
- [XcodeGen：工程定义](https://github.com/yonaskolb/XcodeGen/blob/master/Docs/ProjectSpec.md)
