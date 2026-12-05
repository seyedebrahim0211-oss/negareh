String normalizePersian(String input) {
  return input.replaceAll('ي', 'ی').replaceAll('ك', 'ک')
      .replaceAllMapped(RegExp('[0-9٠-٩]'), (m) {
        final code = m[0]!.codeUnitAt(0);
        return String.fromCharCode(0x6f0 + code - (code < 128 ? 48 : 0x660));
      })
      .replaceAllMapped(RegExp(r'(^|\s)(ن?می) +(روم|روی|رود|رویم|روید|روند|خواهم|شود|کنم|کند)(?=$|[\s،.!؟])'),
          (m) => '${m[1]}${m[2]}‌${m[3]}')
      .replaceAllMapped(RegExp(r'([آ-ی]) +(ها|های)(?=$|[\s،.!؟])'), (m) => '${m[1]}‌${m[2]}')
      .replaceAll(RegExp(r' +(?=[،؛؟!])'), '');
}

Iterable<String> sceneHashtags(Iterable<String> moods) sync* {
  const tags = {'nature': '#طبیعت', 'sea': '#آب_و_آسمان', 'child': '#کودکی',
    'love': '#عاشقانه', 'morning': '#لحظه_ها', 'faith': '#معنویت',
    'hope': '#امید', 'sad': '#دلتنگی'};
  for (final mood in moods.take(4)) {
    final tag = tags[mood];
    if (tag != null) yield tag;
  }
}
