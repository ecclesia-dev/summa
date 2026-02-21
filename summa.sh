#!/bin/sh
# summa: Read the Summa Theologica from your terminal
# License: Public domain

SELF="$0"

get_data() {
	sed '1,/^#EOF$/d' < "$SELF" | tar xzf - -O "$1"
}

if [ -z "$PAGER" ]; then
	if command -v less >/dev/null; then
		PAGER="less -R"
	else
		PAGER="cat"
	fi
fi

show_help() {
	cat >&2 <<'EOF'
usage: summa <part> q<N> [a<N>]
       summa search "<pattern>"

  Parts:
      I        Prima Pars (Part I)
      I-II     Prima Secundae (Part I-II)
      II-II    Secunda Secundae (Part II-II)
      III      Tertia Pars (Part III)

  Examples:
      summa I q1 a1         Part I, Question 1, Article 1
      summa I-II q94 a2     Prima Secundae, Q. 94, Art. 2
      summa II-II q23 a1    Secunda Secundae, Q. 23, Art. 1
      summa III q75 a1      Tertia Pars, Q. 75, Art. 1
      summa I q1            List articles in Question 1
      summa search "natural law"   Search across all parts

  Flags:
      -W       disable line wrapping
      -h       show this help
EOF
	exit 2
}

NOWRAP=0

while [ $# -gt 0 ]; do
	case "$1" in
		-h|--help) show_help ;;
		-W)        NOWRAP=1; shift ;;
		--)        shift; break ;;
		-*)        show_help ;;
		*)         break ;;
	esac
done

if [ $# -eq 0 ]; then
	show_help
fi

if cols=$(tput cols 2>/dev/null); then
	MAX_WIDTH="$cols"
else
	MAX_WIDTH=80
fi

case "$1" in
	search)
		shift
		if [ $# -eq 0 ]; then
			echo "usage: summa search \"<pattern>\"" >&2
			exit 2
		fi
		get_data summa.tsv | awk \
			-v cmd=search \
			-v "pattern=$1" \
			-v "max_width=$MAX_WIDTH" \
			-v "nowrap=$NOWRAP" \
			"$(get_data summa.awk)" | ${PAGER}
		;;
	I|I-II|II-II|III)
		PART="$1"
		shift
		if [ $# -eq 0 ]; then
			show_help
		fi
		# Parse question
		case "$1" in
			q*|Q*)
				Q="${1#[qQ]}"
				shift
				;;
			*)
				echo "error: expected q<N>, got '$1'" >&2
				exit 2
				;;
		esac
		# Parse optional article
		if [ $# -gt 0 ]; then
			case "$1" in
				a*|A*)
					A="${1#[aA]}"
					shift
					;;
				*)
					echo "error: expected a<N>, got '$1'" >&2
					exit 2
					;;
			esac
			get_data summa.tsv | awk \
				-v cmd=article \
				-v "target_part=$PART" \
				-v "target_q=$Q" \
				-v "target_a=$A" \
				-v "max_width=$MAX_WIDTH" \
				-v "nowrap=$NOWRAP" \
				"$(get_data summa.awk)" | ${PAGER}
		else
			get_data summa.tsv | awk \
				-v cmd=question \
				-v "target_part=$PART" \
				-v "target_q=$Q" \
				-v "max_width=$MAX_WIDTH" \
				-v "nowrap=$NOWRAP" \
				"$(get_data summa.awk)" | ${PAGER}
		fi
		;;
	*)
		echo "error: unknown part '$1'" >&2
		echo "  valid parts: I, I-II, II-II, III" >&2
		exit 2
		;;
esac
