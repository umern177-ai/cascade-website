#!/bin/bash
# $1 = batch number
file="data/audit/batch-$1.txt"
out="data/audit/results-$1.txt"
: > "$out"
while IFS= read -r url; do
  code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 10 "http://localhost:3210$url")
  echo "$code $url" >> "$out"
done < "$file"
