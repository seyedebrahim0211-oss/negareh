import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/updater.dart';
import '../data/presets.dart';
import '../data/templates.dart';
import 'editor/editor_page.dart';
import 'settings_page.dart';
import 'widgets/common.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => Updater.autoCheck(context));
  }

  Future<void> _photo({StartAction start = StartAction.none, TemplateDef? template}) async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2560, maxHeight: 2560, imageQuality: 96);
    if (x == null || !mounted) return;
    final bytes = await x.readAsBytes();
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => EditorPage(image: bytes, start: start, template: template)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(child: _header()),
          SliverToBoxAdapter(child: _mainActions()),
          SliverToBoxAdapter(child: _section('ابزارهای هوش مصنوعی', 'همه آفلاین، روی گوشی خودتان')),
          SliverToBoxAdapter(child: _aiTools()),
          SliverToBoxAdapter(child: _section('قالب‌های آماده', 'یک قالب انتخاب کنید و عکس خودتان را بگذارید')),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, childAspectRatio: 9 / 14, mainAxisSpacing: 10, crossAxisSpacing: 10),
              delegate: SliverChildBuilderDelegate(
                (_, i) => _templateCard(templates[i]),
                childCount: templates.length,
              ),
            ),
          ),
          SliverToBoxAdapter(child: _section('پس‌زمینه رنگی', 'بدون عکس، فقط متن')),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 90,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  for (final g in gradientBackgrounds)
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EditorPage(gradient: g))),
                      child: Container(
                        width: 60,
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: LinearGradient(colors: g, begin: Alignment.topRight, end: Alignment.bottomLeft),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 30)),
        ]),
      ),
    );
  }

  Widget _header() => Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 10, 8),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset('assets/icon/icon.png', width: 52, height: 52),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('نگاره', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: kGold)),
              Text('عکس‌نوشته‌ساز هوشمند', style: TextStyle(color: Colors.white60)),
            ]),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage())),
          ),
        ]),
      );

  Widget _mainActions() => Padding(
        padding: const EdgeInsets.all(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => _photo(),
          child: Ink(
            height: 150,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [Color(0xFF1B6B73), Color(0xFF0E3B43), Color(0xFF3E2C1C)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              boxShadow: [BoxShadow(color: kGold.withValues(alpha: .15), blurRadius: 20)],
            ),
            child: Stack(children: [
              const Positioned(left: 18, bottom: 14, child: Icon(Icons.auto_awesome, color: kGold, size: 54)),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('ساخت عکس‌نوشته', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  const Text('عکس را انتخاب کنید؛\nهوش مصنوعی رنگ، متن و چیدمان را پیشنهاد می‌دهد',
                      style: TextStyle(color: Colors.white70, height: 1.6)),
                  const Spacer(),
                  Row(children: const [
                    Icon(Icons.photo_library_outlined, size: 18, color: kGold),
                    SizedBox(width: 6),
                    Text('انتخاب از گالری', style: TextStyle(color: kGold)),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      );

  Widget _aiTools() {
    Widget tool(IconData i, String t, String s, VoidCallback onTap) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Ink(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: kSurface, borderRadius: BorderRadius.circular(18)),
              child: Column(children: [
                Icon(i, color: kGold, size: 30),
                const SizedBox(height: 6),
                Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                Text(s, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, color: Colors.white54)),
              ]),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(children: [
        tool(Icons.auto_fix_high, 'حذف شیء', 'پاک کردن افراد و اشیا', () => _photo(start: StartAction.eraser)),
        const SizedBox(width: 10),
        tool(Icons.person_outline, 'سوژه', 'متن پشت سوژه، پرتره', () => _photo(start: StartAction.subject)),
        const SizedBox(width: 10),
        tool(Icons.palette_outlined, 'اصلاح رنگ', 'رنگ و نور خودکار', () => _photo(start: StartAction.magic)),
      ]),
    );
  }

  Widget _section(String t, String s) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 22, 18, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          Text(s, style: const TextStyle(fontSize: 12, color: Colors.white54)),
        ]),
      );

  Widget _templateCard(TemplateDef t) => GestureDetector(
        onTap: () async {
          final choice = await showModalBottomSheet<String>(
            context: context,
            backgroundColor: kSurface,
            builder: (ctx) => SafeArea(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('با عکس خودم'),
                  onTap: () => Navigator.pop(ctx, 'photo'),
                ),
                ListTile(
                  leading: const Icon(Icons.gradient),
                  title: const Text('با پس‌زمینه رنگی'),
                  onTap: () => Navigator.pop(ctx, 'color'),
                ),
              ]),
            ),
          );
          if (!mounted) return;
          if (choice == 'photo') {
            _photo(template: t);
          } else if (choice == 'color') {
            Navigator.push(context, MaterialPageRoute(builder: (_) => EditorPage(template: t, gradient: t.preview)));
          }
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(colors: t.preview, begin: Alignment.topRight, end: Alignment.bottomLeft),
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(8),
          child: Text(
            t.name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 8)]),
          ),
        ),
      );
}
