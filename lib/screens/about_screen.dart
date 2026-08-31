import 'package:flutter/material.dart';

/// Halaman informasi aplikasi TapEvent.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _font = 'Poppins';

  // ===== Palet warna brand =====
  static const _red = Color(0xFFFF2D4D);
  static const _pink = Color(0xFFE94057);
  static const _purple = Color(0xFF8B5CF6);
  static const _blue = Color(0xFF5B7BFA);
  static const _periwinkle = Color(0xFF6C7BF0);
  static const _softPink = Color(0xFFFFF0F3);
  static const _darkGray = Color(0xFF2A2A2E);
  static const _gray = Color(0xFF7A7A85);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDFDFF),
      body: Stack(
        children: [
          // ===== Background image =====
          Positioned.fill(
            child: Image.asset(
              'assets/images/bg_tentang1.png',
              fit: BoxFit.fill,
            ),
          ),

          // ===== Konten =====
          SafeArea(
            child: Column(
              children: [
                // ---- Bar atas: tombol kembali + judul ----
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 12, 4),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: _darkGray,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'Tentang TapEvent',
                        style: TextStyle(
                          fontFamily: _font,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: _darkGray,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(top: 40),
                    child: Column(
                      children: [
                        // ---- Logo (sudah memuat teks TapEvent) ----
                        Container(
                          width: 200,
                          height: 133,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // ---- Version badge ----
                        const _VersionBadge(),

                        const SizedBox(height: 14),

                        // ---- Card deskripsi ----
                        const _DescriptionCard(),

                        const SizedBox(height: 16),

                        // ---- Feature cards ----
                        const SizedBox(
                          width: double.infinity,
                          child: Column(
                            children: [
                              _FeatureCard(
                                icon: Icons.calendar_month_rounded,
                                title: 'Buat & kelola event',
                                description:
                                    'Buat event baru, atur jadwal, lokasi,\n'
                                    'dan detail event dengan mudah.',
                              ),
                              SizedBox(height: 8),
                              _FeatureCard(
                                icon: Icons.qr_code_scanner_rounded,
                                title: 'Presensi via QR code',
                                description: 'Lakukan presensi dengan cepat\n'
                                    'menggunakan QR code yang aman.',
                              ),
                              SizedBox(height: 8),
                              _FeatureCard(
                                icon: Icons.history_rounded,
                                title: 'Riwayat kehadiran',
                                description: 'Lihat riwayat kehadiran semua event\n'
                                    'yang pernah kamu ikuti.',
                              ),
                              SizedBox(height: 8),
                              _FeatureCard(
                                icon: Icons.groups_rounded,
                                title: 'Kolaborasi panitia',
                                description: 'Bekerja sama dengan tim panitia untuk\n'
                                    'event yang lebih sukses.',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 60),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
//  VERSION BADGE
// =====================================================================
class _VersionBadge extends StatelessWidget {
  const _VersionBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFF6C7BF0).withValues(alpha: 0.18),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5B7BFA).withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        'Versi 1.0.0',
        style: TextStyle(
          fontFamily: AboutScreen._font,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: AboutScreen._periwinkle,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

// =====================================================================
//  DESCRIPTION CARD
// =====================================================================
class _DescriptionCard extends StatelessWidget {
  const _DescriptionCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(26, 20, 26, 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5B7BFA).withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // ---- Garis dekoratif pendek di tengah atas ----
          Container(
            width: 38,
            height: 3,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AboutScreen._blue, AboutScreen._purple],
              ),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 14),
          const Text.rich(
            TextSpan(
              style: TextStyle(
                fontFamily: AboutScreen._font,
                fontSize: 13,
                height: 1.55,
                color: AboutScreen._darkGray,
              ),
              children: [
                TextSpan(
                  text: 'TapEvent',
                  style: TextStyle(
                    color: AboutScreen._red,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text:
                      ' adalah platform untuk mengelola event kampus jadi '
                      'mudah: membuat event, mengelola pendaftaran, presensi '
                      'via QR code, dan melihat riwayat kehadiran dalam satu '
                      'aplikasi.',
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// =====================================================================
//  FEATURE CARD
// =====================================================================
class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5B7BFA).withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // ---- Icon box (soft pink) ----
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: AboutScreen._softPink,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              size: 26,
              color: AboutScreen._pink,
            ),
          ),
          const SizedBox(width: 14),
          // ---- Teks ----
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AboutScreen._font,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AboutScreen._darkGray,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: const TextStyle(
                    fontFamily: AboutScreen._font,
                    fontSize: 11,
                    height: 1.35,
                    color: AboutScreen._gray,
                  ),
                ),
              ],
            ),
          ),
          // ---- Chevron (biru) ----
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AboutScreen._periwinkle,
          ),
        ],
      ),
    );
  }
}
