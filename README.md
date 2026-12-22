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
| Nikki API 密码固定 `admin` | uci-defaults 覆盖首启随机 secret（含保留配置升级）；Zashboard 面板后端自动预填（首次打开 `/ui/` 自动带 `?hostname=&port=&secret=` 参数，点一次"添加"即永久连接） |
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
| MT7612U (WiFi 5) | mt76 `mt76x2u` | `kmod-mt76x2u` |

> MT7921AU（WiFi 6E，`kmod-mt7921u`）驱动已自 R12 移除：在 7.4-rc6 × Airoha xhci-mtk 平台上数据面不可用（probe 正常，但任何扫描/关联/收发都触发固件重载 → USB 摘除重枚举），该卡已弃用。删除该包同时不再携带隐藏依赖 mt7921-common/mt792x-usb 与 MT7961 固件；mt76 核心仍由 `kmod-mt76x2u` 保留。

### 无线用户态（重要）

- **wpad-basic-mbedtls**：提供 `wpad` 多合一二进制（hostapd + wpa_supplicant，mbedtls）。没有它只有 hostapd-common（无二进制），AP 模式无法启动。
- **wifi-recover**（自带包）：新版 netifd（ucode 架构）开机时注册无线 handler（`handler_load` → `mac80211.sh dump`）可能静默失败，导致 `network.wireless` 设备列表为空、无线永远不被拉起。该 S99 init 脚本在开机 +45s 后检测，若无线缺失则自动重启 netifd 重建（最多 3 次）。
- 手动应急：`/etc/init.d/network restart`（重建无线设备列表）或 `/etc/init.d/wifi-recover check`。

### hostapd 构建补丁

- `hostapd-patches/999-hostapd-fix-btwt-ubus-build-without-80211be.patch`：上游 972 补丁的 btwt ubus 方法在 `CONFIG_IEEE80211AX` 下调用仅存在于 `CONFIG_IEEE80211BE` 的 `hostapd_ubus_link_hapd()`，wpad-basic-mbedtls（AX=y/BE=空）编译即报 implicit declaration（Run #7 失败原因）。该补丁把调用包进 BE 条件，非 MLO 分支返回 NULL（不可达路径）。CI 编译前注入 `package/network/services/hostapd/patches/`。

## 使用

1. Actions 页面 → `Build nokia_xg-040g-md-ubi OpenONU Firmware` → Run workflow
2. 完成后在 Releases 下载 `.itb`，刷机前校验 `SHA256SUMS.txt`
3. 升级安装：LuCI → 系统 → 备份/升级 上传 `*-squashfs-sysupgrade.itb`
4. 救砖恢复：`*-initramfs-recovery.itb`

> 刷机前务必备份原厂分区与校准数据。仅用于学习研究，请遵守当地法律法规。
