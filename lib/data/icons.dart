import 'package:flutter/material.dart';

/// Hand-drawn style line icons. Placeholders: {c1} main colour, {c2} accent,
/// {sw} stroke width. `aspect` = width / height of the viewBox.
class IconDef {
  final String id;
  final String name;
  final String category;
  final String body;
  final double aspect;
  final bool twoTone;
  const IconDef(this.id, this.name, this.category, this.body,
      {this.aspect = 1, this.twoTone = false});

  String svg(Color c1, Color c2, double sw) {
    final w = aspect >= 1 ? 100 * aspect : 100.0;
    final h = aspect >= 1 ? 100.0 : 100 / aspect;
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${w.toStringAsFixed(0)} ${h.toStringAsFixed(0)}">'
            '$body</svg>'
        .replaceAll('{c1}', hex(c1))
        .replaceAll('{c2}', hex(c2))
        .replaceAll('{sw}', sw.toStringAsFixed(1));
  }

  static String hex(Color c) {
    final v = c.toARGB32() & 0xFFFFFF;
    return '#${v.toRadixString(16).padLeft(6, '0')}';
  }
}

const _s = 'fill="none" stroke="{c1}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round"';
const _a = 'fill="none" stroke="{c2}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round"';
const _heart = 'M50 84 C22 64 8 48 12 31 C16 16 36 11 50 30 C64 11 84 16 88 31 C92 48 78 64 50 84 Z';

const iconCategories = ['همه', 'قلب', 'تزئین', 'جداکننده', 'طبیعت', 'معنوی', 'اشیا'];

const List<IconDef> icons = [
  // ---- hearts
  IconDef('heart', 'قلب', 'قلب', '<path d="$_heart" $_s/>'),
  IconDef('heart_fill', 'قلب توپر', 'قلب', '<path d="$_heart" fill="{c1}"/>'),
  IconDef('heart_sketch', 'قلب دست‌کش', 'قلب',
      '<path d="M50 82 C24 63 10 47 14 31 C18 17 37 13 50 31 C63 13 82 17 86 31 C90 47 76 63 50 82" $_s/>'
      '<path d="M47 80 C20 60 7 44 12 29 C17 14 38 12 52 28" $_s stroke-opacity=".55"/>'),
  IconDef('hearts_two', 'دو قلب', 'قلب',
      '<path d="M38 74 C18 60 8 48 11 36 C14 25 28 22 38 35 C48 22 62 25 65 36 C68 48 58 60 38 74 Z" $_s/>'
      '<path d="M68 60 C55 51 49 44 51 36 C53 29 62 27 68 35 C74 27 83 29 85 36 C87 44 81 51 68 60 Z" fill="{c2}"/>',
      twoTone: true),
  IconDef('heart_arrow', 'قلب و تیر', 'قلب',
      '<path d="$_heart" $_s/><path d="M8 72 L92 26 M80 26 L92 26 L86 37" $_a/>', twoTone: true),

  // ---- decorations
  IconDef('rays', 'پرتو', 'تزئین',
      '<path d="M20 30 L40 42 M14 52 L38 52 M20 74 L40 62" $_s/>'
      '<path d="M80 30 L60 42 M86 52 L62 52 M80 74 L60 62" $_s/>'),
  IconDef('sparkle', 'درخشش', 'تزئین',
      '<path d="M50 8 C53 38 62 47 92 50 C62 53 53 62 50 92 C47 62 38 53 8 50 C38 47 47 38 50 8 Z" $_s/>'),
  IconDef('sparkles', 'ستاره‌ها', 'تزئین',
      '<path d="M40 14 C42 34 48 40 68 42 C48 44 42 50 40 70 C38 50 32 44 12 42 C32 40 38 34 40 14 Z" fill="{c1}"/>'
      '<path d="M76 58 C77 68 80 71 90 72 C80 73 77 76 76 86 C75 76 72 73 62 72 C72 71 75 68 76 58 Z" fill="{c2}"/>',
      twoTone: true),
  IconDef('underline', 'خط قلم‌مو', 'تزئین',
      '<path d="M6 22 C70 8 160 4 294 12 C200 14 110 20 8 30 Z" fill="{c1}"/>', aspect: 300 / 40),
  IconDef('swash', 'خط موجی', 'تزئین',
      '<path d="M10 24 C60 4 90 40 150 20 C210 0 240 36 290 16" $_s/>', aspect: 300 / 40),
  IconDef('quote', 'گیومه', 'تزئین',
      '<path d="M44 30 L24 50 L44 70 M70 30 L50 50 L70 70" $_s/>'),
  IconDef('corner', 'گوشه تزئینی', 'تزئین',
      '<path d="M10 90 L10 30 C10 18 18 10 30 10 L90 10" $_s/>'
      '<path d="M22 78 L22 36 C22 28 28 22 36 22 L78 22" $_s stroke-opacity=".6"/>'
      '<circle cx="10" cy="10" r="5" fill="{c1}"/>'),
  IconDef('frame_circle', 'قاب دایره', 'تزئین',
      '<circle cx="50" cy="50" r="42" $_s/><circle cx="50" cy="50" r="36" $_s stroke-dasharray="2 6"/>'),
  IconDef('arch_frame', 'قاب محراب', 'تزئین',
      '<path d="M12 96 L12 44 C12 26 30 18 42 12 C46 10 48 6 50 2 C52 6 54 10 58 12 C70 18 88 26 88 44 L88 96" $_s/>',
      aspect: 100 / 100),
  IconDef('infinity', 'بی‌نهایت', 'تزئین',
      '<path d="M50 50 C38 30 12 30 12 50 C12 70 38 70 50 50 C62 30 88 30 88 50 C88 70 62 70 50 50 Z" $_s/>'),

  // ---- dividers
  IconDef('div_heart', 'جداکننده قلب', 'جداکننده',
      '<path d="M10 20 L120 20 M180 20 L290 20" $_s/>'
      '<path d="M150 36 C136 27 130 21 131 14 C132 8 140 6 150 15 C160 6 168 8 169 14 C170 21 164 27 150 36 Z" $_a/>',
      aspect: 300 / 40, twoTone: true),
  IconDef('div_diamond', 'جداکننده لوزی', 'جداکننده',
      '<path d="M20 20 L132 20 M168 20 L280 20" $_s/><path d="M150 10 L160 20 L150 30 L140 20 Z" $_s/>',
      aspect: 300 / 40),
  IconDef('div_dome', 'جداکننده گنبد', 'جداکننده',
      '<path d="M10 34 L108 34 M192 34 L290 34" $_s/>'
      '<path d="M118 34 C118 26 126 22 134 20 C142 18 146 12 150 4 C154 12 158 18 166 20 C174 22 182 26 182 34" $_s/>',
      aspect: 300 / 40),
  IconDef('div_dots', 'جداکننده نقطه', 'جداکننده',
      '<path d="M20 20 L120 20 M180 20 L280 20" $_s/>'
      '<circle cx="135" cy="20" r="3" fill="{c1}"/><circle cx="150" cy="20" r="5" fill="{c2}"/>'
      '<circle cx="165" cy="20" r="3" fill="{c1}"/>',
      aspect: 300 / 40, twoTone: true),
  IconDef('div_leaf', 'جداکننده برگ', 'جداکننده',
      '<path d="M20 20 L280 20" $_s/>'
      '<path d="M150 20 C140 8 128 8 120 14 C128 22 140 24 150 20 C160 8 172 8 180 14 C172 22 160 24 150 20 Z" fill="{c2}"/>',
      aspect: 300 / 40, twoTone: true),
  IconDef('div_star', 'جداکننده ستاره', 'جداکننده',
      '<path d="M20 20 L128 20 M172 20 L280 20" $_s/>'
      '<path d="M150 6 L154 16 L164 20 L154 24 L150 34 L146 24 L136 20 L146 16 Z" fill="{c1}"/>',
      aspect: 300 / 40),

  // ---- nature
  IconDef('mountains', 'کوهستان', 'طبیعت',
      '<path d="M4 78 L30 44 L40 56 L58 24 L78 58 L96 78" $_s/>'
      '<path d="M52 36 L58 30 L63 38 M30 44 L34 52" $_s/>'
      '<path d="M14 84 C34 80 66 80 88 84" $_s stroke-opacity=".5"/>'),
  IconDef('sun', 'خورشید', 'طبیعت',
      '<circle cx="50" cy="50" r="18" $_s/>'
      '<path d="M50 8 L50 20 M50 80 L50 92 M8 50 L20 50 M80 50 L92 50 M20 20 L28 28 M72 72 L80 80 M80 20 L72 28 M28 72 L20 80" $_a/>',
      twoTone: true),
  IconDef('moon', 'ماه و ستاره', 'طبیعت',
      '<path d="M58 12 C34 16 20 36 24 58 C28 80 52 92 74 84 C52 80 40 62 42 44 C44 28 52 18 58 12 Z" $_s/>'
      '<path d="M74 30 L77 38 L85 40 L77 42 L74 50 L71 42 L63 40 L71 38 Z" fill="{c2}"/>',
      twoTone: true),
  IconDef('cloud', 'ابر', 'طبیعت',
      '<path d="M26 72 C12 72 8 56 20 50 C18 36 34 30 42 38 C46 24 68 22 72 38 C86 36 94 50 86 60 C92 68 84 74 76 72 Z" $_s/>'),
  IconDef('leaf_branch', 'شاخه برگ', 'طبیعت',
      '<path d="M10 90 C36 66 60 40 92 10" $_s/>'
      '<path d="M30 70 C20 60 22 48 30 44 C36 54 36 62 30 70 Z M46 54 C36 42 40 32 48 30 C52 40 52 48 46 54 Z M62 38 C54 26 58 18 66 16 C68 26 68 32 62 38 Z" fill="{c2}"/>'
      '<path d="M34 72 C46 78 56 76 60 68 C50 64 42 66 34 72 Z M50 56 C62 62 72 58 74 50 C64 48 56 50 50 56 Z" fill="{c2}"/>',
      twoTone: true),
  IconDef('flower', 'گل', 'طبیعت',
      '<circle cx="50" cy="32" r="12" $_s/><circle cx="68" cy="46" r="12" $_s/><circle cx="61" cy="67" r="12" $_s/>'
      '<circle cx="39" cy="67" r="12" $_s/><circle cx="32" cy="46" r="12" $_s/><circle cx="50" cy="50" r="7" fill="{c2}"/>',
      twoTone: true),
  IconDef('tulip', 'لاله', 'طبیعت',
      '<path d="M50 96 L50 52" $_s/><path d="M50 74 C38 72 30 64 28 54 C40 56 46 62 50 74" $_s/>'
      '<path d="M32 18 L40 30 L50 14 L60 30 L68 18 C72 40 64 54 50 54 C36 54 28 40 32 18 Z" fill="{c2}"/>',
      twoTone: true),
  IconDef('rose', 'غنچه', 'طبیعت',
      '<path d="M50 94 L50 58 M50 76 C60 74 66 68 68 60" $_s/>'
      '<path d="M50 58 C34 58 26 46 30 30 C38 36 44 34 50 22 C56 34 62 36 70 30 C74 46 66 58 50 58 Z" fill="{c2}"/>'
      '<path d="M42 38 C46 44 54 44 58 38" $_s/>',
      twoTone: true),
  IconDef('tree', 'درخت', 'طبیعت',
      '<path d="M50 94 L50 54 M50 70 L38 60 M50 64 L62 56" $_s/>'
      '<path d="M50 8 C70 8 84 22 82 40 C80 56 64 62 50 60 C36 62 20 56 18 40 C16 22 30 8 50 8 Z" $_s/>'),
  IconDef('cypress', 'سرو', 'طبیعت',
      '<path d="M50 4 C64 24 70 50 62 76 C58 86 54 90 50 90 C46 90 42 86 38 76 C30 50 36 24 50 4 Z M50 90 L50 98" $_s/>'),
  IconDef('palm', 'نخل', 'طبیعت',
      '<path d="M50 96 C52 74 52 54 50 36" $_s/>'
      '<path d="M50 36 C38 22 22 22 10 32 M50 36 C46 20 54 10 66 8 M50 36 C64 26 80 28 90 40 M50 36 C38 36 26 46 22 58 M50 36 C62 38 72 48 74 60" $_s/>'),
  IconDef('bird', 'پرنده', 'طبیعت',
      '<path d="M10 50 C24 36 38 38 48 52 C58 34 76 30 92 40 M30 70 C36 64 42 64 46 70 C50 64 56 62 62 66" $_s/>'),
  IconDef('butterfly', 'پروانه', 'طبیعت',
      '<path d="M50 30 L50 78 M50 30 L42 18 M50 30 L58 18" $_s/>'
      '<path d="M48 44 C36 20 12 20 12 40 C12 56 32 58 48 52 Z M52 44 C64 20 88 20 88 40 C88 56 68 58 52 52 Z" fill="{c2}"/>'
      '<path d="M48 56 C34 58 24 70 32 80 C40 86 48 72 48 60 Z M52 56 C66 58 76 70 68 80 C60 86 52 72 52 60 Z" $_s/>',
      twoTone: true),
  IconDef('wave', 'موج', 'طبیعت',
      '<path d="M6 44 C18 32 30 32 40 44 C50 56 62 56 72 44 C82 32 90 32 96 38 M6 64 C18 52 30 52 40 64 C50 76 62 76 72 64 C82 52 90 52 96 58" $_s/>'),
  IconDef('drop', 'قطره', 'طبیعت',
      '<path d="M50 8 C62 30 78 46 78 64 C78 80 66 92 50 92 C34 92 22 80 22 64 C22 46 38 30 50 8 Z" $_s/>'
      '<path d="M36 66 C36 74 42 80 50 80" $_a/>',
      twoTone: true),

  // ---- spiritual
  IconDef('dome', 'گنبد', 'معنوی',
      '<path d="M14 80 L14 62 C14 48 28 42 38 36 C46 31 48 22 50 12 C52 22 54 31 62 36 C72 42 86 48 86 62 L86 80 Z" $_s/>'
      '<path d="M50 12 L50 4 M6 80 L94 80" $_s/>'),
  IconDef('mosque', 'مسجد', 'معنوی',
      '<path d="M30 86 L30 60 C30 46 42 40 50 30 C58 40 70 46 70 60 L70 86 M50 30 L50 20" $_s/>'
      '<path d="M14 86 L14 30 M10 30 L18 30 L14 20 Z M86 86 L86 30 M82 30 L90 30 L86 20 Z M6 86 L94 86" $_s/>'
      '<path d="M44 86 L44 72 C44 66 56 66 56 72 L56 86" $_a/>',
      twoTone: true),
  IconDef('lantern', 'فانوس', 'معنوی',
      '<path d="M50 4 L50 14 M40 14 L60 14 L66 26 L34 26 Z M34 26 C26 40 26 62 34 76 L66 76 C74 62 74 40 66 26" $_s/>'
      '<path d="M40 76 L44 88 L56 88 L60 76 M50 40 C44 48 44 56 50 62 C56 56 56 48 50 40 Z" $_a/>',
      twoTone: true),
  IconDef('star8', 'شمسه', 'معنوی',
      '<path d="M50 6 L61 23 L81 19 L77 39 L94 50 L77 61 L81 81 L61 77 L50 94 L39 77 L19 81 L23 61 L6 50 L23 39 L19 19 L39 23 Z" $_s/>'
      '<circle cx="50" cy="50" r="14" $_a/>',
      twoTone: true),
  IconDef('book', 'کتاب', 'معنوی',
      '<path d="M50 28 C38 20 22 20 10 24 L10 80 C22 76 38 76 50 84 C62 76 78 76 90 80 L90 24 C78 20 62 20 50 28 Z M50 28 L50 84" $_s/>'),
  IconDef('candle', 'شمع', 'معنوی',
      '<path d="M36 92 L36 46 L64 46 L64 92 Z M30 92 L70 92 M50 46 L50 38" $_s/>'
      '<path d="M50 38 C42 30 44 20 50 8 C56 20 58 30 50 38 Z" fill="{c2}"/>',
      twoTone: true),
  IconDef('prayer_beads', 'تسبیح', 'معنوی',
      '<circle cx="50" cy="42" r="30" $_s stroke-dasharray="0.1 9"/>'
      '<path d="M50 72 L50 86 M44 86 L56 86 L50 96 Z" $_a/>',
      twoTone: true),
  IconDef('crescent', 'هلال', 'معنوی',
      '<path d="M62 10 C36 14 20 34 20 54 C20 76 40 92 62 90 C44 82 34 66 34 50 C34 34 46 18 62 10 Z" fill="{c1}"/>'),

  // ---- objects
  IconDef('tea', 'استکان چای', 'اشیا',
      '<path d="M30 30 L70 30 L64 80 L36 80 Z M36 80 L64 80 M22 86 L78 86" $_s/>'
      '<path d="M42 22 C38 16 46 12 42 6 M56 22 C52 16 60 12 56 6" $_a/>',
      twoTone: true),
  IconDef('coffee', 'فنجان', 'اشیا',
      '<path d="M18 40 L74 40 L70 76 C68 84 62 88 54 88 L38 88 C30 88 24 84 22 76 Z M74 48 C88 48 88 66 72 66" $_s/>'
      '<path d="M36 30 C32 24 40 20 36 12 M52 30 C48 24 56 20 52 12" $_a/>',
      twoTone: true),
  IconDef('note', 'نت موسیقی', 'اشیا',
      '<path d="M36 76 L36 20 L80 12 L80 66" $_s/><ellipse cx="28" cy="78" rx="10" ry="8" fill="{c1}"/>'
      '<ellipse cx="72" cy="68" rx="10" ry="8" fill="{c1}"/>'),
  IconDef('balloon', 'بادکنک', 'اشیا',
      '<path d="M50 8 C68 8 78 22 78 38 C78 56 62 68 50 70 C38 68 22 56 22 38 C22 22 32 8 50 8 Z" fill="{c2}"/>'
      '<path d="M50 70 L46 76 L54 76 Z M50 76 C44 84 56 88 50 96" $_s/>',
      twoTone: true),
  IconDef('gift', 'هدیه', 'اشیا',
      '<path d="M16 40 L84 40 L84 54 L16 54 Z M22 54 L22 90 L78 90 L78 54 M50 40 L50 90" $_s/>'
      '<path d="M50 40 C40 22 24 26 30 36 C34 40 44 40 50 40 C60 22 76 26 70 36 C66 40 56 40 50 40" $_a/>',
      twoTone: true),
  IconDef('camera', 'دوربین', 'اشیا',
      '<path d="M10 32 L32 32 L38 22 L62 22 L68 32 L90 32 L90 80 L10 80 Z" $_s/><circle cx="50" cy="56" r="14" $_s/>'),
  IconDef('location', 'مکان', 'اشیا',
      '<path d="M50 92 C34 70 22 56 22 40 C22 24 34 12 50 12 C66 12 78 24 78 40 C78 56 66 70 50 92 Z" $_s/>'
      '<circle cx="50" cy="40" r="10" fill="{c2}"/>',
      twoTone: true),
  IconDef('crown', 'تاج', 'اشیا',
      '<path d="M14 74 L10 30 L32 50 L50 20 L68 50 L90 30 L86 74 Z M14 84 L86 84" $_s/>'),
];

IconDef? iconById(String id) {
  for (final i in icons) {
    if (i.id == id) return i;
  }
  return null;
}
