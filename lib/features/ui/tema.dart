import 'package:flutter/material.dart';

const teal = Color(0xFF12A8B5);
const gelap = Color(0xFF191D21);

ThemeData temaKos() {
  final warna = ColorScheme.fromSeed(seedColor: teal).copyWith(primary: teal);
  final bulat = RoundedRectangleBorder(borderRadius: BorderRadius.circular(20));
  return ThemeData(
    colorScheme: warna,
    scaffoldBackgroundColor: const Color(0xFFF1F3F4),
    appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF1F3F4), surfaceTintColor: Colors.transparent),
    cardTheme: CardThemeData(color: Colors.white, elevation: 0, shape: bulat),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
    ),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(64, 52))),
    pageTransitionsTheme: PageTransitionsTheme(builders: {
      for (final p in TargetPlatform.values) p: const ZoomPageTransitionsBuilder(),
    }),
  );
}

/// Kepala halaman lengkung untuk login dan daftar.
class HeaderLengkung extends StatelessWidget implements PreferredSizeWidget {
  const HeaderLengkung(this.judul, {super.key});
  final String judul;

  @override
  Size get preferredSize => const Size.fromHeight(190);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: teal,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (Navigator.canPop(context)) const BackButton(color: Colors.white),
            const Spacer(),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.scale(
                  scale: v, alignment: Alignment.bottomLeft, child: child),
              child: Row(children: [
                const Icon(Icons.home_work_rounded, color: Colors.white, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(judul,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
