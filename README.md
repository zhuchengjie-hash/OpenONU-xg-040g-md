# OpenONU-xg-040g-md

云编译 **Nokia XG-040G-MD (UBI)** 的 OpenONU 固件（Airoha AN7581, XGS-PON）。

基于上游 [OpenONU/OpenONU](https://github.com/OpenONU/OpenONU)（Linux 7.4-rc6，规格化为 7.4.0），
框架移植自 [OpenONU-hg5585f-ct](https://github.com/zhuchengjie-hash/OpenONU-hg5585f-ct)（r17）。

## 产物

- `openwrt-airoha-an7581-nokia_xg-040g-md-ubi-squashfs-sysupgrade.itb`（升级镜像）
- `*-initramfs-recovery.itb`（救砖恢复，可选）

## 内置增强

| 模块 | 说明 |
| --- | --- |
| `luci-app-harbor-file` | 文件管理（destan19）+ 中文 |
| `honk` + `luci-app-honk` | eBPF 透明代理（daeuniverse 官方预编译二进制） |
| `nikki-concord` | Concord 内核 + Zashboard 面板（release ipk，overlay 合入） |
| `luci-theme-maofan` 四件套 | MaoFan 主题 + 首页看板 + STUN 探测，默认主题 |
| `luci-app-autoreboot` | 定时重启（自带包，源自 f8q8，Lua CBI，界面内嵌中文，默认每天 05:00）+ `luci-compat` 运行时 |
| LAN 默认地址 192.168.2.1 | uci-defaults（保留用户自定义） |
| 中国时区 + NTP | uci-defaults |

## USB 无线网卡驱动（全部内核主线，无 out-of-tree 代码）

| 芯片 | 驱动栈 | 包名 |
| --- | --- | --- |
| 8811CU / 8821CU | rtw88 (USB) | `kmod-rtw88-8821cu` |
| RTL8812AU | rtw88 (USB) | `kmod-rtw88-8812au` |
| RTL8814AU | rtw88 (USB) | `kmod-rtw88-8814au` |
| MT7921AU (WiFi 6E) | mt76 `mt7921u` | `kmod-mt7921u` |
| MT7612U (WiFi 5) | mt76 `mt76x2u` | `kmod-mt76x2u` |

## 使用

1. Actions 页面 → `Build nokia_xg-040g-md-ubi OpenONU Firmware` → Run workflow
2. 完成后在 Releases 下载 `.itb`，刷机前校验 `SHA256SUMS.txt`
3. 升级安装：LuCI → 系统 → 备份/升级 上传 `*-squashfs-sysupgrade.itb`
4. 救砖恢复：`*-initramfs-recovery.itb`

> 刷机前务必备份原厂分区与校准数据。仅用于学习研究，请遵守当地法律法规。
