#!/bin/sh
# build-data.sh: Parse Summa Theologica Gutenberg texts into TSV format
# Output: summa.tsv with columns: PART\tQUESTION\tARTICLE\tSECTION\tTEXT
# License: Public domain

set -e

SRCDIR="${1:-.}"

process_file() {
    part="$1"
    file="$2"
    awk -v part="$part" '
BEGIN { q=0; a=0; section=""; text=""; in_body=0 }

function flush() {
    if (section != "" && text != "") {
        gsub(/\n+$/, "", text)
        gsub(/\n/, "\\n", text)
        printf "%s\t%d\t%d\t%s\t%s\n", part, q, a, section, text
    }
    text = ""
}

/^\*\*\* START OF THE PROJECT GUTENBERG/ { in_body=1; next }
/^\*\*\* END OF THE PROJECT GUTENBERG/ { flush(); in_body=0; next }
!in_body { next }

# Question headers: QUESTION 1, QUESTION 23, etc.
/^QUESTION [0-9]/ {
    flush()
    sub(/^QUESTION /, "")
    q = $1+0
    a = 0
    section = ""
    next
}

# Question title
/^OF / || /^THE / || /^WHETHER / || /^WHAT / || /^HOW / || /^ON / || /^CONCERNING / {
    if (q > 0 && a == 0 && section == "") {
        flush()
        section = "question_title"
        text = $0
        next
    }
}

# Article headers: extract art number from [X, Q. Y, Art. Z]
/^[A-Z]+ ARTICLE \[/ {
    flush()
    n = $0
    sub(/.*Art\. /, "", n)
    sub(/\].*/, "", n)
    a = n+0
    if (a == 0) a = a + 1
    section = ""
    next
}

# Article title (Whether...)
/^Whether/ {
    if (q > 0 && a > 0 && (section == "" || section == "title")) {
        if (section == "") { flush(); section = "title" }
        text = (text != "" ? text "\n" $0 : $0)
        next
    }
}

# Objections
/^Objection [0-9]+:/ || /^Obj\. [0-9]+:/ {
    flush()
    n = $0
    sub(/^Objection /, "", n)
    sub(/^Obj\. /, "", n)
    sub(/:.*/, "", n)
    section = "objection." n
    text = $0
    next
}

# Sed contra
/^_On the contrary,_/ || /^On the contrary,/ {
    flush()
    section = "sed_contra"
    text = $0
    next
}

# Respondeo
/^_I answer that,_/ || /^I answer that,/ {
    flush()
    section = "respondeo"
    text = $0
    next
}

# Reply to objections
/^Reply Obj\. [0-9]+:/ {
    flush()
    n = $0
    sub(/^Reply Obj\. /, "", n)
    sub(/:.*/, "", n)
    section = "reply." n
    text = $0
    next
}

# Separator lines
/^_______/ {
    flush()
    section = ""
    next
}

# Skip structural headers
/^TREATISE / || /^PROLOGUE$/ || /^CONTENTS$/ {
    flush()
    section = ""
    next
}

# Continuation
{
    if (section != "" && q > 0) {
        if (text != "") text = text "\n" $0
        else text = $0
    }
}

END { flush() }
' "$file"
}

{
    process_file "I"     "$SRCDIR/summa-part-I-prima-pars.txt"
    process_file "I-II"  "$SRCDIR/summa-part-I-II-prima-secundae.txt"
    process_file "II-II" "$SRCDIR/summa-part-II-II-secunda-secundae.txt"
    process_file "III"   "$SRCDIR/summa-part-III-tertia-pars.txt"
}
