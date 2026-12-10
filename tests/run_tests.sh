#!/bin/bash
# Feeds menu choices to each tool and checks the output against the sample files.
set -u
cd "$(dirname "$0")/.." || exit 1

fails=0
check() {  # check <description> <expected substring> <actual output>
    if grep -qF -- "$2" <<< "$3"; then
        echo "PASS  $1"
    else
        echo "FAIL  $1 (expected to find: $2)"
        fails=$((fails + 1))
    fi
}

analysis=samples/sample_to_analysis.txt
out=$(printf '1\n\n3\n\n2\nhow\n\n4\n' | bash tools/analyze_text.sh "$analysis")
check "word count" "$(wc -w < "$analysis")" "$out"
check "line count" "$(wc -l < "$analysis")" "$out"
check "count a specific word" "The word 'how' occurred 3 times." "$out"

out=$(printf '1\n\n2\n\n3\nphone\n\n4\n' | bash tools/extract_data.sh samples/sample_to_extract.txt)
check "extract emails" "john.doe@example.com" "$out"
check "extract emails (second domain)" "sara_test@domain.co.uk" "$out"
check "extract phone numbers" "+966551234789" "$out"
check "extract lines with a word" "Alt Phone: 0556783210" "$out"

tmp=$(mktemp)
cp samples/sample_to_clean.txt "$tmp"
printf '1\n\n2\n\n3\n\n4\n' | bash tools/clean_text.sh "$tmp" > /dev/null
if grep -q '[^a-z0-9 ]' "$tmp" || grep -q '^[[:space:]]*$' "$tmp"; then
    echo "FAIL  clean text"; fails=$((fails + 1))
else
    echo "PASS  clean text (only lowercase letters, digits and spaces, no empty lines)"
fi
rm -f "$tmp"

out=$(echo 4 | ./main.sh)
check "main menu starts and exits" "Textly" "$out"

out=$(bash tools/analyze_text.sh does-not-exist.txt)
check "missing file is reported" "File not found" "$out"

echo
[[ $fails -eq 0 ]] && echo "All tests passed." || { echo "$fails test(s) failed."; exit 1; }
