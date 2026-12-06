#!/usr/bin/env bash
#
# scripts/refresh-stats.sh — 刷新宣传页首屏的统计数字
#
# 自动抓取（可验证来源）：
#   stars / forks / release 下载数 / release 版本数  ← GitHub API（4 个仓库求和）
#   docker 拉取数                                    ← Docker Hub 公开 API
#   两周独立访客 / 两周 clone 人数                    ← GitHub traffic API（需仓库 owner 权限）
# 手工提供（无公开接口）：
#   飞牛装机数 --fnos N，上架日期 --fnos-since YYYY-MM-DD（脚本自动换算「约 X 天」）
#
# 用法:
#   scripts/refresh-stats.sh --fnos 1977 --fnos-since 2026-11-26
#   scripts/refresh-stats.sh --dry-run                 # 只打印将写入的值，不改文件
#   scripts/refresh-stats.sh --no-traffic --fnos 1977  # 跳过 traffic（无权限/离线时）
#
# 退出码非 0 表示未写入。写完后请目测首屏数字再提交。

set -euo pipefail

REPOS=(wukongdaily/boxadb wukongdaily/boxadb-fnos wukongdaily/boxadb-istoreos wukongdaily/boxadb-ugos)
DOCKER_REPO="wukongdaily/boxadb"

# gh 在本机需要显式配置目录，且不能被 XDG_CONFIG_HOME 干扰
export GH_CONFIG_DIR="${GH_CONFIG_DIR:-$HOME/.config/gh}"
unset XDG_CONFIG_HOME || true

# 按脚本自身位置定位站点根目录（不要求已 git init）
SELF="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(dirname "$SELF")"
TARGET="$ROOT/index.html"
[ -f "$TARGET" ] || { echo "错误：找不到 $TARGET" >&2; exit 1; }

FNOS=""; FNOS_SINCE=""; DRY=0; TRAFFIC=1
while [ $# -gt 0 ]; do
  case "$1" in
    --fnos) FNOS="${2:?--fnos 需要数值}"; shift 2;;
    --fnos-since) FNOS_SINCE="${2:?--fnos-since 需要 YYYY-MM-DD}"; shift 2;;
    --dry-run) DRY=1; shift;;
    --no-traffic) TRAFFIC=0; shift;;
    -h|--help) sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'; exit 0;;
    *) echo "未知参数: $1" >&2; exit 2;;
  esac
done

say(){ printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m注意：\033[0m %s\n' "$*"; }
die(){ printf '\033[1;31m错误：\033[0m %s\n' "$*" >&2; exit 1; }

# GitHub API 偶发 EOF / SSL 瞬断，重试 3 次再判失败。
# 重试提示必须走 stderr —— 否则会被调用方的 $(...) 一起捕获，污染返回值。
ghapi(){
  local i out
  for i in 1 2 3; do
    if out=$(gh api "$@" 2>/tmp/boxadb-home-api.err); then printf '%s' "$out"; return 0; fi
    printf '\033[1;33m注意：\033[0m gh api %s 第 %s 次失败：%s\n' "$*" "$i" "$(tail -1 /tmp/boxadb-home-api.err)" >&2
    sleep 4
  done
  return 1
}

command -v gh >/dev/null 2>&1 || die "需要 gh CLI"
gh auth status >/dev/null 2>&1 || die "gh 未登录，先跑 gh auth login"

# ── GitHub：stars / forks / releases ────────────────────────────
say "抓取 GitHub 数据（${#REPOS[@]} 个仓库）"
stars=0; forks=0; rel_dl=0; rel_cnt=0
for r in "${REPOS[@]}"; do
  meta=$(ghapi "repos/$r" --jq '"\(.stargazers_count) \(.forks_count)"') || die "读取 $r 失败"
  printf '%s' "$meta" | grep -Eq '^[0-9]+ [0-9]+$' || die "$r 返回值异常：[$meta]（多半是重试提示混进了输出），已中止"
  set -- $meta; stars=$((stars + $1)); forks=$((forks + $2))
  n=$(ghapi "repos/$r/releases" --jq 'length') || die "读取 $r releases 失败"
  d=$(ghapi "repos/$r/releases" --jq '[.[].assets[].download_count] | add // 0') || die "读取 $r 下载数失败"
  printf '%s' "$n" | grep -Eq '^[0-9]+$' || die "$r releases 数量异常：[$n]，已中止"
  printf '%s' "$d" | grep -Eq '^[0-9]+$' || die "$r 下载数异常：[$d]，已中止"
  rel_cnt=$((rel_cnt + n)); rel_dl=$((rel_dl + d))
  printf '    %-34s %s★ %s⑂  %s 个 Release / %s 次下载\n' "$r" "$1" "$2" "$n" "$d"
done

# ── Docker Hub 拉取数 ───────────────────────────────────────────
pulls=""
for i in 1 2 3; do
  p=$(curl -fsS --max-time 20 "https://hub.docker.com/v2/repositories/${DOCKER_REPO}/" 2>/dev/null \
      | python3 -c 'import sys,json;print(json.load(sys.stdin)["pull_count"])' 2>/dev/null) || p=""
  if [ -n "$p" ]; then pulls="$p"; break; fi
  printf '\033[1;33m注意：\033[0m Docker Hub 第 %s 次未取到，重试…\n' "$i" >&2; sleep 3
done
if [ -n "$pulls" ]; then
  printf '%s' "$pulls" | grep -Eq '^[0-9]+$' || die "Docker 拉取数格式异常：[$pulls]"
  printf '    %-34s %s 次拉取\n' "$DOCKER_REPO" "$pulls"
else
  warn "Docker Hub API 未取到数据，保留页面现有拉取数"
fi

# ── GitHub traffic（14 天，owner 权限）───────────────────────────
visitors=""; clones=""
if [ "$TRAFFIC" = 1 ]; then
  v=0; c=0; ok=1
  for r in "${REPOS[@]}"; do
    a=$(ghapi "repos/$r/traffic/views" --jq '.count' 2>/dev/null) || { ok=0; break; }
    b=$(ghapi "repos/$r/traffic/clones" --jq '.count' 2>/dev/null) || { ok=0; break; }
    v=$((v + a)); c=$((c + b))
  done
  if [ "$ok" = 1 ]; then visitors=$v; clones=$c
    printf '    %-34s %s 独立访客 / %s 人 clone（近 14 天）\n' "traffic 合计" "$v" "$c"
  else
    warn "traffic API 不可用（需仓库写权限），保留页面现有访客与 clone 数"
  fi
else
  warn "已按 --no-traffic 跳过访客与 clone 数"
fi

# ── 飞牛装机：只能手填，日期自动换算天数 ─────────────────────────
fnos_age=""
if [ -n "$FNOS" ]; then
  if [ -n "$FNOS_SINCE" ]; then
    fnos_age=$(python3 -c "
import datetime,sys
d=datetime.date.fromisoformat('$FNOS_SINCE'); n=(datetime.date.today()-d).days
print(f'{d.month:02d}-{d.day:02d} 上架，约 {n} 天')" 2>/dev/null) || die "--fnos-since 格式应为 YYYY-MM-DD"
  else
    warn "给了 --fnos 但没给 --fnos-since，上架天数说明保持不变"
  fi
else
  warn "未提供 --fnos，飞牛装机数保持页面现值"
fi

ASOF=$(date +%Y-%m-%d)

# ── 汇总待写入值 ────────────────────────────────────────────────
declare -a KV=()
KV+=(stars="$stars"); KV+=(forks="$forks"); KV+=(rel_dl="$rel_dl"); KV+=(rel_cnt="$rel_cnt")
[ -n "$pulls" ]   && KV+=(pulls="$pulls")
[ -n "$visitors" ] && KV+=(visitors="$visitors")
[ -n "$clones" ]  && KV+=(clones="$clones")
[ -n "$FNOS" ]    && KV+=(fnos="$FNOS")
[ -n "$fnos_age" ] && KV+=(fnos_age="$fnos_age")
KV+=(asof="$ASOF")

# ── 合理性闸：不可能的值说明抓取失败，宁可不写 ───────────────────
[ "$stars" -gt 0 ]   || die "stars 合计为 0，明显异常，已中止（未写入任何文件）"
[ "$rel_cnt" -gt 0 ] || die "Release 总数为 0，明显异常，已中止（未写入任何文件）"
[ "$forks" -gt 0 ]   || die "fork 合计为 0，明显异常，已中止（未写入任何文件）"

say "将写入 index.html："
for kv in "${KV[@]}"; do printf '    %-10s = %s\n' "${kv%%=*}" "${kv#*=}"; done

if [ "$DRY" = 1 ]; then
  say "（--dry-run）未改动任何文件"
  exit 0
fi

python3 - "$TARGET" "${KV[@]}" <<'PY'
import re, sys, pathlib
target, *pairs = sys.argv[1:]
vals = dict(p.split("=", 1) for p in pairs)
p = pathlib.Path(target); s = p.read_text(encoding="utf-8")

def fmt(n):
    return f"{int(n):,}" if str(n).isdigit() else n

missing = []
replaced = {}
for key, val in vals.items():
    pat = re.compile(r'(<[^>]*\bdata-stat="' + re.escape(key) + r'"[^>]*>)(.*?)(</[^>]+>)', re.S)
    hits = len(pat.findall(s))
    if hits == 0:
        missing.append(key); continue
    # 同一个 key 可能在多处出现（如数据条与正文各一次），必须全部替换，否则会留下过期数字
    s = pat.sub(lambda m, v=fmt(val): m.group(1) + v + m.group(3), s)
    replaced[key] = hits

left = re.findall(r'data-stat="([a-z_]+)"', s)
unfilled = [k for k in left if k not in vals]
multi = {k: v for k, v in replaced.items() if v > 1}
if multi:
    print("  多处同步更新：" + ", ".join(f"{k}×{v}" for k, v in sorted(multi.items())))
if missing:
    sys.exit("页面里找不到这些标记：" + ", ".join(missing))
if unfilled:
    print("注意：页面还有未更新的标记 " + ", ".join(sorted(set(unfilled))))
p.write_text(s, encoding="utf-8")
print("已写入 " + target)
PY

say "完成。请目测首屏数字与「数据截至」日期，确认后再提交。"
