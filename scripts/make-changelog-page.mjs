#!/usr/bin/env node
// 从主仓的 CHANGELOG.md 生成宣传站的 changelog.html。
// 真源只有一份（主仓 CHANGELOG.md），宣传站是产物：改完主仓跑一次本脚本即可。
// 用法：node scripts/make-changelog-page.mjs [../CHANGELOG 的路径]
import fs from 'node:fs';
import path from 'node:path';

const SRC = process.argv[2] || path.join('..', 'boxadb', 'CHANGELOG.md');
const OUT = 'changelog.html';
const REPO = 'https://github.com/wukongdaily/boxadb/blob/main/CHANGELOG.md';

if (!fs.existsSync(SRC)) {
  console.error(`找不到 ${SRC} —— 请把主仓 boxadb 与本仓库放在同一父目录下，或显式传入路径。`);
  process.exit(1);
}

const md = fs.readFileSync(SRC, 'utf8');
const entries = [];
let cur = null;
for (const line of md.split(/\r?\n/)) {
  const h = line.match(/^##\s+(\d{4}-\d{2}-\d{2})\s*$/);
  if (h) { cur = { date: h[1], items: [] }; entries.push(cur); continue; }
  if (/^#\s/.test(line)) { cur = null; continue; }
  const it = cur && line.match(/^-\s+(.*)$/);
  if (it) cur.items.push(it[1]);
}
if (!entries.length) { console.error('没解析出任何日期段落，未生成。'); process.exit(1); }
entries.sort((a, b) => b.date.localeCompare(a.date));

const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const inline = s => esc(s).replace(/\*\*(.+?)\*\*/g, '<b>$1</b>').replace(/`([^`]+)`/g, '<code>$1</code>');

const body = entries.map(e => `
    <section class="cl-day">
      <h2>${e.date}</h2>
      <ul>${e.items.map(i => `        <li>${inline(i)}</li>`).join('\n')}</ul>
    </section>`).join('\n');

const html = `<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="UTF-8" />
<meta name="viewport" content="width=device-width, initial-scale=1.0" />
<title>更新日志 — 盒子助手 BoxADB</title>
<meta name="description" content="盒子助手 BoxADB 的更新记录：新手引导、设备日期、一键修改NTP、无线调试配对、iOS 选包修复等，按日期倒序，面向使用者描述。" />
<meta property="og:type" content="article" />
<meta property="og:title" content="盒子助手 BoxADB · 更新日志" />
<meta property="og:description" content="按日期倒序的更新记录，只写你能感觉到的变化。" />
<meta property="og:image" content="https://wukongdaily.github.io/boxadb-home/assets/cover-docker.jpg" />
<link rel="icon" href="favicon.ico" sizes="any" />
<link rel="icon" type="image/png" href="assets/logo.png" />
<link rel="stylesheet" href="css/site.css" />
</head>
<body>

<nav class="nav">
  <div class="wrap nav-in">
    <a class="nav-brand" href="index.html">
      <img src="assets/logo.png" alt="" width="26" height="26" />
      <span>盒子助手</span>
      <a class="donate" href="https://wkdaily.cpolar.cn/01" target="_blank" rel="noopener"
         title="支持后续更新 · 在新窗口打开" aria-label="捐助支持，在新窗口打开">
        <svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="1.9"
             stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
          <path d="M20.8 5.1a5.4 5.4 0 0 0-7.7 0L12 6.2l-1.1-1.1a5.4 5.4 0 0 0-7.7 7.7l1.1 1.1L12 21.4l7.7-7.5 1.1-1.1a5.4 5.4 0 0 0 0-7.7Z"/>
        </svg>
      </a>
    </a>
    <div class="nav-links">
      <a href="features.html">功能</a>
      <a href="install.html">安装</a>
      <a href="faq.html">常见问题</a>
      <a href="changelog.html" class="on">更新日志</a>
      <a href="https://github.com/wukongdaily/boxadb" rel="noopener">GitHub</a>
    </div>
    <a class="btn btn-primary btn-sm" href="https://wukongdaily.github.io/boxadb/" rel="noopener">打开网页版</a>
  </div>
</nav>

<header class="page-head">
  <div class="wrap">
    <p class="crumb"><a href="index.html">首页</a> / 更新日志</p>
    <h1>更新日志</h1>
    <p>按日期倒序，只写你能感觉到的变化。本页由主仓库的 <code>CHANGELOG.md</code> 生成，真源只有一份。</p>
  </div>
</header>

<main>
<section class="tight">
  <div class="wrap-narrow">
${body}

    <div class="pager">
      <a href="index.html"><span class="lbl">上一页</span>首页</a>
      <a href="${REPO}" target="_blank" rel="noopener" style="margin-left:auto"><span class="lbl">原始文件</span>在 GitHub 上查看 CHANGELOG.md →</a>
    </div>
  </div>
</section>
</main>

<footer class="foot">
  <div class="wrap foot-in">
    <div class="foot-links">
      <a href="index.html">首页</a>
      <a href="features.html">功能</a>
      <a href="install.html">安装</a>
      <a href="faq.html">常见问题</a>
      <a href="changelog.html">更新日志</a>
      <a href="https://github.com/wukongdaily/boxadb" rel="noopener">主仓库</a>
      <a href="https://hub.docker.com/r/wukongdaily/boxadb" rel="noopener">Docker Hub</a>
      <a href="https://space.bilibili.com/250915741" rel="noopener">B 站</a>
    </div>
    <p class="muted">盒子助手 BoxADB · 开源 MIT</p>
  </div>
</footer>

</body>
</html>
`;

fs.writeFileSync(OUT, html);
console.log(`已生成 ${OUT}：${entries.length} 个日期，共 ${entries.reduce((n, e) => n + e.items.length, 0)} 条`);
