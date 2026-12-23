#!/usr/bin/env bash

set -Eeuo pipefail

usage() {
    printf 'Usage: %s <password_file>\n' "${0##*/}" >&2
    exit 1
}

if [[ $# -ne 1 ]]; then
    usage
fi

INPUT=$1

if [[ ! -f "$INPUT" || ! -r "$INPUT" ]]; then
    printf '[!] Error: Cannot read input file: %s\n' "$INPUT" >&2
    exit 1
fi

OUTPUT="${INPUT%.*}_formatted.txt"

if [[ -e "$OUTPUT" ]]; then
    printf '[!] Error: Output file already exists: %s\n' "$OUTPUT" >&2
    exit 1
fi


# Escape special characters for valid JSON strings.
json_escape() {

    local input=$1
    local output=''
    local char ord escaped i

    for ((i = 0; i < ${#input}; i++)); do

        char=${input:i:1}

        case "$char" in

            '"')
                output+='\"'
                ;;

            '\')
                output+='\\'
                ;;

            $'\b')
                output+='\b'
                ;;

            $'\f')
                output+='\f'
                ;;

            $'\t')
                output+='\t'
                ;;

            $'\r')
                output+='\r'
                ;;

            *)
                printf -v ord '%d' "'${char}"

                if (( ord < 32 )); then

                    printf -v escaped '\\u%04x' "$ord"

                    output+=$escaped

                else

                    output+=$char

                fi
                ;;

        esac

    done

    printf '%s' "$output"
}


# Read passwords from the input file.
passwords=()

while IFS= read -r password || [[ -n "$password" ]]; do

    # Handle Windows CRLF line endings.
    password=${password%$'\r'}

    # Ignore empty lines.
    [[ -z "$password" ]] && continue

    passwords+=("$password")

done < "$INPUT"


# Check whether the input contains passwords.
if (( ${#passwords[@]} == 0 )); then

    printf '[!] Error: No non-empty passwords found in %s\n' "$INPUT" >&2

    exit 1

fi


# Create a new output file without overwriting an existing file.
umask 077

if ! (set -o noclobber; : > "$OUTPUT") 2>/dev/null; then

    printf '[!] Error: Could not create output file: %s\n' "$OUTPUT" >&2

    exit 1

fi


# Generate JSON-compatible password entries.
for i in "${!passwords[@]}"; do

    escaped=$(json_escape "${passwords[i]}")

    comma=','

    if (( i == ${#passwords[@]} - 1 )); then

        comma=''

    fi

    printf '        "%s"%s\n' "$escaped" "$comma" >> "$OUTPUT"

done


# Display summary.
printf '[+] Formatted %d passwords.\n' "${#passwords[@]}"
printf '[+] Output: %s\n' "$OUTPUT"
