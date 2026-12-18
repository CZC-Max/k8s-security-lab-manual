# 云安全靶场实训手册

> 一套跑在 4 台 Ubuntu 虚机上的 **K8S + Ceph + Ceph-CSI + Kubernetes Goat** 实训环境：怎么用、每台节点干什么、后续怎么维护，文档 + 部署清单 + 搭建脚本都在这里。
> 整理日期：2026-12-18

## 脱敏说明（公开版）

本仓库已做脱敏：**不含真实内网地址、密码、密钥**。文档和清单里用到的占位符如下，照着搭/照着练之前先整体替换成你自己的值：

| 占位符 | 含义 | 怎么拿到 |
|---|---|---|
| `<MASTER1_IP>` / `<MASTER2_IP>` / `<MASTER3_IP>` | 3 台控制面节点 IP（master1/2/3） | `kubectl get nodes -o wide` 或你的虚机地址 |
| `<WORKER1_IP>` | 工作节点 IP（worker1，所有业务 Pod 都在这台） | 同上 |
| `<ESXI_HOST_IP>` | 内网 ESXi 主机地址 | 你自己管理 ESXi 时用 |
| `<CEPH_FSID>` | Ceph 集群 ID | 在 Ceph 节点执行 `ceph fsid` |
| `<你的用户名>` | SSH / sudo 登录账号 | 建虚机时自己设的 |

YAML 清单、shell/Python 脚本里同样用了这些占位符（文件顶部有 `# 已脱敏` 注释提醒），用之前替换即可。

## 目录结构

| 文件 / 目录 | 用途 | 什么时候看 |
|---|---|---|
| `01-使用教程（可传语雀）.md` | 环境是什么 → 怎么访问 → 练前 30 秒检查 → 11 个场景逐个说明 → CKS 防守复盘 → 命令速查 → 排错速查 | **上手练就看这份**（可直接传语雀） |
| `02-环境介绍与运维手册.md` | 每台节点在干什么、软硬件版本、CKS 加固项、Ceph/CSI/网络布局、日常维护、证书续期、故障处理、备份策略、安全边界 | 维护 / 交接 / 排障时看 |
| `03-状态快照-2026-12-18.txt` | 当天实测的集群、Ceph、Pod、端口状态 | 对照「正常长什么样」 |
| `04-部署清单备份/` | `ceph-csi/`：Ceph-CSI v3.12.0 改造清单 + `install.sh` + 生成脚本；`goat/`：Goat 改造清单（命名空间/镜像/资源限制已调）+ 端口转发服务 + `metadata-db` helm chart + 生成脚本 | 要重装 / 改配置时用 |
| `05-搭建脚本备份/` | 搭建与 CKS 加固过程中的脚本（k8s_*、ceph_*、远程执行小工具） | 复盘 / 复现时参考 |
| `06-整包压缩/` | 本目录的 tar.gz 整包（不含 `.git`） | 拷走备份用 |
| `07-从零搭建教程.md` | 从建虚机到 Goat 上线的**分阶段搭建步骤**（阶段 0~10）：每阶段做什么、在哪台做、跑哪个脚本、怎么验证、踩过什么坑；对应脚本在 `05`、清单在 `04` | **要从零复现这套环境就看这份** |

## 最短上手路径

> 两条路选一条：**已经有一套搭好的环境** → 按下面 1~4 上手；**要从零搭一套** → 直接看 `07-从零搭建教程.md`（阶段 0~10，每步带验证）。

1. 看 `01-使用教程` 第一、二节 → 浏览器打开 `http://<MASTER1_IP>:1234`（Goat 首页，7 个端口 1230~1236 对应各场景）。
2. 每次开练前跑一遍 `01` 第三节「30 秒检查」。
3. 环境出问题 → `01` 第六节速查，或 `02` 第五节故障处理。
4. 想看懂每台节点职责 / 长期维护 → `02`。

## 关键设计（复用时必看）

- **命名空间隔离**：`default` 已设 PSA `enforce=restricted`（加固项，别放松）；Goat 所有场景放在 `goat` + `big-monolith` + `secure-middleware`，这三个命名空间打了 `privileged` 标签。
- **存储联动**：Ceph 池 `kubernetes` + Ceph 用户 `client.kubernetes` → StorageClass `csi-rbd-sc`（ext4、可扩容、回收策略 Delete）→ 建 PVC 自动切 RBD 镜像，删 PVC 自动回收。CSI Secret 由 `04-部署清单备份/ceph-csi/install.sh` 现场从 `ceph auth get-key client.kubernetes` 生成，**不在仓库里**。
- **CSI 改造点**：`ceph-config` 卷用 `emptyDir`（v3.12 要写 `/etc/ceph/keyring`）；provisioner `replicas: 1` + `strategy: Recreate`；`--feature-gates=HonorPVReclaimPolicy=true,Topology=false`；nodeplugin 加 `tolerations: [{operator: Exists}]`。
- **Goat 改造点**：镜像统一 `:latest` + `imagePullPolicy: IfNotPresent`；首页 initContainer `patch-links` 把 `127.0.0.1:123x` 改写成 `<MASTER1_IP>:123x`（换 IP 记得重放 `08-kubernetes-goat-home.yaml`）；`internal-proxy` 内存限制已放宽到 info-app 160Mi / internal-api 128Mi；`insecure-rbac` 保留官方故意留的 `superadmin` SA（绑 cluster-admin）。

## 免责与边界

- 这套环境**故意保留漏洞**（特权容器、高权限 SA、SSRF 等），仅用于内网/本地学习，**不要映射到公网**，不要放任何真实数据或真实密码。
- 仓库内容为个人学习整理，命令与脚本请在自己可支配的环境里使用。
