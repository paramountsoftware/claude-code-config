#!/usr/bin/env bash
# Claude Code status line.
# Stdin schema: https://code.claude.com/docs/en/statusline
set -u

input="$(cat)"

IFS='|' read -r model_name effort_level pct ctx_size in_tok cc_tok cr_tok dur_ms cost_usd <<<"$(
  jq -r '
    [
      (.model.display_name // "Claude"),
      (.effort.level // ""),
      (.context_window.used_percentage // 0 | tostring),
      (.context_window.context_window_size // 0 | tostring),
      (.context_window.current_usage.input_tokens // 0 | tostring),
      (.context_window.current_usage.cache_creation_input_tokens // 0 | tostring),
      (.context_window.current_usage.cache_read_input_tokens // 0 | tostring),
      (.cost.total_duration_ms // 0 | tostring),
      (.cost.total_cost_usd // 0 | tostring)
    ] | join("|")
  ' <<<"$input"
)"

cwd="$(jq -r '.workspace.current_dir // .cwd // ""' <<<"$input")"
[ -z "$cwd" ] && cwd="$(pwd)"

used_tok=$(( in_tok + cc_tok + cr_tok ))

human_num() {
  awk -v n="$1" 'BEGIN{
    if (n>=1000000) printf "%.1fM", n/1000000;
    else if (n>=1000)    printf "%.1fK", n/1000;
    else                 printf "%d", n;
  }'
}
used_h="$(human_num "$used_tok")"
size_h="$(human_num "$ctx_size")"

dur_s=$(( dur_ms / 1000 ))
h=$(( dur_s / 3600 ))
m=$(( (dur_s % 3600) / 60 ))
s=$(( dur_s % 60 ))
if [ "$h" -gt 0 ]; then
  timer="$(printf '%d:%02d:%02d' "$h" "$m" "$s")"
else
  timer="$(printf '%d:%02d' "$m" "$s")"
fi

pct_int="$(printf '%.0f' "$pct" 2>/dev/null || echo 0)"
if   [ "$pct_int" -ge 85 ]; then pct_color=$'\033[31m'
elif [ "$pct_int" -ge 60 ]; then pct_color=$'\033[33m'
else                              pct_color=$'\033[32m'
fi

cost_fmt="$(printf '$%.2f' "$cost_usd" 2>/dev/null || echo '$0.00')"

branch=""
if git -C "$cwd" --no-optional-locks rev-parse --git-dir >/dev/null 2>&1; then
  branch="$(git -C "$cwd" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null \
        || git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null)"
fi

B=$'\033[1m'; D=$'\033[2m'; R=$'\033[0m'
CYAN=$'\033[36m'; MAGENTA=$'\033[35m'; RED=$'\033[31m'
SEP="${D} · ${R}"

model_seg="${B}${CYAN}${model_name}${R}"

[ -n "$branch" ] && branch_seg="${CYAN}(${RED}${branch}${CYAN})${R}${SEP}" || branch_seg=""

[ -n "$effort_level" ] && effort_seg="${SEP}effort:${MAGENTA}${effort_level}${R}" || effort_seg=""

ctx_seg="${SEP}ctx ${pct_color}${pct_int}%${R} ${D}(${used_h}/${size_h})${R}"
timer_seg="${SEP}${D}\$${R}${cost_fmt#\$} ${D}⏱${R} ${timer}"

printf '%s%s%s%s%s\n' \
  "$branch_seg" "$model_seg" "$effort_seg" "$ctx_seg" "$timer_seg"
