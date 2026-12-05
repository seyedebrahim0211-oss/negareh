#!/usr/bin/env bash
# Downloads the open-licensed (SIL OFL) Persian/Arabic fonts and the bundled
# AI model into assets/. Missing optional files never break the build: the app
# discovers fonts at runtime from whatever ended up in assets/fonts/.
set -u
cd "$(dirname "$0")/.."
mkdir -p assets/fonts assets/models

GF=https://raw.githubusercontent.com/google/fonts/main/ofl
RK=https://raw.githubusercontent.com/rastikerdar
REPO="${GITHUB_REPOSITORY:-seyedebrahim0211-oss/negareh}"

get() { # url dest
  if curl -fsSL --retry 3 --connect-timeout 20 -o "$2" "$1"; then
    echo "ok   $2"
  else
    echo "MISS $2  <- $1"; rm -f "$2"
  fi
}

# file-name (family is the part before '-')      source
get "$GF/vazirmatn/Vazirmatn%5Bwght%5D.ttf"            assets/fonts/Vazirmatn.ttf
get "$GF/lalezar/Lalezar-Regular.ttf"                   assets/fonts/Lalezar-Regular.ttf
get "$GF/arefruqaa/ArefRuqaa-Regular.ttf"               assets/fonts/ArefRuqaa-Regular.ttf
get "$GF/arefruqaa/ArefRuqaa-Bold.ttf"                  assets/fonts/ArefRuqaa-Bold.ttf
get "$GF/notonastaliqurdu/NotoNastaliqUrdu%5Bwght%5D.ttf" assets/fonts/NotoNastaliqUrdu.ttf
get "$GF/gulzar/Gulzar-Regular.ttf"                     assets/fonts/Gulzar-Regular.ttf
get "$GF/amiri/Amiri-Regular.ttf"                       assets/fonts/Amiri-Regular.ttf
get "$GF/amiri/Amiri-Bold.ttf"                          assets/fonts/Amiri-Bold.ttf
get "$GF/mirza/Mirza-Regular.ttf"                       assets/fonts/Mirza-Regular.ttf
get "$GF/mirza/Mirza-Bold.ttf"                          assets/fonts/Mirza-Bold.ttf
get "$GF/marhey/Marhey%5Bwght%5D.ttf"                   assets/fonts/Marhey.ttf
get "$GF/vibes/Vibes-Regular.ttf"                       assets/fonts/Vibes-Regular.ttf
get "$GF/lateef/Lateef-Regular.ttf"                     assets/fonts/Lateef-Regular.ttf
get "$GF/scheherazadenew/ScheherazadeNew-Regular.ttf"   assets/fonts/ScheherazadeNew-Regular.ttf
get "$GF/scheherazadenew/ScheherazadeNew-Bold.ttf"      assets/fonts/ScheherazadeNew-Bold.ttf
get "$GF/notonaskharabic/NotoNaskhArabic%5Bwght%5D.ttf" assets/fonts/NotoNaskhArabic.ttf
get "$GF/reemkufi/ReemKufi%5Bwght%5D.ttf"               assets/fonts/ReemKufi.ttf
get "$GF/katibeh/Katibeh-Regular.ttf"                   assets/fonts/Katibeh-Regular.ttf
get "$GF/markazitext/MarkaziText%5Bwght%5D.ttf"         assets/fonts/MarkaziText.ttf
get "$GF/elmessiri/ElMessiri%5Bwght%5D.ttf"             assets/fonts/ElMessiri.ttf
get "$GF/lemonada/Lemonada%5Bwght%5D.ttf"               assets/fonts/Lemonada.ttf
get "$GF/rakkas/Rakkas-Regular.ttf"                     assets/fonts/Rakkas-Regular.ttf
get "$GF/jomhuria/Jomhuria-Regular.ttf"                 assets/fonts/Jomhuria-Regular.ttf
get "$GF/harmattan/Harmattan-Regular.ttf"               assets/fonts/Harmattan-Regular.ttf
get "$RK/sahel-font/master/dist/Sahel.ttf"              assets/fonts/Sahel-Regular.ttf
get "$RK/sahel-font/master/dist/Sahel-Bold.ttf"         assets/fonts/Sahel-Bold.ttf
get "$RK/shabnam-font/master/dist/Shabnam.ttf"          assets/fonts/Shabnam-Regular.ttf
get "$RK/samim-font/master/dist/Samim.ttf"              assets/fonts/Samim-Regular.ttf
get "$RK/tanha-font/master/dist/Tanha.ttf"              assets/fonts/Tanha-Regular.ttf
get "$RK/parastoo-font/master/dist/Parastoo.ttf"        assets/fonts/Parastoo-Regular.ttf
get "$RK/gandom-font/master/dist/Gandom.ttf"            assets/fonts/Gandom-Regular.ttf

FARID=https://raw.githubusercontent.com/TDCMC/Farid/4336d8e057975be034cec5f9cee91c0573875638
get "$FARID/ttf/Farid.ttf" assets/fonts/Farid.ttf
get "$FARID/OFL.txt" assets/fonts/OFL-Farid.txt
test -s assets/fonts/Farid.ttf && test -s assets/fonts/OFL-Farid.txt || exit 1

for spec in arefruqaaink/ArefRuqaaInk-Regular.ttf qahiri/Qahiri-Regular.ttf; do
  family=${spec%/*}
  get "$GF/$spec" "assets/fonts/${spec##*/}"
  get "$GF/$family/OFL.txt" "assets/fonts/OFL-$family.txt"
  test -s "assets/fonts/${spec##*/}" && test -s "assets/fonts/OFL-$family.txt" || exit 1
done

cat > assets/fonts/fonts.json <<'JSON'
{
  "Vazirmatn":        {"label": "وزیرمتن",   "cat": "ساده"},
  "Sahel":            {"label": "ساحل",      "cat": "ساده"},
  "Shabnam":          {"label": "شبنم",      "cat": "ساده"},
  "Samim":            {"label": "صمیم",      "cat": "ساده"},
  "Harmattan":        {"label": "هرمتان",    "cat": "ساده"},
  "Lalezar":          {"label": "لاله‌زار",   "cat": "تیتر"},
  "Jomhuria":         {"label": "جمهوریه",   "cat": "تیتر"},
  "Rakkas":           {"label": "رقاص",      "cat": "تیتر"},
  "Lemonada":         {"label": "لیموناد",   "cat": "تیتر"},
  "ElMessiri":        {"label": "مسیری",     "cat": "تیتر"},
  "Farid":            {"label": "دست‌خط فرید", "cat": "دست‌نویس"},
  "ArefRuqaaInk":     {"label": "رقعهٔ مرکبی", "cat": "دست‌نویس"},
  "Qahiri":          {"label": "قاهری", "cat": "تزئینی"},
  "ArefRuqaa":        {"label": "رقعه",      "cat": "دست‌نویس"},
  "Marhey":           {"label": "مرحی",      "cat": "دست‌نویس"},
  "Vibes":            {"label": "وایبز",     "cat": "دست‌نویس"},
  "Mirza":            {"label": "میرزا",     "cat": "دست‌نویس"},
  "Tanha":            {"label": "تنها",      "cat": "دست‌نویس"},
  "Gandom":           {"label": "گندم",      "cat": "دست‌نویس"},
  "NotoNastaliqUrdu": {"label": "نستعلیق",   "cat": "خوشنویسی"},
  "Gulzar":           {"label": "گلزار",     "cat": "خوشنویسی"},
  "Amiri":            {"label": "امیری",     "cat": "نسخ"},
  "ScheherazadeNew":  {"label": "شهرزاد",    "cat": "نسخ"},
  "Lateef":           {"label": "لطیف",      "cat": "نسخ"},
  "NotoNaskhArabic":  {"label": "نسخ نوتو",  "cat": "نسخ"},
  "MarkaziText":      {"label": "مرکزی",     "cat": "نسخ"},
  "Parastoo":         {"label": "پرستو",     "cat": "نسخ"},
  "ReemKufi":         {"label": "کوفی",      "cat": "تزئینی"},
  "Katibeh":          {"label": "کتیبه",     "cat": "تزئینی"}
}
JSON

# Small background-removal model bundled into the APK (fully offline).
get "https://github.com/$REPO/releases/download/models/u2netp.onnx" assets/models/u2netp.onnx \
  || true
[ -f assets/models/u2netp.onnx ] || \
  get "https://github.com/danielgatis/rembg/releases/download/v0.0.0/u2netp.onnx" assets/models/u2netp.onnx

touch assets/models/.keep assets/fonts/.keep
echo "fonts: $(ls assets/fonts/*.ttf 2>/dev/null | wc -l)"
