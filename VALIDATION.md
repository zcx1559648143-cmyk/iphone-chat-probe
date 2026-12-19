# 验证状态

完成：源代码、双目标项目配置、手动云编译工作流、未签名产物打包脚本；Windows 本地执行静态边界检查通过。YAML 项目和工作流能够解析。

## 实际云端结果（2026-12-19）

- 公开仓库：https://github.com/zcx1559648143-cmyk/iphone-chat-probe
- 第一次构建指出几项屏幕采集配置在 iOS 不可用，已移除，在程序自身的帧回调中限制 OCR 频率。
- 第二次构建通过：SDK 检查、XcodeGen 生成、生成配置检查、App 与键盘扩展编译、IPA 打包和产物上传全部成功。
- 构建：https://github.com/zcx1559648143-cmyk/iphone-chat-probe/actions/runs/50492619723
- 源代码提交：da735c5fbad7399d2785d5b3fbc1ed8a01bddbdb
- GitHub 产物 ZIP：78,389 字节，报告 SHA-256 为 ae4f4c1d66ff53ebd241ec59238e4cafee7ab8933cef39a204571563e1d44123。产物内是未签名 IPA；打包脚本检查 App 可执行文件与嵌入的键盘扩展存在，并验证 ZIP 结构。
- 云端编译有非阻断警告：未使用 AppIntents、仅支持竖屏的配置、Actions 旧版 Node 运行时的迁移提示。

用户已下载并解压成功构建产物，本地 ZIP 的 SHA-256 与 GitHub 报告一致。IPA 大小 79,638 字节，SHA-256 为 48e8013ec10c3c57c8515726d5d0ad89022f91a2fb96781b5b40795e101a9a46；ZIP 完整性检查通过。App 与键盘扩展的可执行文件均为 arm64，最低系统版本均为 iOS 27.0，IPA 未包含签名配置文件。

免费账号签名、App Groups 权限、iPhone 安装、微信内识别与输入法测试、锁屏和后台测试均未执行。没有调用真实 AI，没有读取新的真实微信记录。

当前状态是“已编译、待签名与实机验证的原型”。编译成功不能称为安装成功或手机功能已完成。
