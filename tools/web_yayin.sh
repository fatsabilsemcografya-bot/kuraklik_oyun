#!/usr/bin/env bash
# Oyunun tarayıcı sürümünü derler. Proje dosyalarını değiştirmez; geçici bir kopya üzerinde çalışır.
#   GODOT=<godot yolu> SABLON=<web_nothreads_release.zip> tools/web_yayin.sh <çıktı klasörü> [çalışma klasörü]
set -euo pipefail
KOK="$(cd "$(dirname "$0")/.." && pwd)"
CIKTI="$(mkdir -p "$1" && cd "$1" && pwd)"
IS="${2:-$(mktemp -d)}"
: "${GODOT:?GODOT gerekli}" "${SABLON:?SABLON gerekli}"

mkdir -p "$IS/ham"
[ ! -e "$IS/.git" ] || { echo "Çalışma klasörü bir git deposu olamaz: $IS"; exit 1; }
# .godot klasörü korunur ki sonraki derlemeler hızlı olsun
find "$IS" -mindepth 1 -maxdepth 1 ! -name .godot ! -name ham -exec rm -rf {} +
tar -C "$KOK" --exclude=./.git --exclude=./.godot -cf - . | tar -C "$IS" -xf -

# Resimler tarayıcı için küçültülüp kayıplı sıkıştırılır
find "$IS/assets" -name '*.png.import' -exec sed -i \
	-e 's/^compress\/mode=.*/compress\/mode=1/' -e 's/^compress\/lossy_quality=.*/compress\/lossy_quality=0.75/' \
	-e 's/^process\/size_limit=.*/process\/size_limit=1024/' -e 's/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' {} +

cat > "$IS/export_presets.cfg" <<CFG
[preset.0]
name="Web"
platform="Web"
runnable=true
export_filter="all_resources"
include_filter="data/*.json"
exclude_filter="scenes/TestEkrani.tscn"
export_path="ham/oyun.html"

[preset.0.options]
custom_template/release="$SABLON"
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/export_icon=false
CFG

"$GODOT" --headless --path "$IS" --import > "$IS/ham/import.log" 2>&1 || { tail -20 "$IS/ham/import.log"; exit 1; }
"$GODOT" --headless --path "$IS" --export-release Web ham/oyun.html > "$IS/ham/export.log" 2>&1 || { tail -20 "$IS/ham/export.log"; exit 1; }

python3 - "$IS/ham" "$CIKTI" "$KOK/tools/web/index.html" <<'PY'
import base64, gzip, json, os, shutil, sys
ham, cikti, sayfa = sys.argv[1:]
PARCA = 3 * 512 * 1024 # 3'ün katı: her parça kendi başına geçerli base64
parcalar, boyutlar = {}, {}
for eski in os.listdir(cikti):
    if eski.startswith("oyun") or eski == "index.html":
        os.remove(os.path.join(cikti, eski))
for ad in ("oyun.wasm", "oyun.pck"):
    veri = open(os.path.join(ham, ad), "rb").read()
    boyutlar[ad] = len(veri)
    parcalar[ad] = []
    veri = gzip.compress(veri, 9, mtime=0)
    for i in range(0, len(veri), PARCA):
        p = "%s.%d.txt" % (ad.replace(".", "_"), i // PARCA)
        open(os.path.join(cikti, p), "wb").write(base64.b64encode(veri[i:i + PARCA]))
        parcalar[ad].append(p)
for ad in ("oyun.js", "oyun.audio.worklet.js", "oyun.audio.position.worklet.js"):
    shutil.copy(os.path.join(ham, ad), cikti)
html = open(sayfa, encoding="utf-8").read()
html = html.replace("__PARCALAR__", json.dumps(parcalar)).replace("__BOYUTLAR__", json.dumps(boyutlar))
open(os.path.join(cikti, "index.html"), "w", encoding="utf-8").write(html)
toplam = sum(os.path.getsize(os.path.join(cikti, f)) for f in os.listdir(cikti))
print("Hazır: %s (%.1f MB)" % (cikti, toplam / 1e6))
PY
