#!/usr/bin/awk -f
# summa.awk: Format and display Summa Theologica data
# License: Public domain

BEGIN {
    FS = "\t"
    width = (max_width+0 > 0) ? max_width+0 : 80
}

function wrap(text, prefix,    words, nw, line, i, out) {
    if (nowrap) { return text }
    nw = split(text, words, " ")
    line = ""
    out = ""
    for (i = 1; i <= nw; i++) {
        if (line == "") {
            line = words[i]
        } else if (length(line) + 1 + length(words[i]) > width) {
            out = out (out != "" ? "\n" prefix : "") line
            line = words[i]
        } else {
            line = line " " words[i]
        }
    }
    if (line != "") out = out (out != "" ? "\n" prefix : "") line
    return out
}

function unescape(s) {
    gsub(/\\n/, "\n", s)
    return s
}

function section_label(sec) {
    if (sec == "title") return ""
    if (sec == "sed_contra") return "ON THE CONTRARY"
    if (sec == "respondeo") return "I ANSWER THAT"
    if (sec == "question_title") return ""
    if (sec ~ /^objection\./) {
        n = sec; sub(/^objection\./, "", n)
        return "OBJECTION " n
    }
    if (sec ~ /^reply\./) {
        n = sec; sub(/^reply\./, "", n)
        return "REPLY TO OBJECTION " n
    }
    return sec
}

# cmd=article: show a specific article
cmd == "article" {
    if ($1 == target_part && $2+0 == target_q+0 && $3+0 == target_a+0) {
        if (!header_shown) {
            printf "\n  %s, Question %d, Article %d\n", $1, $2+0, $3+0
            header_shown = 1
        }
        sec = $4
        txt = unescape($5)
        label = section_label(sec)
        if (sec == "title") {
            printf "  %s\n\n", wrap(txt, "  ")
            found = 1
        } else {
            if (label != "") printf "  ── %s ──\n\n", label
            printf "  %s\n\n", wrap(txt, "  ")
            found = 1
        }
    }
}

# cmd=question: list articles in a question
cmd == "question" {
    if ($1 == target_part && $2+0 == target_q+0) {
        if (!header_shown && $4 == "question_title") {
            txt = unescape($5)
            # Just first line for title
            split(txt, lines, "\n")
            printf "\n  %s, Question %d\n", $1, $2+0
            printf "  %s\n\n", lines[1]
            header_shown = 1
            found = 1
        }
        if ($4 == "title" && $3+0 > 0) {
            txt = unescape($5)
            split(txt, lines, "\n")
            printf "  Article %d: %s\n", $3+0, lines[1]
            found = 1
        }
    }
}

# cmd=search: search across all parts
cmd == "search" {
    txt = unescape($5)
    if (tolower(txt) ~ tolower(pattern)) {
        # Show context
        if (!($1 SUBSEP $2 SUBSEP $3 in shown)) {
            printf "  %s Q.%d A.%d [%s]\n", $1, $2+0, $3+0, $4
            shown[$1, $2, $3] = 1
            found = 1
        }
    }
}

END {
    if (!found) {
        if (cmd == "article") printf "  Article not found: %s Q.%d A.%d\n", target_part, target_q+0, target_a+0
        else if (cmd == "question") printf "  Question not found: %s Q.%d\n", target_part, target_q+0
        else if (cmd == "search") printf "  No results found for: %s\n", pattern
    }
    if (cmd != "search") printf "\n"
}
