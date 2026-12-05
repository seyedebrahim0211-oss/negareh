import 'package:flutter/material.dart';

import '../core/fonts.dart';
import '../core/models.dart';

class TemplateDef {
  final String id;
  final String name;
  final List<Color> preview;
  final String? preset;
  final List<Layer> Function() build;
  const TemplateDef(this.id, this.name, this.preview, this.build, {this.preset});
}

List<String> get _hand => ['ArefRuqaa', 'Marhey', 'Mirza', 'Lalezar'];
List<String> get _clean => ['Vazirmatn', 'Sahel', 'Shabnam', 'NotoNaskhArabic'];
List<String> get _naskh => ['Amiri', 'ScheherazadeNew', 'Mirza'];
List<String> get _nastaliq => ['NotoNastaliqUrdu', 'Gulzar', 'ArefRuqaa'];

final templates = <TemplateDef>[
  // 2 — «قرب به خدا»: mountain line-art, brown text from the earth tones
  TemplateDef('qurb', 'قرب به خدا', const [Color(0xFFD9D9D9), Color(0xFFC2A27C)], () {
    const brown = Color(0xFF4A3424);
    return [
      IconLayer(iconId: 'mountains', color: brown, stroke: 2.5, size: .34, pos: const Offset(.5, .14)),
      TextLayer(
          text: 'قرب به خدا',
          font: FontRegistry.pick(_clean),
          size: .085,
          bold: true,
          color: brown,
          pos: const Offset(.5, .225)),
      IconLayer(iconId: 'rays', color: brown, stroke: 3, size: .62, pos: const Offset(.5, .225)),
      TextLayer(
          text: 'همین‌جاست؛\nدر دل سکوت این گستره‌ی آرام،\nجایی که آدمی خودش را کوچک‌تر می‌بیند\nو خدا را نزدیک‌تر...',
          font: FontRegistry.pick(_clean),
          size: .045,
          color: brown,
          lineHeight: 1.7,
          pos: const Offset(.5, .34)),
      IconLayer(iconId: 'div_heart', color: brown, color2: brown, stroke: 2.5, size: .4, pos: const Offset(.5, .44)),
    ];
  }, preset: 'desert'),

  // 3 — «رضاک»: dome ornament, olive Arabic + Persian handwriting
  TemplateDef('reza', 'رضای تو', const [Color(0xFFE8D5E0), Color(0xFFF2B880)], () {
    const olive = Color(0xFF55603A);
    return [
      IconLayer(iconId: 'div_dome', color: olive, stroke: 2.5, size: .62, pos: const Offset(.5, .13)),
      TextLayer(
          text: 'اللهم انی أسألكَ رِضاكَ',
          font: FontRegistry.pick(['ArefRuqaa', 'Amiri']),
          size: .075,
          color: olive,
          pos: const Offset(.5, .22)),
      IconLayer(iconId: 'div_diamond', color: olive, stroke: 2, size: .45, pos: const Offset(.5, .28)),
      TextLayer(
          text: 'خدایا، تنها رضایت تو را می‌خواهم...',
          font: FontRegistry.pick(['Mirza', 'Marhey', 'ArefRuqaa']),
          size: .05,
          color: olive,
          pos: const Offset(.5, .33)),
      IconLayer(iconId: 'div_heart', color: olive, color2: olive, stroke: 2, size: .45, pos: const Offset(.5, .39)),
    ];
  }, preset: 'sunset'),

  TemplateDef('hafez', 'بیت حافظ', const [Color(0xFF0F2027), Color(0xFF2C5364)], () {
    const gold = Color(0xFFE9C46A);
    return [
      IconLayer(iconId: 'corner', color: gold, stroke: 2, size: .2, pos: const Offset(.16, .1)),
      IconLayer(iconId: 'corner', color: gold, stroke: 2, size: .2, pos: const Offset(.84, .9), rotation: 3.14159),
      TextLayer(
          text: 'یوسف گم‌گشته بازآید به کنعان غم مخور\nکلبه‌ی احزان شود روزی گلستان غم مخور',
          font: FontRegistry.pick(_nastaliq),
          size: .055,
          color: gold,
          lineHeight: 2.1,
          pos: const Offset(.5, .5)),
      TextLayer(
          text: '«حافظ»', font: FontRegistry.pick(_naskh), size: .04, color: Colors.white70, pos: const Offset(.5, .62)),
    ];
  }),

  TemplateDef('morning', 'صبح بخیر', const [Color(0xFFFFECD2), Color(0xFFFCB69F)], () {
    const c = Color(0xFF7B3F61);
    return [
      IconLayer(iconId: 'sun', color: c, color2: const Color(0xFFFF7F50), stroke: 3, size: .22, pos: const Offset(.5, .2)),
      TextLayer(text: 'صبح بخیر', font: FontRegistry.pick(['Lalezar', ..._hand]), size: .13, color: c, pos: const Offset(.5, .33)),
      TextLayer(text: 'امروز هم خدا با ماست', font: FontRegistry.pick(_clean), size: .045, color: c, pos: const Offset(.5, .41)),
    ];
  }, preset: 'rose'),

  TemplateDef('love', 'عاشقانه', const [Color(0xFF3A1C71), Color(0xFFFFAF7B)], () {
    return [
      IconLayer(iconId: 'hearts_two', color: Colors.white, color2: const Color(0xFFF15BB5), stroke: 3, size: .25, pos: const Offset(.5, .22)),
      TextLayer(
          text: 'من از آن روز که دربند توام آزادم\nپادشاهم که به دست تو اسیر افتادم',
          font: FontRegistry.pick(_nastaliq),
          size: .055,
          color: Colors.white,
          lineHeight: 2,
          shadowBlur: .15,
          pos: const Offset(.5, .38)),
      TextLayer(text: 'سعدی', font: FontRegistry.pick(_clean), size: .035, color: Colors.white70, pos: const Offset(.5, .48)),
    ];
  }),

  TemplateDef('minimal', 'مینیمال', const [Color(0xFFF5EFE6), Color(0xFFE8DFCA)], () {
    const c = Color(0xFF222222);
    return [
      IconLayer(iconId: 'quote', color: c, stroke: 3, size: .12, pos: const Offset(.5, .4)),
      TextLayer(text: 'این نیز بگذرد', font: FontRegistry.pick(_clean), size: .075, bold: true, color: c, pos: const Offset(.5, .5)),
      IconLayer(iconId: 'div_dots', color: c, color2: const Color(0xFFD7263D), stroke: 2, size: .35, pos: const Offset(.5, .57)),
    ];
  }, preset: 'matte'),

  TemplateDef('night', 'شب و ماه', const [Color(0xFF2B5876), Color(0xFF4E4376)], () {
    return [
      IconLayer(iconId: 'moon', color: const Color(0xFFFFE8A3), color2: Colors.white, stroke: 3, size: .22, pos: const Offset(.5, .2)),
      TextLayer(text: 'شب بخیر', font: FontRegistry.pick(_hand), size: .11, color: const Color(0xFFFFE8A3), pos: const Offset(.5, .33)),
      TextLayer(text: 'خواب‌هایت پر از آرامش', font: FontRegistry.pick(_clean), size: .045, color: Colors.white, pos: const Offset(.5, .41)),
    ];
  }, preset: 'night'),

  TemplateDef('dua', 'آیه', const [Color(0xFF134E5E), Color(0xFF71B280)], () {
    const c = Colors.white;
    return [
      IconLayer(iconId: 'star8', color: c, color2: const Color(0xFFE9C46A), stroke: 2, size: .2, pos: const Offset(.5, .2)),
      TextLayer(
          text: 'أَلا بِذِکْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
          font: FontRegistry.pick(['Amiri', 'ScheherazadeNew', 'ArefRuqaa']),
          size: .07,
          color: c,
          pos: const Offset(.5, .32)),
      TextLayer(
          text: 'آگاه باشید، تنها با یاد خدا دل‌ها آرام می‌گیرد',
          font: FontRegistry.pick(_clean),
          size: .04,
          color: c,
          pos: const Offset(.5, .39)),
    ];
  }),
  for (final entry in const [
    ('birthday', 'تولد', 'جهان با آمدنت زیباتر شد', 'star8'),
    ('anniversary', 'سالگرد', 'یک سال دیگر کنار تو', 'hearts_two'),
    ('yalda', 'یلدا', 'بلندترین شب هم به صبح می‌رسد', 'moon'),
    ('nowruz', 'نوروز', 'بهار از همین پنجره آغاز می‌شود', 'sun'),
    ('muharram', 'محرم', 'السلام علیک یا اباعبدالله', 'div_dome'),
    ('thanks', 'سپاس', 'از مهر تو ممنونم', 'heart_sketch'),
    ('welcome', 'خوش‌آمد', 'به جمع ما خوش آمدید', 'rays'),
    ('congrats', 'تبریک', 'این پیروزی مبارکت باشد', 'star8'),
    ('hope', 'امید', 'هنوز هزار صبح در راه است', 'sun'),
    ('mountain', 'کوهستان', 'آرامش در سکوت قله‌هاست', 'mountains'),
    ('travel', 'سفر', 'قصه از همین جاده شروع شد', 'mountains'),
    ('memory', 'خاطره', 'این لحظه را نگه دار', 'corner'),
    ('friend', 'دوستی', 'خوشحالم که هستی', 'heart_sketch'),
    ('moonlight', 'مهتاب', 'ماه از لابه‌لای ابرها پیداست', 'moon'),
    ('quote2', 'نقل‌قول', 'هر روز فرصتی برای آغاز است', 'quote'),
    ('eid', 'عید', 'عیدتان سرشار از شادی', 'star8'),
    ('prayer', 'نیایش', 'دلم را به نور خود روشن کن', 'div_dome'),
    ('quiet', 'سکوت', 'کمی آرام‌تر', 'div_dots'),
    ('sunrise', 'سپیده', 'صبح از راه رسید', 'sun'),
    ('couplet', 'قاب شعر', 'بنی‌آدم اعضای یکدیگرند', 'corner'),
  ])
    TemplateDef(entry.$1, entry.$2, const [Color(0xff233b48), Color(0xff473857)], () => [
      IconLayer(iconId: entry.$4, color: const Color(0xffffd89b), size: .21, pos: const Offset(.5, .35)),
      TextLayer(text: entry.$3, font: FontRegistry.pick(entry.$1 == 'couplet' ? _nastaliq : _hand),
        size: .075, color: Colors.white, pos: const Offset(.5, .55)),
    ]),
];
