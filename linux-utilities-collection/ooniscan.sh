#!/bin/bash

# as the script's filename suggests, this thing uses ooniprobe to bulk scan websites from a file 
# to see if they are blocked or not in the country you live in

# Check arguments
if [ $# -ne 1 ]; then
    echo "usage: ./ooniscan.sh <website-list.txt>"
    echo ""
    echo "for example: ./ooniscan.sh website-list.txt"
    exit 1
fi

INPUT_FILE="$1"

# Check whether the file exists
if [ ! -f "$INPUT_FILE" ]; then
    echo "Error: File does not exist: $INPUT_FILE"
    exit 1
fi

# Check whether ooniprobe is installed
if ! command -v ooniprobe &> /dev/null; then
    echo "Error: ooniprobe is not installed or not in PATH."
    exit 1
fi

# Normalize website URLs
TEMP_FILE=$(mktemp)
OUTPUT_FILE=$(mktemp)

trap 'rm -f "$TEMP_FILE" "$OUTPUT_FILE"' EXIT

sed -E '/^https?:\/\//! s|^|https://|' "$INPUT_FILE" > "$TEMP_FILE"

# Run bulk website scanning
echo "Starting bulk website scan..."
echo "Input file: $INPUT_FILE"
echo ""

ooniprobe run websites --input-file "$TEMP_FILE" 2>&1 | tee "$OUTPUT_FILE"
OONI_EXIT_CODE=${PIPESTATUS[0]}

# Generate scan summary
echo ""
echo -e "\033[1;96m===================="
echo "#     summary      #"
echo "===================="

awk '
function print_result() {
    if (url == "") return

    # Extract domain
    domain = url
    sub(/^https?:\/\//, "", domain)
    sub(/\/.*/, "", domain)

    # Website heading
    print ""
    print "\033[1;93m-------------"
    print domain
    print "-------------\033[0m"

    # Blocking information
    if (blocking != "")
        print blocking

    if (accessible != "")
        print accessible

    # Determine status
    if (blocking ~ /: (dns|tcp_ip|http-failure|http-diff)$/ &&
        accessible ~ /: false$/) {
        status = "blocked"
        color = "\033[1;91m"
    }
    else if ((blocking ~ /: nil$/ || blocking ~ /: false$/) &&
             accessible ~ /: true$/) {
        status = "not blocked"
        color = "\033[1;92m"
    }
    else {
        status = "inconclusive"
        color = "\033[1;93m"
    }

    print color "status: " status "\033[0m"

    # Technical details
    print ""
    print "\033[1;95m###   more details   ###\033[0m"

    for (i = 1; i <= count; i++)
        print details[i]
}

# Detect the beginning of a website scan
/^\[engine\] control for https?:\/\/.*\.\.\.$/ {
    print_result()

    # Reset variables for the next website
    delete details
    count = 0
    blocking = ""
    accessible = ""

    # Extract URL
    url = $0
    sub(/^.*control for /, "", url)
    sub(/\.\.\.$/, "", url)

    # Store the initial control line
    details[++count] = $0

    next
}

# Capture the completed control line
/^\[engine\] control for https?:\/\/.*\.\.\. ok$/ {
    details[++count] = $0
    next
}

# Separate Blocking and Accessible from other details
/^\[engine\] Blocking:/ {
    blocking = $0
    next
}

/^\[engine\] Accessible:/ {
    accessible = $0
    next
}

# Capture only the desired technical details
/^\[engine\] (DNS analysis result:|TCP\/TLS endpoints:|GET https?:\/\/|BodyLengthMatch:|BodyProportion:|StatusCodeMatch:|HeadersMatch:|TitleMatch:)/ {
    details[++count] = $0
}

END {
    print_result()
}
' "$OUTPUT_FILE"

# Preserve OONI exit status
exit "$OONI_EXIT_CODE"
