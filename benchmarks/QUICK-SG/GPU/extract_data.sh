#!/bin/bash

# Script to extract data from QUICK .out files and generate CSV

OUTPUT_CSV="GPU-benchmark.csv"
> "$OUTPUT_CSV"

# Create a temporary directory for processing
TMP_DIR=$(mktemp -d)
trap "rm -rf $TMP_DIR" EXIT

for outfile in *.out; do
    if [[ ! -f "$outfile" ]]; then
        continue
    fi
    
    # Extract base name
    basename="${outfile%.out}"
    num_gpus="${basename##*-}"
    system_name="${basename%-*}"
    
    # Extract total time (in seconds)
    total_time=$(grep "TOTAL TIME" "$outfile" | grep -oE "[0-9]+\.[0-9]+")
    
    # Extract number of atoms
    num_atoms=$(grep "TOTAL ATOM NUMBER" "$outfile" | grep -oE "= +[0-9]+" | head -1 | grep -oE "[0-9]+")
    
    # Store system info and data
    system_file="$TMP_DIR/${system_name}.txt"
    if [[ ! -f "$system_file" ]]; then
        echo "$num_atoms" > "$system_file"
    fi
    
    # Append data
    echo "$num_gpus $total_time" >> "$system_file"
done

# Write header
echo "input, GPU numbers, time/seconds" > "$OUTPUT_CSV"

# Output results grouped by system
for system_file in $(ls "$TMP_DIR"/*.txt 2>/dev/null | sort); do
    system_name=$(basename "$system_file" .txt)
    
    atoms=$(head -1 "$system_file")
    input_desc="$system_name B3LYP/6-31G** SCF $atoms atoms"
    tail -n +2 "$system_file" | sort -n | awk -v input="$input_desc" '{print input ", " $1 ", " $2}' >> "$OUTPUT_CSV"
done

echo "Data extracted to $OUTPUT_CSV"