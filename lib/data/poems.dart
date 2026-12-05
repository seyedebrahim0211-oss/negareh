/// Offline caption bank: classical (public-domain) Persian poetry, short
/// supplications and modern one-liners, tagged by mood so the on-device image
/// labeler can suggest fitting text.
class Caption {
  final String text;
  final String? source;
  final Set<String> tags;
  const Caption(this.text, this.tags, [this.source]);
}

const moods = <String, String>{
  'faith': 'معنوی',
  'love': 'عاشقانه',
  'nature': 'طبیعت',
  'child': 'کودک و خانواده',
  'hope': 'امید و انگیزه',
  'sad': 'دلتنگی',
  'morning': 'صبح و شب',
  'sea': 'دریا و آسمان',
};

const captions = <Caption>[
  // ---- faith
  Caption('اللهم انی أسألك رضاك\nخدایا، تنها رضایت تو را می‌خواهم...', {'faith'}),
  Caption('قرب به خدا\nهمین‌جاست؛\nجایی که آدمی خودش را کوچک‌تر می‌بیند\nو خدا را نزدیک‌تر...', {'faith', 'nature'}),
  Caption('أَلا بِذِکْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ\nآگاه باشید، تنها با یاد خدا دل‌ها آرام می‌گیرد', {'faith'}, 'رعد ۲۸'),
  Caption('إِنَّ مَعَ الْعُسْرِ يُسْرًا\nبه یقین با هر سختی، آسانی است', {'faith', 'hope'}, 'شرح ۶'),
  Caption('وَ هُوَ مَعَكُمْ أَيْنَ مَا كُنْتُمْ\nهر کجا باشید، او با شماست', {'faith'}, 'حدید ۴'),
  Caption('السلام علیک یا امام رضا\nدلم هوای حرم کرده...', {'faith'}),
  Caption('حسبی الله\nخدا برایم کافی است', {'faith', 'hope'}),
  Caption('خدایا\nآن‌چه خیر است، همان را برایم بخواه', {'faith'}),
  Caption('ای نام تو بهترین سرآغاز\nبی نام تو نامه کی کنم باز', {'faith'}, 'نظامی'),

  // ---- love
  Caption('یک لحظه‌ی شیرین', {'child', 'love'}),
  Caption('پسر کوچک من', {'child', 'love'}),
  Caption('در ازل پرتو حسنت ز تجلی دم زد\nعشق پیدا شد و آتش به همه عالم زد', {'love'}, 'حافظ'),
  Caption('من از آن روز که دربند توام آزادم\nپادشاهم که به دست تو اسیر افتادم', {'love'}, 'سعدی'),
  Caption('هر کسی کو دور ماند از اصل خویش\nباز جوید روزگار وصل خویش', {'love', 'sad'}, 'مولانا'),
  Caption('عاشقی پیداست از زاری دل\nنیست بیماری چو بیماری دل', {'love'}, 'مولانا'),
  Caption('تو را من چشم در راهم', {'love', 'sad'}, 'نیما یوشیج'),
  Caption('بی تو اینجا همه در حبس ابد تبعیدند', {'love', 'sad'}),
  Caption('جان من است او، هی مزنیدش\nآن من است او، هی مبریدش', {'love'}, 'مولانا'),

  // ---- child / family
  Caption('تمام دنیای من\nدر قدم‌های کوچک تو خلاصه می‌شود', {'child'}),
  Caption('خدا را شکر برای خنده‌هایت', {'child', 'faith'}),
  Caption('مادر\nتنها کلمه‌ای که همه‌ی دنیا را معنا می‌کند', {'child', 'love'}),
  Caption('پدر\nکوه استوار زندگی من', {'child'}),

  // ---- nature
  Caption('آسمان، بار امانت نتوانست کشید\nقرعه‌ی کار به نام من دیوانه زدند', {'nature', 'faith'}, 'حافظ'),
  Caption('برگ درختان سبز در نظر هوشیار\nهر ورقش دفتری است معرفت کردگار', {'nature', 'faith'}, 'سعدی'),
  Caption('بنی‌آدم اعضای یکدیگرند\nکه در آفرینش ز یک گوهرند', {'hope'}, 'سعدی'),
  Caption('هر کجا هستم باشم\nآسمان مال من است', {'nature', 'sea', 'hope'}, 'سهراب سپهری'),
  Caption('چشم‌ها را باید شست\nجور دیگر باید دید', {'nature', 'hope'}, 'سهراب سپهری'),
  Caption('زندگی آب تنی کردن در حوضچه‌ی اکنون است', {'nature', 'sea'}, 'سهراب سپهری'),
  Caption('در سکوت کوه\nصدای خدا را می‌شنوم', {'nature', 'faith'}),

  // ---- hope
  Caption('یوسف گم‌گشته بازآید به کنعان غم مخور\nکلبه‌ی احزان شود روزی گلستان غم مخور', {'hope'}, 'حافظ'),
  Caption('توانا بود هر که دانا بود\nز دانش دل پیر برنا بود', {'hope'}, 'فردوسی'),
  Caption('این نیز بگذرد', {'hope', 'sad'}),
  Caption('بعد از هر شب تاریک\nصبحی روشن در راه است', {'hope', 'morning'}),
  Caption('هرگز نمیرد آن که دلش زنده شد به عشق\nثبت است بر جریده‌ی عالم دوام ما', {'hope', 'love'}, 'حافظ'),
  Caption('ما زنده به آنیم که آرام نگیریم\nموجیم که آسودگی ما عدم ماست', {'hope', 'sea'}, 'کلیم کاشانی'),

  // ---- sad
  Caption('دلم گرفته\nبرای روزهایی که دیگر تکرار نمی‌شوند', {'sad'}),
  Caption('ای دوست بیا تا غم فردا نخوریم\nوین یک دم عمر را غنیمت شمریم', {'sad', 'hope'}, 'خیام'),
  Caption('هر که در این بزم مقرب‌تر است\nجام بلا بیشترش می‌دهند', {'sad', 'faith'}),

  // ---- morning / night
  Caption('صبح بخیر\nامروز هم خدا با ماست', {'morning', 'faith'}),
  Caption('سلام صبح\nسلام زندگی', {'morning'}),
  Caption('شب بخیر\nخواب‌هایت پر از آرامش', {'morning'}),
  Caption('چای و پنجره و باران\nو دیگر هیچ...', {'morning', 'nature'}),

  // ---- sea & sky
  Caption('دریا را دیدم\nو فهمیدم آرامش چقدر بزرگ است', {'sea'}),
  Caption('من به سیبی خوشنودم\nو به بوییدن یک بوته‌ی بابونه', {'nature'}, 'سهراب سپهری'),
];

/// Maps English ML Kit image labels to moods.
const labelMoods = <String, String>{
  'sky': 'sea', 'cloud': 'sea', 'sea': 'sea', 'ocean': 'sea', 'lake': 'sea', 'beach': 'sea',
  'river': 'nature', 'mountain': 'nature', 'desert': 'nature', 'tree': 'nature', 'plant': 'nature',
  'flower': 'nature', 'garden': 'nature', 'forest': 'nature', 'grass': 'nature', 'leaf': 'nature',
  'sunset': 'morning', 'night': 'morning', 'moon': 'morning', 'coffee': 'morning', 'tea': 'morning',
  'baby': 'child', 'child': 'child', 'toddler': 'child', 'smile': 'love', 'love': 'love',
  'temple': 'faith', 'mosque': 'faith', 'church': 'faith', 'chandelier': 'faith', 'religion': 'faith',
  'building': 'faith', 'tower': 'faith', 'dome': 'faith', 'carpet': 'faith',
  'rain': 'sad', 'snow': 'sad', 'bride': 'love', 'wedding': 'love', 'couple': 'love',
};
