#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

mode=${1:-list}

files() {
    tracked=$(git ls-files) || { echo "comments.sh: git ls-files failed" >&2; exit 1; }
    [ -n "$tracked" ] || { echo "comments.sh: no tracked files" >&2; exit 1; }
    git ls-files -- '*.swift' '*.sh' '*.yml' '*.yaml' '*.toml' '*.xcconfig' '*.ts' '*.mjs' '*.js' '*.astro' '*.css' \
        'Makefile' '*.gitignore' '.gitattributes' '.gitmodules' |
        grep -v '^Vendor/' |
        while read -r f; do [ -f "$f" ] && printf '%s\n' "$f"; done
}

list() {
    files | while read -r f; do
        case "$f" in
            *.swift | *.xcconfig | *.ts | *.mjs | *.js) style=slash ;;
            *.astro) style=astro ;;
            *.css) style=css ;;
            *) style=hash ;;
        esac
        awk -v style="$style" -v file="$f" '
            function hit() { print file ":" FNR ": " $0 }
            function code(s) { gsub(/"([^"\\]|\\.)*"/, "\"\"", s); gsub(/\047[^\047]*\047/, "\"\"", s); gsub(/`[^`]*`/, "\"\"", s); return s }
            {
                line = $0
                trimmed = line; sub(/^[ \t]+/, "", trimmed)
                if (block) { hit(); if (index(line, endmark)) block = 0; next }
                if (style == "hash") {
                    if (FNR == 1 && trimmed ~ /^#!/) next
                    if (trimmed ~ /^#/) { hit(); next }
                    if (code(line) ~ /[ \t]#[ \t]/) hit()
                    next
                }
                if (FNR == 1 && trimmed ~ /^\/\/ swift-tools-version/) next
                gsub(/\/\* @[a-z-]+ \*\//, "", line)
                if (line ~ /\/\/ x-release-please-/) next
                if (FNR == 1 && trimmed ~ /^#!/) next
                if (trimmed ~ /^\/\//) { hit(); next }
                if (trimmed ~ /^\/\*/) { hit(); if (!index(substr(trimmed, 3), "*/")) { block = 1; endmark = "*/" }; next }
                if (style == "astro" && trimmed ~ /^<!--/) { hit(); if (!index(trimmed, "-->")) { block = 1; endmark = "-->" }; next }
                if (style == "astro" && trimmed ~ /^\{\/\*/) { hit(); if (!index(trimmed, "*/")) { block = 1; endmark = "*/" }; next }
                c = code(line)
                if (style != "css" && c ~ /[^:\/][ \t]+\/\/[ \t]/) { hit(); next }
                if (c ~ /\/\*.*\*\//) hit()
            }' "$f"
    done
}

baseline=scripts/comments-baseline.txt

over() {
    list | cut -d: -f1 | sort | uniq -c | awk '{ print $2, $1 }' |
        awk 'NR == FNR { allowed[$1] = $2; next } $2 > ($1 in allowed ? allowed[$1] : 0) {
            print $1 ": " $2 " comment lines, allowed " ($1 in allowed ? allowed[$1] : 0) }' "$baseline" -
}

case "$mode" in
    list) list ;;
    check)
        hits=$(over)
        if [ -n "$hits" ]; then
            echo "Comments are banned. Delete them, or move a decision into its docs/architecture note (see the delete-comment skill). Over the baseline in $baseline:"
            echo "$hits"
            exit 1
        fi
        ;;
    ratchet)
        hits=$(over)
        if [ -n "$hits" ]; then echo "The baseline only goes down. Over it:"; echo "$hits"; exit 1; fi
        list | cut -d: -f1 | sort | uniq -c | awk '{ print $2, $1 }' > "$baseline"
        echo "$(awk '{ n += $2 } END { print n + 0 }' "$baseline") comment lines left in $(wc -l < "$baseline" | tr -d ' ') files"
        ;;
    count) list | cut -d: -f1 | sort | uniq -c | awk '{ print $2, $1 }' ;;
    total) list | wc -l | tr -d ' ' ;;
    *) echo "usage: scripts/comments.sh [list|count|total|check|ratchet]" >&2; exit 2 ;;
esac
