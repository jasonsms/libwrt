# 太乙 ER1 · LiBwrt 25.12 · APK

只构建 **JDCloud RE-CS-07**（`jdcloud,re-cs-07`，qualcommax/ipq60xx）。使用 Nginx、uWSGI、Vantage、自签名证书和 LAN 绑定的 Dropbear。保留 NSS、ECM、PPPoE、IPv6、WireGuard、USB 存储和 QuickFile。镜像不带无线驱动。

默认保留 [HTTPS 管理入口](https://192.168.10.1/)。家庭网段 `192.168.10.0/24` 也可直接访问 [HTTP 管理入口](http://192.168.10.1/)，无需跳转到 HTTPS。HTTP 会明文传输密码和会话信息，仅适合可信内网。此例外仅匹配上述 IPv4 地址和网段，不新增 WAN 放行规则。若更改 LAN 地址或网段，请同步调整 `/etc/nginx/conf.d/er1-home-http.conf`，或继续使用 HTTPS。

## 下载与升级

在 [Releases](https://github.com/jasonsms/libwrt/releases) 下载同一次发布中的文件。升级前在路由器上执行 `ubus call system board` 确认板型，核对 `sha256sums.txt` 并准备好恢复途径。运行 OpenWrt 的设备使用适配该设备的 `sysupgrade.bin`。不要把 factory、APK 或其他板型镜像当作升级包。

**首次从 opkg 迁移到 APK 建议干净升级。** 预先离线备份原固件、网络、防火墙、SSH 密钥、PassWall 节点和规则、SmartDNS 配置及数据盘。fn-knock 在维护页导出 .knock，另行备份 /etc/fn-knock 和 /etc/config/fn-knock。保留配置时先清理之前专用于 p27 的 rc.local 或 fstab 项，避免重复挂载。升级后按需分项恢复，跳过旧 opkg 数据库、24.10 软件源、Overlay 和旧内核模块。

| 附件 | 用途 |
| --- | --- |
| `*.manifest` | 当前镜像的实际软件版本 |
| `er1-apk-*.tar.gz` | 同批 APK 与签名索引，默认含后装插件和备用模块 |
| `kmods_*.tar.gz` | 独立的内核模块归档，原目录结构，仅供同批固件使用 |
| `public-key.pem` | 本批索引的公钥，已随镜像内置 |
| `er1.config`、`er1-sources.txt`、`*.buildinfo` | 最终配置、实际源码版本和构建信息 |

## 默认内置组件和后装应用

Vantage 首页内置实验性插件 `luci-app-vantage-traffic` 和简体中文包，保留 NSS 加速。打开首页，等待两次采样后，在客户端列表和设备详情中查看共享 LAN 口下各设备的实时速率。当前版本的“流量大户”排行不包含这些共享端口数据。

插件通过连接跟踪和邻居表识别设备，仅在查看首页时采样，状态保存在内存目录 `/var/run/vantage-traffic`。同一网段内的桥接流量、部分加速连接和采样间隔内结束的短连接可能未计入。查看整机累计收发量请使用 WAN 接口计数器。

默认镜像内置 SmartDNS、LuCI 配置页和独立统计面板 smartdns-ui。保留 S94 启动顺序和 DNS 优化。仅对 luci-app-smartdns 关闭 jsmin，避免订阅地址中的 `https://` 被截断。构建会从最终镜像提取网页并检查 JavaScript 语法、订阅地址、面板插件和首页。

Hysteria 和 GeoView 由锁定的 PassWall 软件源编译，随固件安装到 `/usr/bin`。升级前请从自定义备份列表中移除手工复制的核心文件和旧 smartdns.js，避免覆盖镜像中的新版文件。保留自己的配置和规则。全新安装后请按实际 DNS 转发关系配置并启用 SmartDNS，统计面板的监听地址仍由用户配置决定。

PassWall 面板和 fn-knock 默认从同批离线仓库后装。fn-knock 使用[作者发布的 A53 APK](https://github.com/kci-lnk/fn-knock-turborepo/releases/tag/v2.6.5)，构建时校验 SHA-256，原包内容不变。Xray、sing-box 和两份 Geo 数据已经分别由镜像内的 APK 管理。后装时不要再强制覆盖这些文件。

核对发布校验值后，把 `er1-apk-*.tar.gz` 解压到空间充足的目录，例如已确认挂载的数据盘或 USB 存储。进入解压出的 `er1-apk` 目录，以下示例先离线模拟安装。8 GB 机器可使用外接存储。避免在内存不足时直接往 `/tmp` 解包整个仓库。

```sh
repo="file://$PWD/packages.adb"
apk --repositories-file /dev/null --repository "$repo" --no-network add --simulate \
    luci-app-passwall fn-knock
```

确认依赖无误后删除 `--simulate`，也可以仅保留需要的包名。如果系统报告签名或内核依赖不匹配，先核对是否使用了对应发布的附件。不要关闭签名检查。

在线源使用 ImmortalWrt 25.12-SNAPSHOT 的五个 A53 用户态仓库。它们会滚动更新。优先使用发布附件安装插件，内核和 NSS 模块只使用同批文件。避免整机 `apk upgrade`。固件内置本次构建公钥及 25.12 公钥，私钥不在发布物中。

## 8 GB 与 64 GB 共用固件

每次正常启动由 `S15er1-p27` 同步检查。8 GB 原版按整盘容量退出。扩容设备需满足 MMC 类型，整盘 54–64 GiB，p27 为独立的 44–56 GiB ext4 分区，且没有重叠、占用或只读状态。只用于已确认 p27 是数据盘的机器。脚本不分区、不格式化、不迁移原来的 `/overlay`。

脚本先为安全空目录建立只读 tmpfs，再挂载 `/dev/mmcblk0p27`。成功时同一路径在 mountinfo 中可见两层。挂载失败时保护层阻止向小容量 Overlay 写入。已有文件、符号链接、已有外部挂载、设备无法识别或保护层创建失败时，脚本保留现场，此时不能假设目录受保护。应用应根据 `ready` 的退出码决定是否使用该路径。SmartDNS 的基础配置建议保留在系统盘。早于 S15 的任务不能依赖该目录。

```sh
logread -e er1-p27
awk '$5=="/mnt/p27"' /proc/self/mountinfo
/etc/init.d/er1-p27 ready && df -h /mnt/p27
```

8 GB 机器的 `ready` 返回非零是预期行为。排除故障后可执行 `/etc/init.d/er1-p27 start`，再检查 `ready`。停用前应先解除服务对数据盘的依赖，执行 `/etc/init.d/er1-p27 disable` 后重启。

## 构建

[Build WRT](https://github.com/jasonsms/libwrt/actions/workflows/build_wrt.yml) 用于测试。[Release WRT](https://github.com/jasonsms/libwrt/actions/workflows/release_wrt.yml) 调用同一个构建流程，校验后在独立任务中发布原始产物。`cold_build` 跳过旧缓存恢复。缓存仅包括 .ccache、host 和 toolchain，按源码、配置及片段隔离。构建检查覆盖实际包清单、内核大小、S15、软件源、公钥和关键文件。硬件转发、拨号、DNS、Web 管理及冷启动仍需实机验证。

本地推荐 Ubuntu 24.04。默认构建还需要 Node.js 24、npm、Clang 和 libclang-dev，依赖见 [构建工作流](.github/workflows/build_wrt.yml)。使用独立源码目录。构建会重置仓库下的 `libwrt/` 或 `action_build/` 专用检出目录，请勿在其中保存个人改动。

```bash
git clone https://github.com/jasonsms/libwrt.git
cd libwrt
./build.sh jdcloud_ipq60xx_libwrt config_preview
./build.sh jdcloud_ipq60xx_libwrt debug
./build.sh jdcloud_ipq60xx_libwrt
bash wrt_core/verify-image.sh
```

`config_preview` 只展示配置顺序，`debug` 执行到 defconfig。完整编译输出到 `firmware/`。保留原来的 `container` 与 `container_debug` 入口。更新版本时核对 [机型基线](wrt_core/compilecfg/jdcloud_ipq60xx_libwrt.ini)、[源码锁定表](wrt_core/sources.lock)、[代理核心配方](wrt_core/packages) 和相关校验值。

配置依次为公共配置、机型、片段，重复符号取最后一个值。默认启用 `nss,kmods_zk,after_install`。`nss` 提供平台依赖，`kmods_zk` 构建备用模块，`after_install` 内置 SmartDNS 及两个面板，并准备 PassWall 和 fn-knock 后装包。可追加 `proxy` 将 PassWall 面板直接装入镜像，或追加 `docker_deps` 补齐 Docker 运行依赖。Actions 使用 `add_fragments` 和 `remove_fragments`，本地使用同名大写环境变量 `ADD_CONFIG_FRAGMENTS` 和 `REMOVE_CONFIG_FRAGMENTS`，多个名称以逗号分隔。

```bash
ADD_CONFIG_FRAGMENTS=proxy,docker_deps ./build.sh jdcloud_ipq60xx_libwrt config_preview
```
