#!/bin/bash
# ============================================================
# 扫描件古籍 OCR 工具脚本（OPERIT proot Alpine 环境）
# 用途：把纯图像扫描 PDF 转成可检索文本
# 环境要求（已装好）：tesseract 5.5.2 + chi_sim/chi_tra + poppler-utils + imagemagick
#
# 用法：
#   bash scan_ocr.sh <pdf路径> <起始页> <结束页> <输出txt路径> [语言] [是否旋转]
# 示例：
#   bash scan_ocr.sh "/storage/emulated/0/Operit/古籍/象吉通书全集（上册）.pdf" 1 420 /tmp/out.txt chi_tra rotate
#
# 【重要经验——务必先读】
# 1. 竖排古籍必须 rotate：中土古籍刻本多为竖排，tesseract 模型按横排训练，
#    不旋转会得到纯乱码。rotate 参数会自动转 90°。
# 2. 繁体书用 chi_tra，简体书用 chi_sim。
# 3. 表格型内容（择日神煞表、历书）OCR 效果很差，只能得到散字，
#    这类页面建议保存为图片人工查阅，不要指望 OCR 成句。
# 4. 正文大段文字页效果尚可（虽仍有错字，但可读、可检索）。
# 5. --psm 6 + preserve_interword_spaces=1 是实测最优参数组合。
# ============================================================
set -u

PDF="${1:-}"
START="${2:-1}"
END="${3:-1}"
OUT="${4:-/tmp/ocr_out.txt}"
LANG="${5:-chi_tra}"
ROTATE="${6:-rotate}"

if [ -z "$PDF" ] || [ ! -f "$PDF" ]; then
  echo "用法: bash scan_ocr.sh <pdf> <起页> <止页> <输出txt> [chi_tra|chi_sim] [rotate|norotate]"
  exit 1
fi

WORK=$(mktemp -d /tmp/scanocr.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

echo "=== 处理 $START ~ $END 页，语言=$LANG，旋转=$ROTATE ==="
: > "$OUT"

for i in $(seq "$START" "$END"); do
  pdftoppm -f "$i" -l "$i" -r 300 -png "$PDF" "$WORK/p" 2>/dev/null
  IMG=$(ls "$WORK"/p-*.png 2>/dev/null | head -1)
  [ -z "$IMG" ] && { echo "[$i] 转图失败，跳过"; continue; }

  SRC="$IMG"
  if [ "$ROTATE" = "rotate" ]; then
    magick "$IMG" -rotate 90 "$WORK/r.png" 2>/dev/null && SRC="$WORK/r.png"
  fi

  echo "===== 第 $i 页 =====" >> "$OUT"
  tesseract "$SRC" stdout -l "$LANG" --psm 6 -c preserve_interword_spaces=1 2>/dev/null >> "$OUT"
  echo "" >> "$OUT"

  rm -f "$WORK"/p-*.png "$WORK"/r.png
  [ $((i % 10)) -eq 0 ] && echo "[$i/$END] 已完成"
done

echo "=== 完成 ==="
echo "输出: $OUT"
wc -l "$OUT"