#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

ZIP_NAME="24AI020_24AI101.zip"

if ! ls BMS_Project/video/*.mp4 >/dev/null 2>&1; then
  echo "WARNING: No .mp4 video found in BMS_Project/video/ yet!"
  echo "Drop your recording as BMS_Project/video/BMS_Project_Demo.mp4 first, then re-run this script."
  exit 1
fi

# Clean temporary files and placeholder reminder
find BMS_Project -name "__pycache__" -type d -exec rm -rf {} + 2>/dev/null || true
find BMS_Project -name "*.pyc" -delete 2>/dev/null || true
find BMS_Project -name ".DS_Store" -delete 2>/dev/null || true
rm -f BMS_Project/video/PUT_VIDEO_HERE.txt \
      BMS_Project/report/PUT_REPORT_HERE.txt \
      BMS_Project/screenshots/PUT_SCREENSHOTS_HERE.txt

rm -f "$ZIP_NAME"
zip -r "$ZIP_NAME" BMS_Project -x "*/.DS_Store" "*/__pycache__/*" "*.pyc"
echo "Created $ZIP_NAME successfully:"
ls -lh "$ZIP_NAME"
