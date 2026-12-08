# 盒子助手 BoxADB · 介绍站

BoxADB 的对外宣传/落地站，多页静态站、零 JS 依赖，部署在 GitHub Pages。

- 站点地址：https://wukongdaily.github.io/boxadb-home/
- 应用本体（网页版）在另一个位置：https://wukongdaily.github.io/boxadb/

## 页面结构

```
index.html          首页：封面 + 数据 + 功能卡入口 + 四种装法摘要 + 设备/浏览器表 + 精选 FAQ
features.html       功能：六项功能各配一张真实界面截图（16:9）
install.html        安装：四种形态的命令、Compose 写法、host 网络与数据卷等坑、选型对照表
faq.html            常见问题：HTTPS 说明（配手机截图）+ 连接/授权/部署 共 13 条
changelog.html      更新日志：由脚本从主仓 CHANGELOG.md 生成，不要手改
css/site.css        配色与 boxadb 应用本体一致（--accent:#3ddc84）
assets/             图片与图标
scripts/
  refresh-stats.sh          刷新首屏统计数字（GitHub / Docker Hub / 飞牛装机手填）
  make-changelog-page.mjs   从 ../boxadb/CHANGELOG.md 生成 changelog.html
.nojekyll           跳过 Jekyll 构建，原样发布
```

## 更新日志怎么维护

真源只有一个：主仓 `boxadb/CHANGELOG.md`（按日期倒序，写给用户看的白话）。
宣传站这页是产物 —— 改完主仓那份，在这里跑一次：

```bash
node scripts/make-changelog-page.mjs        # 默认读 ../boxadb/CHANGELOG.md
```

不要直接编辑 `changelog.html`，下次生成会被覆盖。

## 图片约定（重要）

- `img { max-width:100%; height:auto }`，HTML 里的 `width`/`height` 属性必须写**图片原始像素尺寸**，
  只用于占位算比例，不得凭感觉填 —— 之前变形就是因为写了 1280×720 而原图是 3860×2180。
- 各图原始比例：`fnos-*.jpg` / `cover-docker.jpg` = 1920×1080（16:9）；
  `istoreos.jpg` = 3816×1644（约 2.32:1）；`https-login.jpeg` = 2180×4820（竖图，用 `.shot-tall` 限宽）。
- 不裁剪、不压缩比例；要改构图就换图，不要拉伸。

## 统计数字怎么更新

首屏 8 组数字默认写死在 `index.html` 里，用脚本刷新（数字全部带 `data-stat` 标记，脚本按标记定位，不靠正则猜位置）：

```bash
scripts/refresh-stats.sh --dry-run --fnos 1977 --fnos-since 2026-11-26   # 先看会写什么
scripts/refresh-stats.sh --fnos 1977 --fnos-since 2026-11-26             # 实际写入
```

自动来源：Star / Fork / Release 下载与版本数（GitHub API，4 个仓库求和）、Docker Hub 拉取数、
近 14 天独立访客与 clone 人数（GitHub traffic API，需仓库 owner 权限，用本机 gh 登录态）。

必须手填：`--fnos` 飞牛装机数（商店后台无公开 API）；`--fnos-since` 上架日期，脚本会自动换算成
「约 N 天」写进说明文字。`--no-traffic` 可在无权限时跳过访客数，保留页面原值。

每次写入都会自动把「数据截至」日期改成当天。改完请目测首屏再提交。

## 访问统计（Microsoft Clarity）

GitHub Pages 不提供站点访问日志，仓库 Traffic 也只统计 GitHub 上的页面与 clone，
所以统计靠 Clarity 采集脚本。项目 ID：`zoais54d3z`，注入在 4 个页面的 `<head>` 末尾（异步，被拦截不影响页面）。

`js/track.js` 给带 `data-track` 的元素绑定自定义事件，Clarity 未加载时静默降级：

| 事件 | 触发位置 | 想回答的问题 |
|---|---|---|
| `donate_click` | 导航栏心形图标 | 捐助入口有没有人真的点 |
| `open_webapp_click` | 「打开网页版」各处 | 看完介绍有多少人去用 |
| `install_desktop` | Releases / 下载桥接程序 | 桌面版需求量 |
| `install_docker` | Docker Hub 链接 | Docker 版需求量 |
| `install_fnos` | 飞牛版仓库链接 | 飞牛版需求量 |
| `install_istoreos` | iStoreOS 版仓库链接 | iStoreOS 版需求量 |
| `video_click` | B 站教程链接 | 有多少人要看视频才动手 |

新增可点入口时，给 `<a>` 加 `data-track="事件名"` 即可，事件名只用字母数字下划线。

### 渠道归因（UTM）

在站外贴链接时带来源参数，Clarity 的来源报表才能拆渠道：

```
B 站简介     https://wukongdaily.github.io/boxadb-home/?utm_source=bilibili&utm_campaign=video
飞牛论坛     https://wukongdaily.github.io/boxadb-home/?utm_source=fnos_club
微信群/公众号 https://wukongdaily.github.io/boxadb-home/?utm_source=wechat
```

注意：`github.io` 在境内访问本身不稳定，打不开的人不会上报，**任何统计口径都会系统性偏低**。

## 本地预览

```bash
cd boxadb-home
python3 -m http.server 8090
# 打开 http://localhost:8090
```

## 发布

仓库设置 Pages：Source 选 `Deploy from a branch` → `main` / `/ (root)`。

## 维护约定

- 页面里的数字（Star / 装机 / 拉取）来自 GitHub API 与飞牛开发者中心概览页，改动时同步更新
- 安装命令必须与 `boxadb/README.md`、`INSTALL-docker.md` 保持一致，不要在这里单独发明参数
- 导航栏 `BoxADB` 位置已换成捐助入口（心形图标 → https://wkdaily.cpolar.cn/01，4 个页面都有）。
  图标用内联 SVG，不引 iconfont / 任何外部 CDN，保持站点零外部依赖。
- 页脚暂无收费入口；要加打赏/代配置/厂商合作入口时，先确认放哪一节、以什么口径写
