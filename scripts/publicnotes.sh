#!/bin/sh
set -eu

# publicnotes.sh <notes> [root]: Coral's release notes as this repository publishes them. A relative link to a page this repository does not carry keeps its text and loses its target.
usage="usage: publicnotes.sh <notes> [root]"
notes=${1:?$usage}
root=${2:-$(cd "$(dirname "$0")/.." && pwd)}

awk -v root="$root" '
	function carried(target,   path) {
		if (target ~ /^(https?:|mailto:|#)/) return 1
		path = target
		sub(/#.*$/, "", path)
		if (path == "" || path ~ /^(\/|\.\.\/)/ || path ~ /(^|\/)\.\.(\/|$)/) return 0
		return system("test -e \"" root "/" path "\"") == 0
	}
	{
		line = $0
		out = ""
		while (match(line, /\[[^]]*\]\([^)]*\)/)) {
			link = substr(line, RSTART, RLENGTH)
			text = link
			sub(/\]\(.*$/, "", text)
			sub(/^\[/, "", text)
			target = link
			sub(/^\[[^]]*\]\(/, "", target)
			sub(/\)$/, "", target)
			out = out substr(line, 1, RSTART - 1) (carried(target) ? link : text)
			line = substr(line, RSTART + RLENGTH)
		}
		print out line
	}' "$notes"
