import 'dart:io';
import 'dart:async';
import 'dart:math';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:crypto/crypto.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:screen_protector/screen_protector.dart';

// ZYNOX FINAL SYNC VERSION
const String CURRENT_APP_VERSION = "1.0.3";

// SUPABASE AUTH UUID & USER INFO
String currentUserId = "";
String currentUserUid = "";
String currentHardwareId = "";
String currentDeviceName = "Unknown Device";
String currentUserName = "User";
String localProfileImagePath = "";

// GLOBAL SUBSCRIPTION SYSTEM
String globalCurrentPlan = "Free";
DateTime? globalPlanExpiry;

// NOTIFICATION LOGIC
DateTime globalLastSeenNotification = DateTime.fromMillisecondsSinceEpoch(0);

// ADMIN PANEL DYNAMIC SETTINGS SYNC
String globalWebsiteUrl = "https://google.com";
String globalTelegramLink = "";
String globalTelegramGroupLink = "";
String globalWhatsappLink = "https://wa.me/";
String globalInstagramLink = "https://instagram.com/";
String globalYoutubeLink = "https://youtube.com/";
String globalSupportEmail = "support@zynoxtv.com";
String globalUpiId = "wicvlox.i@oksbi";
String globalPaymentQrUrl =
    "https://blogger.googleusercontent.com/img/b/R29vZ2xl/AVvXsEh4wZ-2FEPEhofbqHtjDJ4fSwQUBK2iiyRtQAtikhZeAoQ1GSwBzWh1qfpaelzZWZBW7C_bTtNUdLDAGm8rK71pV4aJ65jRimqxADOR5m_EV6_lK2bI_Ok7R0PpXoDfaYKTn7VO-_a9pfkhjQj_IrZlGfBiP4TFe-2yBab3wE3g8CV0_VLX9KyW5JfnL0s/s769/IMG_20260425_204423.webp";

String globalPrivacyPolicy =
    "At Zynox TV, your privacy and security are our highest priorities...";
String globalTermsConditions = "Terms and Conditions will be updated soon.";
bool globalBlockScreenshots = false;

// UPDATE SYSTEM VARIABLES
String globalLatestAppVersion = "1.0.3";
String globalAppApkUrl = "https://google.com";
List<String> globalUpdateFeatures = [
  "New Zynox branding and logos",
  "Ultra-Premium Light Mode UI",
  "Upgraded dynamic exact Search Engine matching",
  "Optimized settings positioning",
  "Bug fixes across various app screens"
];

List<String> globalRecentSearches = [];

final ValueNotifier<List<Anime>> animeListNotifier = ValueNotifier([]);
final ValueNotifier<List>> heroSliderNotifier =
    ValueNotifier([]);
final ValueNotifier<List<CWItem>> continueWatchingNotifier = ValueNotifier([]);
final ValueNotifier<List<SavedEpisode>> myListNotifier = ValueNotifier([]);
final ValueNotifier> globalAnimeViewsNotifier =
    ValueNotifier({});
final ValueNotifier> globalEpisodeViewsNotifier =
    ValueNotifier({});
final ValueNotifier>> globalAnimeLikesNotifier =
    ValueNotifier({});

// PREMIUM LIGHT MODE THEME CONSTANTS
const Color animeMxPurple = Color(0xFF6D28D9); // Royal Violet Accent
const Color animeMxPurpleSoft = Color(0xFFF3E8FF);
const Color goldenColor = Color(0xFFD4AF37); // Metallic Gold
const Color backgroundLight = Color(0xFFFAF8F5); // Alabaster / Champagne Ivory
const Color backgroundCards = Color(0xFFFFFFFF);
const Color borderLight = Color(0xFFE7E2DA);
const Color textPrimary = Color(0xFF14121A);
const Color textSecondary = Color(0xFF6B6678);

// Compatibility aliases
const Color backgroundDark = backgroundLight;

Color getBg(BuildContext context) => backgroundLight;
Color getCard(BuildContext context) => backgroundCards;
Color getText(BuildContext context) => textPrimary;
Color getSubText(BuildContext context) => textSecondary;

final List<Color> avatarColors = [
  Colors.redAccent,
  Colors.blueAccent,
  Colors.green,
  Colors.purpleAccent,
  Colors.teal,
  Colors.orange,
  Colors.pinkAccent,
  Colors.indigo
];

Color getAvatarColor(String input) => input.isEmpty
    ? Colors.grey
    : avatarColors[input.codeUnitAt(0) % avatarColors.length];
String getAvatarLetter(String input) =>
    input.isEmpty ? "?" : input[0].toUpperCase();

ImageProvider? getAvatarImageProvider(String path) {
  if (path.isEmpty) return null;
  if (path.startsWith('http')) return NetworkImage(path);
  return FileImage(File(path));
}

String formatViewsCount(int views) {
  if (views >= 1000000) return "${(views / 1000000).toStringAsFixed(1)}M";
  if (views >= 1000) return "${(views / 1000).toStringAsFixed(1)}k";
  return views.toString();
}

String formatDubStatus(String input) {
  String clean = input.toUpperCase().trim();
  if (clean == "DUB" || clean == "ZTV-DUB" || clean == "ZTV DUB") return "Z DUB";
  return clean;
}

Color getDubColor(String input) {
  String clean = input.toUpperCase().trim();
  if (clean.contains("FAN DUB")) return const Color(0xFFD97706);
  if (clean.contains("MIX")) return const Color(0xFF2563EB);
  return const Color(0xFFDC2626);
}

String getSeasonText(Anime anime) {
  if (anime.category.toLowerCase().contains("movie")) return "MOVIE";
  if (anime.seasonsList.isEmpty) return "S1";
  List<String> sNums = [];
  for (var s in anime.seasonsList) {
    String num = s.name.replaceAll(RegExp(r'[^0-9]'), '');
    if (num.isNotEmpty) sNums.add(num);
  }
  if (sNums.isEmpty) return "S1";
  return "S${sNums.join(',')}";
}

int getTotalEpisodes(Anime anime) {
  if (anime.seasonsList.isEmpty) return 0;
  return anime.seasonsList
      .fold(0, (sum, season) => sum + season.episodes.length);
}

int getFirstValidSeason(Anime anime) {
  if (anime.seasonsList.isEmpty) return 0;
  int idx = anime.seasonsList.indexWhere((s) => s.episodes.isNotEmpty);
  return idx == -1 ? 0 : idx;
}

DateTime? getPlanExpiryDate(String createdAt, String planName) {
  DateTime start = DateTime.parse(createdAt).toLocal();
  if (planName.toLowerCase().contains("14") ||
      planName.toLowerCase().contains("bronze")) {
    return start.add(const Duration(days: 30));
  }
  if (planName.toLowerCase().contains("45") ||
      planName.toLowerCase().contains("silver")) {
    return start.add(const Duration(days: 30));
  }
  if (planName.toLowerCase().contains("99") ||
      planName.toLowerCase().contains("gold")) {
    return start.add(const Duration(days: 30));
  }
  if (planName.toLowerCase().contains("150") ||
      planName.toLowerCase().contains("diamond")) {
    return start.add(const Duration(days: 30));
  }
  return start.add(const Duration(days: 30));
}

class SmoothPageRoute extends PageRouteBuilder {
  final Widget page;
  SmoothPageRoute({required this.page})
      : super(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 280),
        );
}

class FadeIndexedStack extends StatefulWidget {
  final int index;
  final List<Widget> children;
  const FadeIndexedStack(
      {super.key, required this.index, required this.children});
  @override
  State<FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 220))
      ..forward();
  }

  @override
  void didUpdateWidget(FadeIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
        opacity: _controller,
        child: IndexedStack(index: widget.index, children: widget.children));
  }
}

class BouncingCard extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const BouncingCard({super.key, required this.child, required this.onTap});

  @override
  State<BouncingCard> createState() => _BouncingCardState();
}

class _BouncingCardState extends State<BouncingCard>
    with SingleTickerProviderStateMixin {
  late double _scale;
  late AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 100),
        lowerBound: 0.0,
        upperBound: 0.04)
      ..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) => _controller.forward();
  void _onTapUp(TapUpDetails details) {
    _controller.reverse();
    widget.onTap();
  }

  void _onTapCancel() => _controller.reverse();

  @override
  Widget build(BuildContext context) {
    _scale = 1 - _controller.value;
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: Transform.scale(scale: _scale, child: widget.child),
    );
  }
}

PreferredSizeWidget appbarBottomLine() {
  return PreferredSize(
    preferredSize: const Size.fromHeight(1.0),
    child: Container(color: borderLight, height: 1.0),
  );
}

BoxDecoration luxuryCardDecoration({double radius = 16, bool goldBorder = false}) {
  return BoxDecoration(
    color: backgroundCards,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: goldBorder ? goldenColor.withOpacity(0.55) : borderLight,
      width: 1.2,
    ),
    boxShadow: [
      BoxShadow(
        color: const Color(0xFF1A1230).withOpacity(0.05),
        blurRadius: 16,
        offset: const Offset(0, 6),
      ),
    ],
  );
}

Future<bool?> showCustomDeleteDialog(
    BuildContext context, String title, String actionText) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: backgroundCards,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: borderLight),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    color: textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text("Cancel",
                      style: TextStyle(color: textSecondary, fontSize: 15)),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(actionText,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

Future<bool> checkVpnConnection() async {
  bool isVpn = false;
  try {
    List<NetworkInterface> interfaces = await NetworkInterface.list(
        includeLoopback: false, type: InternetAddressType.any);
    for (var interface in interfaces) {
      String name = interface.name.toLowerCase();
      if (name.contains("tun") ||
          name.contains("ppp") ||
          name.contains("pptp") ||
          name.contains("tap") ||
          name.contains("ipsec")) {
        isVpn = true;
        break;
      }
    }
  } catch (e) {}
  return isVpn;
}

Future<String> getActualDeviceName() async {
  try {
    final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
      return "${androidInfo.brand} ${androidInfo.model}";
    } else if (Platform.isIOS) {
      IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
      return iosInfo.name;
    }
  } catch (e) {}
  return "Unknown Device";
}

Future<String> getHardwareDeviceId() async {
  String rawId = "UNKNOWN";
  try {
    final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
      rawId = "${androidInfo.brand}_${androidInfo.model}_${androidInfo.id}";
    } else if (Platform.isIOS) {
      IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
      rawId = "${iosInfo.name}_${iosInfo.identifierForVendor}";
    }
  } catch (e) {}
  if (rawId == "UNKNOWN") rawId = const Uuid().v4();
  var bytes = utf8.encode(rawId);
  var digest = sha256.convert(bytes);
  return digest.toString().substring(0, 16).toUpperCase();
}

Future<void> fetchGlobalAnimeViews() async {
  try {
    final response = await Supabase.instance.client
        .from('episode_views')
        .select('episode_id, view_count');
    Map<String, int> viewsMap = {};
    Map<String, int> episodeViewsMap = {};
    if (response != null) {
      for (var row in response) {
        String epId = row['episode_id'];
        int vCount = row['view_count'] ?? 0;
        episodeViewsMap[epId] = vCount;
        List<String> parts = epId.split('_');
        if (parts.length >= 3) {
          String title = parts.sublist(0, parts.length - 2).join('_');
          viewsMap[title] = (viewsMap[title] ?? 0) + vCount;
        }
      }
    }
    globalAnimeViewsNotifier.value = viewsMap;
    globalEpisodeViewsNotifier.value = episodeViewsMap;
  } catch (e) {}
}

class CWService {
  Future<void> saveCWList(String userId, List<CWItem> cwList) async {
    final savedData = cwList.map((item) => item.toJson()).toList();
    try {
      await Supabase.instance.client
          .from('user_preferences')
          .update({'continue_watching': savedData}).eq('id', userId);
    } catch (e) {}
  }
}

class RecentSearchesService {
  Future<void> saveRecentSearches(String userId, List<String> searches) async {
    final newSearches = [...searches];
    if (newSearches.length > 5) newSearches.removeLast();
    try {
      await Supabase.instance.client.from('user_preferences').update(
          {'recent_searches': jsonEncode(newSearches)}).eq('id', userId);
    } catch (e) {}
  }
}

class MyListService {
  Future<void> saveMyList(String userId, List<SavedEpisode> savedList) async {
    final savedData = savedList.map((item) => item.toJson()).toList();
    try {
      await Supabase.instance.client
          .from('user_preferences')
          .update({'saved_anime': savedData}).eq('id', userId);
    } catch (e) {}
  }
}

class CWItem {
  final Anime anime;
  int seasonIndex;
  int episodeIndex;
  Duration position;
  Duration totalDuration;
  DateTime lastWatched;
  CWItem(
      {required this.anime,
      required this.seasonIndex,
      required this.episodeIndex,
      required this.position,
      required this.totalDuration,
      required this.lastWatched});
  Map<String, dynamic> toJson() => {
        'animeTitle': anime.title,
        'seasonIndex': seasonIndex,
        'episodeIndex': episodeIndex,
        'positionInSeconds': position.inSeconds,
        'totalDurationInSeconds': totalDuration.inSeconds,
        'lastWatched': lastWatched.toIso8601String()
      };
  static CWItem fromJson(Map<String, dynamic> json, List<Anime> allAnime) {
    try {
      final animeMatch =
          allAnime.firstWhere((anime) => anime.title == json['animeTitle']);
      DateTime lw = DateTime.now();
      if (json['lastWatched'] != null) {
        lw = DateTime.parse(json['lastWatched']);
      }
      return CWItem(
          anime: animeMatch,
          seasonIndex: json['seasonIndex'],
          episodeIndex: json['episodeIndex'],
          position: Duration(seconds: json['positionInSeconds']),
          totalDuration: Duration(seconds: json['totalDurationInSeconds']),
          lastWatched: lw);
    } catch (e) {
      return CWItem(
          anime: allAnime.isNotEmpty ? allAnime[0] : _getDummyAnime(),
          seasonIndex: 0,
          episodeIndex: 0,
          position: const Duration(),
          totalDuration: const Duration(),
          lastWatched: DateTime.now());
    }
  }
}

class SavedEpisode {
  final Anime anime;
  final int seasonIndex;
  final int episodeIndex;
  SavedEpisode(
      {required this.anime,
      required this.seasonIndex,
      required this.episodeIndex});
  Map<String, dynamic> toJson() => {
        'animeTitle': anime.title,
        'seasonIndex': seasonIndex,
        'episodeIndex': episodeIndex
      };
}

class Episode {
  final String id, title, image, duration, views, videoUrl;
  final DateTime createdAt;
  Episode(
      {required this.id,
      required this.title,
      required this.image,
      required this.duration,
      this.views = "0",
      required this.videoUrl,
      required this.createdAt});
}

class Season {
  final String id, name;
  final List<Episode> episodes;
  Season({required this.id, required this.name, required this.episodes});
}

class Anime {
  final String id,
      title,
      image,
      genre,
      rating,
      dubStatus,
      season,
      status,
      views,
      category,
      subCategory,
      description;
  final Color dubColor;
  final List<Season> seasonsList;
  final bool isNew;
  final DateTime createdAt;
  Anime(
      {required this.id,
      required this.title,
      required this.image,
      this.genre = "Action",
      this.rating = "PG-13",
      this.dubStatus = "DUB",
      this.season = "Season 1",
      this.status = "Ongoing",
      this.views = "0",
      this.dubColor = const Color(0xFFDC2626),
      required this.seasonsList,
      this.category = "",
      this.subCategory = "",
      this.isNew = false,
      this.description = "",
      required this.createdAt});
}

Anime _getDummyAnime() => Anime(
    id: '0',
    title: 'Loading...',
    image: '',
    seasonsList: [],
    createdAt: DateTime.now());

class LatestEpisodeItem {
  final Anime anime;
  final int seasonIndex, episodeIndex;
  final Episode episode;
  LatestEpisodeItem(
      {required this.anime,
      required this.seasonIndex,
      required this.episodeIndex,
      required this.episode});
}

void main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();

    String secureUrl = utf8.decode(base64Decode(
        'aHR0cHM6Ly95bmd6ZmdmcHl1ZnVzcmJpdGFnbC5zdXBhYmFzZS5jbw=='));
    String secureKey = utf8.decode(base64Decode(
        'c2JfcHVibGlzaGFibGVfNkJEMG1vRXBPblVUZmloYlJVcGRPUV9VMmdKQ0g1VQ=='));
    await Supabase.initialize(url: secureUrl, anonKey: secureKey);

    SharedPreferences prefs = await SharedPreferences.getInstance();
    localProfileImagePath = prefs.getString('local_avatar_path') ?? "";

    String? lastSeenStr = prefs.getString('last_seen_notification');
    if (lastSeenStr != null) {
      globalLastSeenNotification = DateTime.parse(lastSeenStr);
    }
  } catch (e) {
    debugPrint("Startup Error: $e");
  }

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: backgroundCards,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);

  runApp(const AniXApp());
}

Future<void> launchInBrowser(String url) async {
  if (url.isEmpty) return;
  final Uri uri = Uri.parse(url);
  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {}
}

class AniXApp extends StatelessWidget {
  const AniXApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Zynox TV",
      themeMode: ThemeMode.light,
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: animeMxPurple,
        colorScheme: ColorScheme.fromSeed(
          seedColor: animeMxPurple,
          brightness: Brightness.light,
          primary: animeMxPurple,
          secondary: goldenColor,
          surface: backgroundCards,
        ),
        scaffoldBackgroundColor: backgroundLight,
        useMaterial3: true,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        appBarTheme: const AppBarTheme(
          backgroundColor: backgroundLight,
          foregroundColor: textPrimary,
          surfaceTintColor: Colors.transparent,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: backgroundCards,
          selectedItemColor: animeMxPurple,
          unselectedItemColor: textSecondary,
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AppUpdateScreen extends StatelessWidget {
  const AppUpdateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false,
      child: Scaffold(
        backgroundColor: backgroundLight,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 24),
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: goldenColor.withOpacity(0.6), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                          color: animeMxPurple.withOpacity(0.18),
                          blurRadius: 24)
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Image.network(
                      "https://blogger.googleusercontent.com/img/b/R29vZ2xl/AVvXsEgzwWmpS-HEyqBkWnSSFblqCtbvz3lQHr7w9OiqYAkx16F-r5gllZW61gydx1SlA8WjZxBUDy39mtNYDEDKqknkGA_TqdeMyKnzyvU9fYN5OJI1VPIggjqHkRtwyf_X9tSY5-em1xvoZC818AHsMAL7n2wufum4kK92lK9IjU9ofwreAVaw3RXiy-PMsSQ/s1024/app_logo.png",
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => Container(
                          color: animeMxPurple,
                          child: const Icon(Icons.tv,
                              color: Colors.white, size: 46)),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text("ZYNOX TV",
                    style: TextStyle(
                        color: textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5)),
                const SizedBox(height: 32),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: luxuryCardDecoration(radius: 22, goldBorder: true),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Update Required",
                          style: TextStyle(
                              color: textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text("Version $globalLatestAppVersion",
                          style: const TextStyle(
                              color: animeMxPurple,
                              fontSize: 15,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 16),
                      const Divider(color: borderLight, thickness: 1),
                      const SizedBox(height: 16),
                      const Text("What's New:",
                          style: TextStyle(
                              color: textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      ...globalUpdateFeatures.map((feature) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text("• $feature",
                                style: const TextStyle(
                                    color: textSecondary,
                                    fontSize: 14,
                                    height: 1.4)),
                          )),
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: animeMxPurple,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28)),
                    ),
                    onPressed: () => launchInBrowser(globalAppApkUrl),
                    child: const Text("UPDATE NOW",
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SecurityBlockScreen extends StatelessWidget {
  final String title;
  final String message;
  final bool isSuspended;
  const SecurityBlockScreen(
      {super.key,
      this.title = "Security Violation",
      this.message =
          "VPN, Proxy, or unsecured connection detected.\n\nPlease disable any VPN to continue using Zynox TV.",
      this.isSuspended = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                  isSuspended ? Icons.gavel_rounded : Icons.wifi_off_rounded,
                  color: const Color(0xFFDC2626),
                  size: 76),
              const SizedBox(height: 28),
              Text(title,
                  style: const TextStyle(
                      color: textPrimary,
                      fontSize: 25,
                      fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center),
              const SizedBox(height: 14),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: textSecondary, fontSize: 15, height: 1.6)),
              if (isSuspended) ...[
                const SizedBox(height: 36),
                SizedBox(
                  height: 50,
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: animeMxPurple,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const SupportPage())),
                    icon: const Icon(Icons.support_agent),
                    label: const Text("Contact Support / Help",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
              if (!isSuspended) ...[
                const SizedBox(height: 36),
                SizedBox(
                  height: 50,
                  width: 200,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: borderLight),
                        foregroundColor: textPrimary,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                    onPressed: () => Navigator.pushReplacement(context,
                        MaterialPageRoute(builder: (_) => const AuthGate())),
                    icon: const Icon(Icons.refresh),
                    label: const Text("Retry",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    _checkDeviceAndAuth();
  }

  Future<void> _checkDeviceAndAuth() async {
    try {
      bool vpnActive =
          await checkVpnConnection().timeout(const Duration(seconds: 5));
      if (vpnActive) {
        if (mounted) {
          Navigator.pushReplacement(context,
              MaterialPageRoute(builder: (_) => const SecurityBlockScreen()));
        }
        return;
      }

      currentHardwareId = await getHardwareDeviceId();
      currentDeviceName = await getActualDeviceName();

      final existingUser = await Supabase.instance.client
          .from('user_preferences')
          .select()
          .eq('device_id', currentHardwareId)
          .maybeSingle()
          .timeout(const Duration(seconds: 10));

      if (existingUser != null) {
        currentUserId = existingUser['id'];
        currentUserName = existingUser['name'] ?? "User";
        currentUserUid =
            existingUser['uid'] ?? currentUserId.substring(0, 8).toUpperCase();

        if (existingUser['status'] == 'Inactive') {
          if (mounted) {
            Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                    builder: (_) => const SecurityBlockScreen(
                        title: "Account Suspended",
                        message: "Your account has been restricted.",
                        isSuspended: true)));
          }
          return;
        }
        if (mounted) {
          Navigator.pushReplacement(
              context, SmoothPageRoute(page: const MainScreen()));
        }
        return;
      }

      try {
        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.clear();
      } catch (e) {}

      animeListNotifier.value.clear();
      continueWatchingNotifier.value.clear();
      myListNotifier.value.clear();

      var user = Supabase.instance.client.auth.currentUser;
      if (user == null) {
        try {
          await Supabase.instance.client.auth
              .signInAnonymously()
              .timeout(const Duration(seconds: 10));
          user = Supabase.instance.client.auth.currentUser;
        } catch (e) {}
      }

      currentUserId = user?.id ?? const Uuid().v4();

      if (mounted) {
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const NameEntryScreen()));
      }
    } catch (e) {
      if (mounted) {
        Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (_) => SecurityBlockScreen(
                    title: "Connection Error",
                    message:
                        "Unable to connect. Please check your internet and tap Retry.\n(Error: ${e.toString().split('\n')[0]})")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            RichText(
                text: const TextSpan(children: [
              TextSpan(
                  text: "Zynox ",
                  style: TextStyle(
                      color: textPrimary,
                      fontSize: 40,
                      fontWeight: FontWeight.w900)),
              TextSpan(
                  text: "TV",
                  style: TextStyle(
                      color: animeMxPurple,
                      fontSize: 40,
                      fontWeight: FontWeight.w900))
            ])),
            const SizedBox(height: 20),
            const CircularProgressIndicator(color: animeMxPurple),
          ],
        ),
      ),
    );
  }
}

class NameEntryScreen extends StatefulWidget {
  const NameEntryScreen({super.key});
  @override
  State<NameEntryScreen> createState() => _NameEntryScreenState();
}

class _NameEntryScreenState extends State<NameEntryScreen> {
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  bool _isLoading = false;

  Future<void> _saveName() async {
    if (_firstNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("First Name is required!")));
      return;
    }
    setState(() => _isLoading = true);
    try {
      String fullName =
          "${_firstNameController.text.trim()} ${_lastNameController.text.trim()}"
              .trim();
      String shortUid =
          currentUserId.replaceAll('-', '').substring(0, 8).toUpperCase();

      await Supabase.instance.client.from('user_preferences').insert({
        'id': currentUserId,
        'device_id': currentHardwareId,
        'name': fullName,
        'uid': shortUid,
        'device_name': currentDeviceName,
        'status': 'Active',
        'continue_watching': [],
        'saved_anime': [],
        'recent_searches': []
      });

      currentUserName = fullName;
      currentUserUid = shortUid;

      try {
        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setBool('tour_completed', false);
      } catch (e) {}

      if (mounted) {
        Navigator.pushReplacement(
            context, SmoothPageRoute(page: const MainScreen()));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Something went wrong. Check your connection."),
            backgroundColor: Color(0xFFDC2626)));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                        color: goldenColor.withOpacity(0.6), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                          color: animeMxPurple.withOpacity(0.18),
                          blurRadius: 20)
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Image.network(
                      "https://blogger.googleusercontent.com/img/b/R29vZ2xl/AVvXsEgzwWmpS-HEyqBkWnSSFblqCtbvz3lQHr7w9OiqYAkx16F-r5gllZW61gydx1SlA8WjZxBUDy39mtNYDEDKqknkGA_TqdeMyKnzyvU9fYN5OJI1VPIggjqHkRtwyf_X9tSY5-em1xvoZC818AHsMAL7n2wufum4kK92lK9IjU9ofwreAVaw3RXiy-PMsSQ/s1024/app_logo.png",
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => Container(
                          color: animeMxPurple,
                          child:
                              const Icon(Icons.tv, color: Colors.white, size: 46)),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                RichText(
                    text: const TextSpan(children: [
                  TextSpan(
                      text: "Zynox ",
                      style: TextStyle(
                          color: textPrimary,
                          fontSize: 32,
                          fontWeight: FontWeight.w900)),
                  TextSpan(
                      text: "TV",
                      style: TextStyle(
                          color: animeMxPurple,
                          fontSize: 32,
                          fontWeight: FontWeight.w900))
                ])),
                const SizedBox(height: 8),
                const Text("Welcome! Let's set up your profile.",
                    style: TextStyle(color: textSecondary, fontSize: 14)),
                const SizedBox(height: 36),
                TextField(
                  controller: _firstNameController,
                  style: const TextStyle(color: textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: "First Name",
                    hintStyle: const TextStyle(color: textSecondary),
                    filled: true,
                    fillColor: backgroundCards,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: borderLight)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: borderLight)),
                    contentPadding: const EdgeInsets.all(16),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _lastNameController,
                  style: const TextStyle(color: textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: "Last Name (Optional)",
                    hintStyle: const TextStyle(color: textSecondary),
                    filled: true,
                    fillColor: backgroundCards,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: borderLight)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: borderLight)),
                    contentPadding: const EdgeInsets.all(16),
                  ),
                ),
                const SizedBox(height: 32),
                Container(
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(
                        colors: [animeMxPurple, Color(0xFF4C1D95)]),
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent),
                    onPressed: _isLoading ? null : _saveName,
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text("Create",
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 20),
                TextButton.icon(
                  onPressed: () => Navigator.push(
                      context, SmoothPageRoute(page: const SupportPage())),
                  icon: const Icon(Icons.help_outline,
                      color: textSecondary, size: 18),
                  label: const Text("Need Help? Contact Support",
                      style: TextStyle(color: textSecondary, fontSize: 14)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _index = 0;
  bool _isDataLoading = true;
  RealtimeChannel? _presenceChannel;
  RealtimeChannel? _dbChannel;
  final ScrollController _profileScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadEverything();
    _initPresence();
    _initRealtimeSync();
  }

  void _initPresence() {
    _presenceChannel = Supabase.instance.client.channel('online-users');
    _presenceChannel?.subscribe((status, [error]) async {
      if (status == RealtimeSubscribeStatus.subscribed) {
        await _presenceChannel?.track({
          'user': currentUserId,
          'online_at': DateTime.now().toIso8601String()
        });
      }
    });
  }

  void _initRealtimeSync() {
    _dbChannel = Supabase.instance.client.channel('public:user_panel')
      ..onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'anime_list',
          callback: (payload) {
            _fetchDatabaseCatalog();
            if (payload.eventType == PostgresChangeEvent.insert) {
              _showInAppNotification("New Anime Added!",
                  "A new anime was just added to Zynox TV.");
            }
          })
      ..onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'user_preferences',
          filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'id',
              value: currentUserId),
          callback: (payload) => _handleUserUpdate(payload.newRecord))
      ..subscribe();
  }

  void _showInAppNotification(String title, String body) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.white)),
            const SizedBox(height: 2),
            Text(body,
                style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
        backgroundColor: animeMxPurple,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _handleUserUpdate(Map<String, dynamic> newRecord) {
    if (newRecord['status'] == 'Inactive') {
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => const SecurityBlockScreen(
                  title: "Account Suspended",
                  message:
                      "Your account has been restricted due to violation of policies.",
                  isSuspended: true)));
    }
  }

  @override
  void dispose() {
    _presenceChannel?.unsubscribe();
    _dbChannel?.unsubscribe();
    _profileScrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchGlobalPlan() async {
    try {
      final res = await Supabase.instance.client
          .from('payment_requests')
          .select()
          .eq('user_id', currentUserId)
          .eq('status', 'Approved')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      if (res != null) {
        DateTime? expiry = getPlanExpiryDate(res['created_at'], res['plan']);
        if (expiry != null && expiry.isAfter(DateTime.now())) {
          globalCurrentPlan = res['plan'];
          globalPlanExpiry = expiry;
        } else {
          globalCurrentPlan = "Free";
        }
      } else {
        globalCurrentPlan = "Free";
      }
    } catch (e) {}
  }

  Future<void> _loadEverything() async {
    await _fetchSettings();
    try {
      final updateRes = await Supabase.instance.client
          .from('app_updates')
          .select()
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      if (updateRes != null) {
        String dbVersion = updateRes['version']?.toString().trim() ?? "";
        if (dbVersion.isNotEmpty && dbVersion != CURRENT_APP_VERSION) {
          globalLatestAppVersion = dbVersion;
          globalAppApkUrl =
              updateRes['apk_url']?.toString().trim() ?? "https://google.com";
          String featuresRaw = updateRes['whats_new']?.toString() ?? "";
          if (featuresRaw.isNotEmpty) {
            globalUpdateFeatures = featuresRaw.split('\n');
          }
          if (mounted) {
            Navigator.pushReplacement(context,
                MaterialPageRoute(builder: (_) => const AppUpdateScreen()));
            return;
          }
        }
      }
    } catch (e) {}

    await _fetchGlobalPlan();
    await fetchGlobalAnimeViews();

    if (animeListNotifier.value.isEmpty) {
      await _fetchDatabaseCatalog();
    } else {
      _fetchDatabaseCatalog();
    }

    await _fetchUserPreferences();
    if (mounted) setState(() => _isDataLoading = false);
  }

  Future<void> _fetchSettings() async {
    try {
      final res = await Supabase.instance.client
          .from('app_settings')
          .select()
          .limit(1)
          .maybeSingle();
      if (res != null) {
        globalWebsiteUrl = res['website_url'] ?? globalWebsiteUrl;
        globalTelegramLink = res['telegram_url'] ?? globalTelegramLink;
        globalTelegramGroupLink =
            res['telegram_group_url'] ?? globalTelegramGroupLink;
        globalWhatsappLink = res['whatsapp_url'] ?? globalWhatsappLink;
        globalInstagramLink = res['instagram_url'] ?? globalInstagramLink;
        globalYoutubeLink = res['youtube_url'] ?? globalYoutubeLink;
        globalPrivacyPolicy = res['privacy_policy'] ?? globalPrivacyPolicy;
        globalTermsConditions = res['terms_conditions'] ?? globalTermsConditions;
        globalPaymentQrUrl = res['payment_qr_url'] ?? globalPaymentQrUrl;
        globalUpiId = res['upi_id'] ?? globalUpiId;
        globalSupportEmail = res['support_email'] ?? globalSupportEmail;

        if (res['block_screenshots'] != null) {
          globalBlockScreenshots = res['block_screenshots'] == true;
          if (globalBlockScreenshots) {
            await ScreenProtector.preventScreenshotOn();
          } else {
            await ScreenProtector.preventScreenshotOff();
          }
        }
      }
    } catch (e) {}
  }

  Future<void> _fetchDatabaseCatalog() async {
    try {
      var animeResponse;
      bool hasEpDate = true;
      try {
        animeResponse = await Supabase.instance.client.from('anime_list').select(
            '''id, title, description, image_url, dub_status, category, sub_category, created_at, anime_seasons (id, season_name, anime_episodes (id, episode_title, image_url, duration, video_url, created_at))''').order(
            'created_at',
            ascending: false);
      } catch (e) {
        hasEpDate = false;
        animeResponse = await Supabase.instance.client.from('anime_list').select(
            '''id, title, description, image_url, dub_status, category, sub_category, created_at, anime_seasons (id, season_name, anime_episodes (id, episode_title, image_url, duration, video_url))''').order(
            'created_at',
            ascending: false);
      }

      List<Anime> fetchedAnimeList = [];
      for (var item in animeResponse) {
        DateTime animeDate =
            DateTime.now().subtract(const Duration(days: 30));
        if (item['created_at'] != null) {
          animeDate =
              DateTime.tryParse(item['created_at'].toString()) ?? animeDate;
        }

        List<Season> parsedSeasons = [];
        var seasonsData = item['anime_seasons'] as List<dynamic>? ?? [];
        seasonsData.sort((a, b) {
          int idA = int.tryParse(a['id'].toString()) ?? 0;
          int idB = int.tryParse(b['id'].toString()) ?? 0;
          return idA.compareTo(idB);
        });

        for (var s in seasonsData) {
          List<Episode> parsedEps = [];
          var epData = s['anime_episodes'] as List<dynamic>? ?? [];
          for (var e in epData) {
            DateTime epDate = animeDate;
            if (hasEpDate && e['created_at'] != null) {
              epDate =
                  DateTime.tryParse(e['created_at'].toString()) ?? animeDate;
            }
            parsedEps.add(Episode(
              id: e['id'].toString(),
              title: e['episode_title']?.toString() ?? "Episode",
              image: e['image_url']?.toString() ?? item['image_url'],
              duration: e['duration']?.toString() ?? "24m",
              videoUrl: e['video_url']?.toString() ?? "",
              createdAt: epDate,
            ));
          }
          parsedEps.sort((a, b) {
            int dateCmp = a.createdAt.compareTo(b.createdAt);
            if (dateCmp != 0 && hasEpDate) return dateCmp;
            int idA = int.tryParse(a.id) ?? 0;
            int idB = int.tryParse(b.id) ?? 0;
            return idA.compareTo(idB);
          });
          parsedSeasons.add(Season(
              id: s['id'].toString(),
              name: s['season_name'].toString(),
              episodes: parsedEps));
        }

        fetchedAnimeList.add(Anime(
          id: item['id'].toString(),
          title: item['title']?.toString() ?? "Unknown",
          description: item['description']?.toString() ?? "",
          image: item['image_url']?.toString() ?? "",
          genre: item['category']?.toString() ?? "Action",
          rating: "All Ages",
          dubStatus: item['dub_status']?.toString() ?? "DUB",
          status: item['status']?.toString() ?? "Completed",
          category: item['category']?.toString() ?? "",
          subCategory: item['sub_category']?.toString() ?? "",
          seasonsList: parsedSeasons,
          createdAt: animeDate,
        ));
      }
      animeListNotifier.value = fetchedAnimeList;

      final heroResponse = await Supabase.instance.client
          .from('hero_slider')
          .select()
          .order('created_at', ascending: false);
      heroSliderNotifier.value =
          List>.from(heroResponse);
    } catch (e) {}
  }

  Future<void> _fetchUserPreferences() async {
    try {
      final response = await Supabase.instance.client
          .from('user_preferences')
          .select('continue_watching, saved_anime')
          .eq('id', currentUserId)
          .maybeSingle();
      if (response != null) {
        if (response['continue_watching'] != null) {
          final List<dynamic> cwData = response['continue_watching'];
          continueWatchingNotifier.value = cwData
              .map((data) => CWItem.fromJson(data, animeListNotifier.value))
              .toList();
        }
        if (response['saved_anime'] != null) {
          final List<dynamic> savedData = response['saved_anime'];
          final List<SavedEpisode> fetchedList = [];
          for (var data in savedData) {
            try {
              final animeMatch = animeListNotifier.value
                  .firstWhere((anime) => anime.title == data['animeTitle']);
              fetchedList.add(SavedEpisode(
                  anime: animeMatch,
                  seasonIndex: data['seasonIndex'] ?? 0,
                  episodeIndex: data['episodeIndex'] ?? 0));
            } catch (e) {}
          }
          myListNotifier.value = fetchedList;
        }
      }
    } catch (e) {}
  }

  void _goToSearch() => setState(() => _index = 1);
  void _goToHistory() => setState(() => _index = 2);

  void _onNavTapped(int i) {
    if (_index == 3 && i != 3 && _profileScrollController.hasClients) {
      _profileScrollController.jumpTo(0.0);
    }
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      HomeScreen(
          onSearchTap: _goToSearch,
          onHistoryTap: _goToHistory,
          isDataLoading: _isDataLoading),
      const BrowseScreen(),
      const HistoryScreen(),
      ProfileScreen(scrollController: _profileScrollController),
    ];

    return Scaffold(
      backgroundColor: backgroundLight,
      extendBody: true,
      body: FadeIndexedStack(index: _index, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: backgroundCards,
          border: const Border(top: BorderSide(color: borderLight, width: 1)),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF1A1230).withOpacity(0.06),
                blurRadius: 16,
                offset: const Offset(0, -4))
          ],
        ),
        child: BottomNavigationBar(
          backgroundColor: backgroundCards,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: animeMxPurple,
          unselectedItemColor: textSecondary,
          selectedLabelStyle:
              const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
          unselectedLabelStyle:
              const TextStyle(fontWeight: FontWeight.w500, fontSize: 10),
          currentIndex: _index,
          onTap: _onNavTapped,
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.home_rounded), label: "Home"),
            BottomNavigationBarItem(
                icon: Icon(Icons.search_rounded), label: "Search"),
            BottomNavigationBarItem(
                icon: Icon(Icons.history_rounded), label: "History"),
            BottomNavigationBarItem(
                icon: Icon(Icons.person_rounded), label: "Account"),
          ],
        ),
      ),
    );
  }
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// HISTORY SCREEN (LIGHT MODE)
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: backgroundLight,
      appBar: AppBar(
        backgroundColor: backgroundLight,
        elevation: 0,
        title: const Text("Watch History",
            style: TextStyle(
                color: textPrimary,
                fontWeight: FontWeight.w900,
                fontSize: 22)),
        bottom: appbarBottomLine(),
      ),
      body: ValueListenableBuilder<List<CWItem>>(
        valueListenable: continueWatchingNotifier,
        builder: (context, cwList, child) {
          if (cwList.isEmpty) {
            return const Center(
              child: Text("No watch history yet.",
                  style: TextStyle(color: textSecondary, fontSize: 15)),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: cwList.length,
            itemBuilder: (context, index) {
              final item = cwList[index];
              double progress = item.totalDuration.inSeconds > 0
                  ? (item.position.inSeconds / item.totalDuration.inSeconds)
                      .clamp(0.0, 1.0)
                  : 0.0;
              String img = item.anime.image;
              try {
                final epImg = item.anime.seasonsList[item.seasonIndex]
                    .episodes[item.episodeIndex].image;
                if (epImg.isNotEmpty) img = epImg;
              } catch (e) {}

              return BouncingCard(
                onTap: () => Navigator.push(
                    context,
                    SmoothPageRoute(
                        page: VideoPlayerPage(
                            anime: item.anime,
                            seasonIndex: item.seasonIndex,
                            episodeIndex: item.episodeIndex,
                            startPosition: item.position))),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: luxuryCardDecoration(radius: 16),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 112,
                          height: 68,
                          child: Image.network(img,
                              fit: BoxFit.cover,
                              errorBuilder: (c, e, s) => Container(
                                  color: animeMxPurpleSoft,
                                  child: const Icon(Icons.play_arrow,
                                      color: animeMxPurple))),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.anime.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14)),
                            const SizedBox(height: 3),
                            Text("Episode ${item.episodeIndex + 1}",
                                style: const TextStyle(
                                    color: textSecondary, fontSize: 12)),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 5,
                                backgroundColor: animeMxPurpleSoft,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                    animeMxPurple),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// HERO SLIDER (LIGHT MODE)
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
class SimpleHeroSlider extends StatefulWidget {
  final List> heroList;
  const SimpleHeroSlider({super.key, required this.heroList});

  @override
  State<SimpleHeroSlider> createState() => _SimpleHeroSliderState();
}

class _SimpleHeroSliderState extends State<SimpleHeroSlider> {
  late PageController _pageController;
  Timer? _timer;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.heroList.length <= 1) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_pageController.hasClients) {
        int nextPage =
            (_pageController.page!.toInt() + 1) % widget.heroList.length;
        _pageController.animateToPage(nextPage,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _handleWatchNow(Anime linkedAnime) {
    int sIdx = getFirstValidSeason(linkedAnime);
    Navigator.push(
        context,
        SmoothPageRoute(
            page: VideoPlayerPage(
                anime: linkedAnime, seasonIndex: sIdx, episodeIndex: 0)));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.heroList.isEmpty) return const SizedBox.shrink();

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Listener(
        onPointerDown: (_) => _timer?.cancel(),
        onPointerUp: (_) => _startTimer(),
        child: PageView.builder(
          controller: _pageController,
          onPageChanged: (idx) => setState(() => _currentIndex = idx),
          itemCount: widget.heroList.length,
          itemBuilder: (context, index) {
            final hero = widget.heroList[index];
            final bool isCustom = hero['is_custom'] ?? false;

            Anime? linkedAnime;
            if (!isCustom && hero['anime_id'] != null) {
              try {
                linkedAnime = animeListNotifier.value
                    .firstWhere((a) => a.id == hero['anime_id'].toString());
              } catch (e) {}
            }
            bool hasWatchNow = !isCustom && linkedAnime != null;

            return BouncingCard(
              onTap: () {
                if (hasWatchNow && linkedAnime != null) {
                  _handleWatchNow(linkedAnime);
                }
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: luxuryCardDecoration(radius: 20, goldBorder: true),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(19),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        hero['image_url'],
                        fit: BoxFit.cover,
                        alignment: Alignment.centerRight,
                        gaplessPlayback: true,
                        errorBuilder: (c, e, s) => const Icon(
                            Icons.broken_image,
                            color: textSecondary),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withOpacity(0.55),
                              Colors.transparent
                            ],
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                          ),
                        ),
                      ),
                      if (hasWatchNow)
                        Positioned(
                          left: 14,
                          bottom: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: animeMxPurple,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.play_arrow_rounded,
                                    color: Colors.white, size: 16),
                                SizedBox(width: 4),
                                Text("Watch Now",
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                      Positioned(
                        bottom: 14,
                        right: 14,
                        child: Row(
                          children: List.generate(widget.heroList.length, (idx) {
                            bool active = _currentIndex == idx;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              height: 6,
                              width: active ? 18 : 6,
                              decoration: BoxDecoration(
                                color: active ? goldenColor : Colors.white70,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final VoidCallback onSearchTap;
  final VoidCallback onHistoryTap;
  final bool isDataLoading;
  const HomeScreen(
      {super.key,
      required this.onSearchTap,
      required this.onHistoryTap,
      required this.isDataLoading});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  bool _trialPopupShown = false;
  @override
  bool get wantKeepAlive => true;

  Future<void> _checkAndShowFreeTrial() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      bool hasSeen = prefs.getBool('free_trial_shown_$currentUserId') ?? false;
      if (!hasSeen && globalCurrentPlan.toLowerCase() == "free") {
        await prefs.setBool('free_trial_shown_$currentUserId', true);
        if (!mounted) return;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => Dialog(
            backgroundColor: backgroundCards,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(color: goldenColor.withOpacity(0.5))),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                        color: animeMxPurpleSoft, shape: BoxShape.circle),
                    child: const Icon(Icons.card_giftcard,
                        color: goldenColor, size: 38),
                  ),
                  const SizedBox(height: 18),
                  const Text("Free Trial Unlocked!",
                      style: TextStyle(
                          color: textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  const Text(
                      "Welcome to Zynox TV! Enjoy 3 Minutes of FREE streaming daily to test our premium quality.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: textSecondary, fontSize: 14, height: 1.5)),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: animeMxPurple,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text("Start Watching",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.push(context,
                          SmoothPageRoute(page: const SubscriptionPage()));
                    },
                    child: const Text("View Premium Plans",
                        style: TextStyle(
                            color: animeMxPurple,
                            fontWeight: FontWeight.bold,
                            fontSize: 13)),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    } catch (e) {}
  }

  void _showNotifications(
      BuildContext context, List<LatestEpisodeItem> recentEps) {
    showModalBottomSheet(
      context: context,
      backgroundColor: backgroundCards,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Notifications",
                      style: TextStyle(
                          color: textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: const Icon(Icons.close, color: textSecondary)),
                ],
              ),
            ),
            const Divider(color: borderLight, height: 1),
            Expanded(
              child: recentEps.isEmpty
                  ? const Center(
                      child: Text("No new notifications",
                          style: TextStyle(color: textSecondary)))
                  : ListView.builder(
                      itemCount:
                          recentEps.length > 10 ? 10 : recentEps.length,
                      itemBuilder: (ctx, i) {
                        final item = recentEps[i];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 8),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              item.episode.image.isNotEmpty
                                  ? item.episode.image
                                  : item.anime.image,
                              width: 90,
                              height: 52,
                              fit: BoxFit.cover,
                            ),
                          ),
                          title: Text("New Episode: ${item.anime.title}",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold)),
                          subtitle: Text(
                              "Episode ${item.episodeIndex + 1} is now available!",
                              style: const TextStyle(
                                  color: animeMxPurple, fontSize: 12)),
                          onTap: () {
                            Navigator.pop(ctx);
                            Navigator.push(
                                context,
                                SmoothPageRoute(
                                    page: VideoPlayerPage(
                                        anime: item.anime,
                                        seasonIndex: item.seasonIndex,
                                        episodeIndex: item.episodeIndex)));
                          },
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );

    SharedPreferences.getInstance().then((prefs) {
      prefs.setString(
          'last_seen_notification', DateTime.now().toIso8601String());
      if (mounted) {
        setState(() => globalLastSeenNotification = DateTime.now());
      }
    });
  }

  Widget _buildContinueWatchingSection(
      BuildContext context, String title, List<CWItem> cwList) {
    if (cwList.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: textPrimary)),
              GestureDetector(
                onTap: widget.onHistoryTap,
                child: const Text("See All",
                    style: TextStyle(
                        color: animeMxPurple,
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 156,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            itemCount: cwList.length,
            itemBuilder: (context, index) {
              final item = cwList[index];
              double progress = item.totalDuration.inSeconds > 0
                  ? (item.position.inSeconds / item.totalDuration.inSeconds)
                      .clamp(0.0, 1.0)
                  : 0.0;
              String cwImage = item.anime.image;
              try {
                String epImg = item.anime.seasonsList[item.seasonIndex]
                    .episodes[item.episodeIndex].image;
                if (epImg.isNotEmpty) cwImage = epImg;
              } catch (e) {}

              return BouncingCard(
                onTap: () => Navigator.push(
                    context,
                    SmoothPageRoute(
                        page: VideoPlayerPage(
                            anime: item.anime,
                            seasonIndex: item.seasonIndex,
                            episodeIndex: item.episodeIndex,
                            startPosition: item.position))),
                child: Container(
                  width: 184,
                  margin: const EdgeInsets.only(right: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Container(
                          decoration: luxuryCardDecoration(radius: 12),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(11),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.network(cwImage, fit: BoxFit.cover),
                                Center(
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.9),
                                        shape: BoxShape.circle),
                                    child: const Icon(Icons.play_arrow_rounded,
                                        color: animeMxPurple, size: 22),
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    backgroundColor: Colors.black26,
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                            animeMxPurple),
                                    minHeight: 4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(item.anime.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 13)),
                      Text("Episode ${item.episodeIndex + 1}",
                          style: const TextStyle(
                              color: textSecondary, fontSize: 11)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (!widget.isDataLoading && !_trialPopupShown) {
      _trialPopupShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndShowFreeTrial());
    }

    int newNotificationCount = 0;
    List<LatestEpisodeItem> latestList = [];
    for (var anime in animeListNotifier.value) {
      for (int s = 0; s < anime.seasonsList.length; s++) {
        for (int e = 0; e < anime.seasonsList[s].episodes.length; e++) {
          final epItem = LatestEpisodeItem(
              anime: anime,
              seasonIndex: s,
              episodeIndex: e,
              episode: anime.seasonsList[s].episodes[e]);
          latestList.add(epItem);
          if (DateTime.now().difference(epItem.episode.createdAt).inDays <=
                  14 &&
              epItem.episode.createdAt.isAfter(globalLastSeenNotification)) {
            newNotificationCount++;
          }
        }
      }
    }
    latestList
        .sort((a, b) => b.episode.createdAt.compareTo(a.episode.createdAt));

    return Scaffold(
      backgroundColor: backgroundLight,
      appBar: AppBar(
        backgroundColor: backgroundLight,
        elevation: 0,
        bottom: appbarBottomLine(),
        title: RichText(
            text: const TextSpan(children: [
          TextSpan(
              text: "Zynox ",
              style: TextStyle(
                  color: textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w900)),
          TextSpan(
              text: "TV",
              style: TextStyle(
                  color: animeMxPurple,
                  fontSize: 22,
                  fontWeight: FontWeight.w900)),
        ])),
        actions: [
          IconButton(
            icon: newNotificationCount > 0
                ? Badge(
                    label: Text(
                        newNotificationCount > 9
                            ? '9+'
                            : newNotificationCount.toString(),
                        style:
                            const TextStyle(color: Colors.white, fontSize: 10)),
                    backgroundColor: const Color(0xFFDC2626),
                    child: const Icon(Icons.notifications_none,
                        color: textPrimary, size: 24),
                  )
                : const Icon(Icons.notifications_none,
                    color: textPrimary, size: 24),
            onPressed: () => _showNotifications(context, latestList),
          ),
          IconButton(
              icon: const Icon(Icons.search_rounded,
                  color: textPrimary, size: 24),
              onPressed: widget.onSearchTap),
        ],
      ),
      body: widget.isDataLoading
          ? const Center(
              child: CircularProgressIndicator(color: animeMxPurple))
          : SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ValueListenableBuilder<List>>(
                    valueListenable: heroSliderNotifier,
                    builder: (context, heroList, child) =>
                        SimpleHeroSlider(heroList: heroList),
                  ),
                  ValueListenableBuilder<List<Anime>>(
                    valueListenable: animeListNotifier,
                    builder: (context, allAnime, child) {
                      if (allAnime.isEmpty) {
                        return const Center(
                            child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Text("No Content found in Database",
                                    style: TextStyle(color: textSecondary))));
                      }

                      final trendingList = allAnime
                          .where((a) => a.category
                              .trim()
                              .toLowerCase()
                              .contains("trending"))
                          .toList();

                      List<Anime> popularList = allAnime.where((a) {
                        int v = globalAnimeViewsNotifier.value[a.title] ?? 0;
                        return v >= 50;
                      }).toList();
                      popularList.sort((a, b) =>
                          (globalAnimeViewsNotifier.value[b.title] ?? 0)
                              .compareTo(
                                  globalAnimeViewsNotifier.value[a.title] ??
                                      0));

                      if (latestList.length > 20) {
                        latestList = latestList.sublist(0, 20);
                      }

                      Set<String> uniqueCategories = {};
                      for (var a in allAnime) {
                        String cat = a.category.trim();
                        if (cat.isNotEmpty &&
                            !cat.toLowerCase().contains("trending")) {
                          uniqueCategories.add(cat);
                        }
                      }

                      return Column(
                        children: [
                          const SizedBox(height: 10),
                          if (trendingList.isNotEmpty)
                            _buildPortraitSection(context, "Trending Now", null,
                                null, trendingList),
                          ValueListenableBuilder<List<CWItem>>(
                            valueListenable: continueWatchingNotifier,
                            builder: (context, cwList, child) =>
                                _buildContinueWatchingSection(
                                    context, "Continue Watching", cwList),
                          ),
                          if (popularList.isNotEmpty)
                            _buildPortraitSection(
                                context,
                                "Popular Anime",
                                Icons.local_fire_department,
                                const Color(0xFFEA580C),
                                popularList),
                          if (latestList.isNotEmpty)
                            _buildLatestEpisodesSection(context,
                                "Latest Episodes", animeMxPurple, latestList),
                          ...uniqueCategories.map((categoryName) {
                            final categoryAnimes = allAnime
                                .where((a) => a.category.trim() == categoryName)
                                .toList();
                            if (categoryAnimes.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return _buildPortraitSection(
                                context, categoryName, null, null, categoryAnimes);
                          }),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildLatestEpisodesSection(BuildContext context, String title,
      Color primColor, List<LatestEpisodeItem> latestList) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: textPrimary)),
              GestureDetector(
                onTap: () => Navigator.push(
                    context,
                    SmoothPageRoute(
                        page: LatestEpisodesSeeAllPage(latestList: latestList))),
                child: Text("See All",
                    style: TextStyle(
                        color: primColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 170,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            itemCount: latestList.length,
            itemBuilder: (context, index) =>
                ThumbnailLatestCard(item: latestList[index]),
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _buildPortraitSection(BuildContext context, String title, IconData? icon,
      Color? iconColor, List<Anime> list) {
    if (list.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: textPrimary)),
                if (icon != null) ...[
                  const SizedBox(width: 6),
                  Icon(icon, color: iconColor, size: 20),
                ],
              ]),
              GestureDetector(
                onTap: () => Navigator.push(
                    context,
                    SmoothPageRoute(
                        page: SeeAllCategoryPage(
                            title: title, animeList: list))),
                child: const Text("See All",
                    style: TextStyle(
                        color: animeMxPurple,
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 262,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            itemCount: list.length,
            itemBuilder: (context, index) {
              Anime anime = list[index];
              String epCount = "EP ${getTotalEpisodes(anime)}";
              String tagLang = formatDubStatus(anime.dubStatus);
              String views = formatViewsCount(
                  globalAnimeViewsNotifier.value[anime.title] ?? 0);
              String seasonText = anime.category.toLowerCase().contains("movie")
                  ? "MOVIE"
                  : getSeasonText(anime);

              return BouncingCard(
                onTap: () {
                  int sIdx = getFirstValidSeason(anime);
                  Navigator.push(
                      context,
                      SmoothPageRoute(
                          page: VideoPlayerPage(
                              anime: anime,
                              seasonIndex: sIdx,
                              episodeIndex: 0)));
                },
                child: Container(
                  width: 142,
                  margin: const EdgeInsets.only(right: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AspectRatio(
                        aspectRatio: 2 / 3,
                        child: Container(
                          decoration: luxuryCardDecoration(radius: 14),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(13),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.network(anime.image,
                                    fit: BoxFit.cover, gaplessPlayback: true),
                                Positioned(
                                  top: 6,
                                  left: 6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                        color: getDubColor(tagLang),
                                        borderRadius: BorderRadius.circular(6)),
                                    child: Text(tagLang,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 8,
                                            fontWeight: FontWeight.w900)),
                                  ),
                                ),
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 3),
                                    decoration: BoxDecoration(
                                        color: animeMxPurple,
                                        borderRadius: BorderRadius.circular(6)),
                                    child: Text(epCount,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w900)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(anime.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 13)),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Text(seasonText,
                              style: const TextStyle(
                                  color: textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold)),
                          const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: Icon(Icons.circle,
                                  color: borderLight, size: 4)),
                          const Icon(Icons.local_fire_department_rounded,
                              color: Color(0xFFEA580C), size: 12),
                          const SizedBox(width: 3),
                          Text(views,
                              style: const TextStyle(
                                  color: textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class ThumbnailLatestCard extends StatelessWidget {
  final LatestEpisodeItem item;
  const ThumbnailLatestCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    int latestEpNum = item.episodeIndex + 1;
    String displayImage =
        item.episode.image.isNotEmpty ? item.episode.image : item.anime.image;
    String displayTitle =
        (item.episode.title.isNotEmpty && item.episode.title != "Episode")
            ? item.episode.title
            : item.anime.title;
    String displayDuration =
        item.episode.duration.isNotEmpty ? item.episode.duration : "24:00";

    return BouncingCard(
      onTap: () => Navigator.push(
          context,
          SmoothPageRoute(
              page: VideoPlayerPage(
                  anime: item.anime,
                  seasonIndex: item.seasonIndex,
                  episodeIndex: item.episodeIndex))),
      child: Container(
        width: 164,
        margin: const EdgeInsets.only(right: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                decoration: luxuryCardDecoration(radius: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(displayImage,
                          fit: BoxFit.cover, gaplessPlayback: true),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.9),
                              shape: BoxShape.circle),
                          child: const Icon(Icons.play_arrow_rounded,
                              color: animeMxPurple, size: 22),
                        ),
                      ),
                      Positioned(
                        bottom: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                              color: Colors.black87,
                              borderRadius: BorderRadius.circular(4)),
                          child: Text(displayDuration,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                              color: animeMxPurple,
                              borderRadius: BorderRadius.circular(4)),
                          child: Text("EP $latestEpNum",
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13)),
            Text(item.anime.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

class LatestEpisodesSeeAllPage extends StatelessWidget {
  final List<LatestEpisodeItem> latestList;
  const LatestEpisodesSeeAllPage({super.key, required this.latestList});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      appBar: AppBar(
          title: const Text("Latest Episodes",
              style: TextStyle(
                  color: textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 20)),
          backgroundColor: backgroundLight,
          elevation: 0,
          bottom: appbarBottomLine()),
      body: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        itemCount: latestList.length,
        itemBuilder: (context, index) {
          final item = latestList[index];
          String epImage = item.episode.image.isNotEmpty
              ? item.episode.image
              : item.anime.image;
          String displayTitle =
              (item.episode.title.isNotEmpty && item.episode.title != "Episode")
                  ? item.episode.title
                  : item.anime.title;

          return BouncingCard(
            onTap: () => Navigator.push(
                context,
                SmoothPageRoute(
                    page: VideoPlayerPage(
                        anime: item.anime,
                        seasonIndex: item.seasonIndex,
                        episodeIndex: item.episodeIndex))),
            child: Container(
              margin: const EdgeInsets.only(bottom: 14),
              height: 106,
              decoration: luxuryCardDecoration(radius: 16),
              child: Row(
                children: [
                  SizedBox(
                    width: 152,
                    height: double.infinity,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.horizontal(
                          left: Radius.circular(16)),
                      child: Image.network(epImage, fit: BoxFit.cover),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(displayTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(item.anime.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: animeMxPurple,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Text("Episode ${item.episodeIndex + 1}",
                              style: const TextStyle(
                                  color: textSecondary, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class SearchListCard extends StatelessWidget {
  final Anime anime;
  const SearchListCard({super.key, required this.anime});

  @override
  Widget build(BuildContext context) {
    int totalEp = getTotalEpisodes(anime);
    int totalSeasons = anime.seasonsList.length;
    String tagLang = formatDubStatus(anime.dubStatus);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: luxuryCardDecoration(radius: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 98,
              height: 144,
              child: Image.network(anime.image,
                  fit: BoxFit.cover, gaplessPlayback: true),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(anime.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                      color: animeMxPurpleSoft,
                      borderRadius: BorderRadius.circular(6)),
                  child: const Text("SHOW",
                      style: TextStyle(
                          color: animeMxPurple,
                          fontSize: 10,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 6),
                Text(
                    "$tagLang • ${anime.genre.split(',').first} • ${anime.createdAt.year}",
                    style: const TextStyle(color: textSecondary, fontSize: 12)),
                Text("$totalSeasons seasons • $totalEp episodes",
                    style: const TextStyle(color: textSecondary, fontSize: 12)),
                const SizedBox(height: 6),
                Text(anime.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: textSecondary, fontSize: 12, height: 1.3)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: anime.seasonsList.asMap().entries.map((entry) {
                    int sIdx = entry.key;
                    Season s = entry.value;
                    return GestureDetector(
                      onTap: () => Navigator.push(
                          context,
                          SmoothPageRoute(
                              page: VideoPlayerPage(
                                  anime: anime,
                                  seasonIndex: sIdx,
                                  episodeIndex: 0))),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                            color: animeMxPurple,
                            borderRadius: BorderRadius.circular(10)),
                        child: Text(
                            s.name.isEmpty ? "Season ${sIdx + 1}" : s.name,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12)),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});
  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchController = TextEditingController();
  List<Anime> _searchResults = [];
  List<String> _keywordSuggestions = [];
  bool _isLoadingSearches = true;
  bool _isSearching = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _fetchRecentSearches();
  }

  Future<void> _fetchRecentSearches() async {
    try {
      final response = await Supabase.instance.client
          .from('user_preferences')
          .select('recent_searches')
          .eq('id', currentUserId)
          .maybeSingle();
      if (response != null && response['recent_searches'] != null) {
        setState(() {
          var data = response['recent_searches'];
          if (data is String) {
            globalRecentSearches = List<String>.from(jsonDecode(data));
          } else if (data is List) {
            globalRecentSearches = List<String>.from(data);
          } else {
            globalRecentSearches = [];
          }
          _isLoadingSearches = false;
        });
      } else {
        setState(() => _isLoadingSearches = false);
      }
    } catch (e) {
      setState(() => _isLoadingSearches = false);
    }
  }

  Future<void> _updateRecentSearchesInDb(String query) async {
    final newSearches = [...globalRecentSearches];
    if (newSearches.length > 5) newSearches.removeLast();
    if (!newSearches.contains(query)) newSearches.insert(0, query);
    try {
      await Supabase.instance.client.from('user_preferences').update(
          {'recent_searches': jsonEncode(newSearches)}).eq('id', currentUserId);
    } catch (e) {}
  }

  Future<void> _clearAllRecentSearches() async {
    setState(() => globalRecentSearches.clear());
    try {
      await Supabase.instance.client
          .from('user_preferences')
          .update({'recent_searches': '[]'}).eq('id', currentUserId);
    } catch (e) {}
  }

  void _onSearchChanged(String query) {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _keywordSuggestions = [];
        _isSearching = false;
      });
      return;
    }
    setState(() => _isSearching = true);
    List<String> suggestions = [];
    final matchedAnimes = animeListNotifier.value
        .where((a) =>
            a.title.toLowerCase().contains(query.toLowerCase()) ||
            a.genre.toLowerCase().contains(query.toLowerCase()))
        .toList();

    for (var a in matchedAnimes.take(4)) {
      suggestions.add(a.title);
      for (var s in a.seasonsList) {
        String sName = s.name.isNotEmpty
            ? s.name
            : "Season ${a.seasonsList.indexOf(s) + 1}";
        suggestions.add("${a.title} $sName");
      }
    }
    setState(() {
      _keywordSuggestions = suggestions.toSet().toList().take(6).toList();
      _isSearching = false;
    });
  }

  void _performSearch(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _keywordSuggestions = [];
        _isSearching = false;
      });
    } else {
      setState(() {
        _isSearching = true;
        _keywordSuggestions = [];
      });
      await Future.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;
      setState(() {
        _searchResults = animeListNotifier.value.where((anime) {
          String s = query.toLowerCase();
          String t = anime.title.toLowerCase();
          return t.contains(s) ||
              s.contains(t) ||
              anime.genre.toLowerCase().contains(s) ||
              anime.category.toLowerCase().contains(s);
        }).toList();
        _isSearching = false;
      });
    }
  }

  void _setSearchQuery(String query) {
    _searchController.text = query;
    FocusScope.of(context).unfocus();
    _performSearch(query);
    if (query.isNotEmpty) _updateRecentSearchesInDb(query);
  }

  void _submitSearch(String query) {
    FocusScope.of(context).unfocus();
    if (query.trim().isNotEmpty &&
        !globalRecentSearches.contains(query.trim())) {
      setState(() => globalRecentSearches.insert(0, query.trim()));
      _updateRecentSearchesInDb(query.trim());
    }
    _performSearch(query);
  }

  void _removeRecentSearch(int index) {
    setState(() => globalRecentSearches.removeAt(index));
    _updateRecentSearchesInDb(globalRecentSearches.join(','));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: backgroundLight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Search",
                  style: TextStyle(
                      color: textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              Container(
                decoration: luxuryCardDecoration(radius: 16),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  onSubmitted: _submitSearch,
                  style: const TextStyle(color: textPrimary, fontSize: 15),
                  decoration: InputDecoration(
                    hintText: "Search anime, movies, episodes...",
                    hintStyle:
                        const TextStyle(color: textSecondary, fontSize: 14),
                    prefixIcon:
                        const Icon(Icons.search_rounded, color: textSecondary),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.cancel_rounded,
                                color: textSecondary),
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged("");
                            })
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              if (_searchController.text.isNotEmpty) ...[
                if (_keywordSuggestions.isNotEmpty && _searchResults.isEmpty)
                  Column(
                    children: _keywordSuggestions
                        .map((k) => ListTile(
                              leading: const Icon(Icons.search,
                                  color: textSecondary, size: 20),
                              title: Text(k,
                                  style: const TextStyle(
                                      color: textPrimary, fontSize: 14)),
                              onTap: () => _setSearchQuery(k),
                            ))
                        .toList(),
                  )
                else if (_isSearching)
                  const Padding(
                      padding: EdgeInsets.only(top: 40),
                      child: Center(
                          child: CircularProgressIndicator(
                              color: animeMxPurple)))
                else if (_searchResults.isEmpty)
                  const Center(
                      child: Padding(
                          padding: EdgeInsets.only(top: 24),
                          child: Text("No content found.",
                              style: TextStyle(
                                  color: textSecondary, fontSize: 15))))
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _searchResults.length,
                    itemBuilder: (context, index) =>
                        SearchListCard(anime: _searchResults[index]),
                  ),
              ] else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Recent Searches",
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: textPrimary)),
                    if (globalRecentSearches.isNotEmpty)
                      GestureDetector(
                        onTap: () async {
                          bool? confirm = await showCustomDeleteDialog(
                              context, "Clear all search history?", "Remove");
                          if (confirm == true) _clearAllRecentSearches();
                        },
                        child: const Text("Clear All",
                            style: TextStyle(
                                color: animeMxPurple,
                                fontSize: 13,
                                fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _isLoadingSearches
                    ? const Center(
                        child: CircularProgressIndicator(color: animeMxPurple))
                    : globalRecentSearches.isEmpty
                        ? const Text("No recent searches.",
                            style: TextStyle(
                                color: textSecondary, fontSize: 14))
                        : ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: globalRecentSearches.length,
                            itemBuilder: (context, index) => _buildRecentItem(
                                globalRecentSearches[index], index),
                          ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentItem(String title, int index) {
    return GestureDetector(
      onTap: () => _setSearchQuery(title),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: luxuryCardDecoration(radius: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
                child: Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: textPrimary))),
            Row(children: [
              GestureDetector(
                  onTap: () => _removeRecentSearch(index),
                  child: const Icon(Icons.close,
                      size: 18, color: textSecondary)),
              const SizedBox(width: 12),
              const Icon(Icons.arrow_forward_ios,
                  size: 14, color: textSecondary),
            ]),
          ],
        ),
      ),
    );
  }
}

class ExploreAnimeCard extends StatelessWidget {
  final Anime anime;
  const ExploreAnimeCard({super.key, required this.anime});

  @override
  Widget build(BuildContext context) {
    int totalEp = getTotalEpisodes(anime);
    String seasonText = getSeasonText(anime);
    String views =
        formatViewsCount(globalAnimeViewsNotifier.value[anime.title] ?? 0);
    String tagLang = formatDubStatus(anime.dubStatus);

    return BouncingCard(
      onTap: () {
        int sIdx = getFirstValidSeason(anime);
        Navigator.push(
            context,
            SmoothPageRoute(
                page: VideoPlayerPage(
                    anime: anime, seasonIndex: sIdx, episodeIndex: 0)));
      },
      child: Container(
        decoration: luxuryCardDecoration(radius: 14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(anime.image,
                  fit: BoxFit.cover, gaplessPlayback: true),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withOpacity(0.85),
                      Colors.transparent
                    ],
                    begin: Alignment.bottomCenter,
                    end: Alignment.center,
                  ),
                ),
              ),
              Positioned(
                top: 6,
                left: 6,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                      color: getDubColor(tagLang),
                      borderRadius: BorderRadius.circular(5)),
                  child: Text(tagLang,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.w900)),
                ),
              ),
              Positioned(
                bottom: 8,
                left: 8,
                right: 8,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(anime.title.toUpperCase(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("$seasonText | Ep $totalEp",
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold)),
                        Row(children: [
                          const Icon(Icons.local_fire_department_rounded,
                              color: goldenColor, size: 10),
                          const SizedBox(width: 2),
                          Text(views,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold)),
                        ]),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MyListScreen extends StatefulWidget {
  const MyListScreen({super.key});
  @override
  State<MyListScreen> createState() => _MyListScreenState();
}

class _MyListScreenState extends State<MyListScreen> {
  bool _isLoadingSavedAnime = true;
  @override
  void initState() {
    super.initState();
    _fetchSavedAnime();
  }

  Future<void> _fetchSavedAnime() async {
    try {
      final response = await Supabase.instance.client
          .from('user_preferences')
          .select('saved_anime')
          .eq('id', currentUserId)
          .maybeSingle();
      if (response != null && response['saved_anime'] != null) {
        final List<dynamic> savedData = response['saved_anime'];
        final List<SavedEpisode> fetchedList = [];
        for (var data in savedData) {
          try {
            final animeMatch = animeListNotifier.value
                .firstWhere((anime) => anime.title == data['animeTitle']);
            fetchedList.add(SavedEpisode(
                anime: animeMatch,
                seasonIndex: data['seasonIndex'] ?? 0,
                episodeIndex: data['episodeIndex'] ?? 0));
          } catch (e) {}
        }
        setState(() {
          myListNotifier.value = fetchedList;
          _isLoadingSavedAnime = false;
        });
      } else {
        setState(() => _isLoadingSavedAnime = false);
      }
    } catch (e) {
      setState(() => _isLoadingSavedAnime = false);
    }
  }

  void _removeSavedAnime(SavedEpisode episode) {
    final list = List<SavedEpisode>.from(myListNotifier.value);
    list.removeWhere((item) => item.anime.id == episode.anime.id);
    myListNotifier.value = list;
    MyListService().saveMyList(currentUserId, list);
  }

  Future<void> _confirmRemoveSavedAnime(
      BuildContext context, SavedEpisode episode) async {
    bool? confirm =
        await showCustomDeleteDialog(context, "Remove from List?", "Remove");
    if (confirm == true) _removeSavedAnime(episode);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      appBar: AppBar(
        backgroundColor: backgroundLight,
        elevation: 0,
        toolbarHeight: 70,
        bottom: appbarBottomLine(),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("My List",
                style: TextStyle(
                    color: textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 22)),
            Text("Your saved anime, ready anytime.",
                style: TextStyle(color: textSecondary, fontSize: 12)),
          ],
        ),
      ),
      body: _isLoadingSavedAnime
          ? const Center(child: CircularProgressIndicator(color: animeMxPurple))
          : ValueListenableBuilder<List<SavedEpisode>>(
              valueListenable: myListNotifier,
              builder: (context, savedList, child) {
                if (savedList.isEmpty) {
                  return const Center(
                      child: Text("Your watch list is empty.",
                          style:
                              TextStyle(color: textSecondary, fontSize: 16)));
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 100),
                  itemCount: savedList.length,
                  itemBuilder: (context, index) {
                    final anime = savedList[index].anime;
                    String tagLang = formatDubStatus(anime.dubStatus);
                    String seasonText = getSeasonText(anime);

                    return BouncingCard(
                      onTap: () {
                        int sIdx = getFirstValidSeason(anime);
                        Navigator.push(
                            context,
                            SmoothPageRoute(
                                page: VideoPlayerPage(
                                    anime: anime,
                                    seasonIndex: sIdx,
                                    episodeIndex: 0)));
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        height: 118,
                        decoration: luxuryCardDecoration(radius: 16),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.horizontal(
                                  left: Radius.circular(16)),
                              child: SizedBox(
                                width: 84,
                                height: 118,
                                child: Image.network(anime.image,
                                    fit: BoxFit.cover),
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(anime.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: textPrimary,
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 6),
                                    Text("$seasonText • $tagLang",
                                        style: const TextStyle(
                                            color: animeMxPurple,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Color(0xFFDC2626)),
                              onPressed: () => _confirmRemoveSavedAnime(
                                  context, savedList[index]),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final List<String> presetAvatars = [
    "https://api.dicebear.com/7.x/adventurer/png?seed=Felix",
    "https://api.dicebear.com/7.x/adventurer/png?seed=Aneka",
    "https://api.dicebear.com/7.x/adventurer/png?seed=Mimi",
    "https://api.dicebear.com/7.x/adventurer/png?seed=Jack",
    "https://api.dicebear.com/7.x/adventurer/png?seed=Jude",
    "https://api.dicebear.com/7.x/adventurer/png?seed=Lily",
    "https://api.dicebear.com/7.x/bottts/png?seed=Zynox1",
    "https://api.dicebear.com/7.x/bottts/png?seed=Zynox2",
    "https://api.dicebear.com/7.x/bottts/png?seed=Zynox3",
  ];

  Future<void> _pickImage() async {
    try {
      final pickedFile =
          await ImagePicker().pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        setState(() => localProfileImagePath = pickedFile.path);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text("Profile Photo Updated Successfully!"),
              backgroundColor: Colors.green));
        }
        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString('local_avatar_path', pickedFile.path);
      }
    } catch (e) {}
  }

  Future<void> _removeImage() async {
    setState(() => localProfileImagePath = "");
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('local_avatar_path');
  }

  Future<void> _confirmAvatar(String url) async {
    setState(() => localProfileImagePath = url);
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('local_avatar_path', url);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Profile Avatar Updated Successfully!"),
          backgroundColor: Colors.green));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      appBar: AppBar(
          title: const Text("My Profile",
              style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold)),
          backgroundColor: backgroundLight,
          bottom: appbarBottomLine()),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
        child: Column(
          children: [
            Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: animeMxPurple, width: 2.5)),
                  child: CircleAvatar(
                    radius: 58,
                    backgroundColor: getAvatarColor(currentUserName),
                    backgroundImage:
                        getAvatarImageProvider(localProfileImagePath),
                    child: localProfileImagePath.isEmpty
                        ? Text(getAvatarLetter(currentUserName),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 38,
                                fontWeight: FontWeight.bold))
                        : null,
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                            color: animeMxPurple, shape: BoxShape.circle),
                        child: const Icon(Icons.photo_library,
                            color: Colors.white, size: 20)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(currentUserName,
                style: const TextStyle(
                    color: textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            Text("UID: $currentUserUid",
                style: const TextStyle(color: textSecondary, fontSize: 13)),
            if (localProfileImagePath.isNotEmpty) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFDC2626))),
                onPressed: _removeImage,
                icon: const Icon(Icons.delete, color: Color(0xFFDC2626)),
                label: const Text("Remove Photo",
                    style: TextStyle(color: Color(0xFFDC2626))),
              ),
            ],
            const SizedBox(height: 32),
            const Align(
                alignment: Alignment.centerLeft,
                child: Text("Choose Your Avatar Icon",
                    style: TextStyle(
                        color: textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.bold))),
            const SizedBox(height: 16),
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: presetAvatars.map((url) {
                bool isSelected = localProfileImagePath == url;
                return GestureDetector(
                  onTap: () => _confirmAvatar(url),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: isSelected ? animeMxPurple : borderLight,
                            width: 2)),
                    child: CircleAvatar(
                        radius: 33, backgroundImage: NetworkImage(url)),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileScreen extends StatefulWidget {
  final ScrollController scrollController;
  const ProfileScreen({super.key, required this.scrollController});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _activePlan;
  bool _isLoadingPlan = true;
  String _daysLeftText = "";
  Timer? _timeTimer;
  String _istTimeString = "";

  @override
  void initState() {
    super.initState();
    _fetchActivePlan();
    _timeTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      DateTime istTime =
          DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
      String ampm = istTime.hour >= 12 ? 'PM' : 'AM';
      int hour12 = istTime.hour > 12
          ? istTime.hour - 12
          : (istTime.hour == 0 ? 12 : istTime.hour);
      if (mounted) {
        setState(() {
          _istTimeString =
              "${hour12.toString().padLeft(2, '0')}:${istTime.minute.toString().padLeft(2, '0')}:${istTime.second.toString().padLeft(2, '0')} $ampm (IST)";
        });
      }
    });
  }

  @override
  void dispose() {
    _timeTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchActivePlan() async {
    try {
      final res = await Supabase.instance.client
          .from('payment_requests')
          .select()
          .eq('user_id', currentUserId)
          .eq('status', 'Approved')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      if (res != null) {
        DateTime? expiry = getPlanExpiryDate(res['created_at'], res['plan']);
        if (expiry != null && expiry.isAfter(DateTime.now())) {
          int daysLeft = expiry.difference(DateTime.now()).inDays;
          _daysLeftText = "$daysLeft Days";
          setState(() {
            _activePlan = res;
            _activePlan!['expiry'] = expiry;
          });
        }
      }
    } catch (e) {}
    if (mounted) setState(() => _isLoadingPlan = false);
  }

  Widget _buildGroupedItem(BuildContext context,
      {required String title,
      required IconData icon,
      required Color iconColor,
      String? trailingText,
      required VoidCallback onTap,
      bool showArrow = true}) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: iconColor, size: 19),
              ),
              const SizedBox(width: 14),
              Text(title,
                  style: const TextStyle(
                      color: textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
            ]),
            Row(children: [
              if (trailingText != null) ...[
                Text(trailingText,
                    style:
                        const TextStyle(color: textSecondary, fontSize: 12)),
                if (showArrow) const SizedBox(width: 8),
              ],
              if (showArrow)
                const Icon(Icons.arrow_forward_ios,
                    color: textSecondary, size: 13),
            ]),
          ],
        ),
      ),
    );
  }

  String _formatJoinDate() {
    DateTime now = DateTime.now();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return "${now.day} ${months[now.month - 1]} ${now.year}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      body: SafeArea(
        child: SingleChildScrollView(
          controller: widget.scrollController,
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: luxuryCardDecoration(radius: 20, goldBorder: true),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: animeMxPurple, width: 2)),
                      child: CircleAvatar(
                        radius: 36,
                        backgroundColor: getAvatarColor(currentUserName),
                        backgroundImage:
                            getAvatarImageProvider(localProfileImagePath),
                        child: localProfileImagePath.isEmpty
                            ? Text(getAvatarLetter(currentUserName),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold))
                            : null,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Flexible(
                                child: Text(currentUserName,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: textPrimary,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900))),
                            if (_activePlan != null) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                    color: goldenColor.withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(8)),
                                child: const Text("★ Premium",
                                    style: TextStyle(
                                        color: Color(0xFF92400E),
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ]),
                          const SizedBox(height: 4),
                          Text("UID: $currentUserUid",
                              style: const TextStyle(
                                  color: textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                          Text("Member since ${_formatJoinDate()}",
                              style: const TextStyle(
                                  color: textSecondary, fontSize: 11)),
                          Text(_istTimeString,
                              style: const TextStyle(
                                  color: Color(0xFF059669),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (_isLoadingPlan)
                const Center(
                    child: CircularProgressIndicator(color: animeMxPurple))
              else if (_activePlan != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: luxuryCardDecoration(radius: 18, goldBorder: true),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Current Plan: ${_activePlan!['plan']}",
                              style: const TextStyle(
                                  color: textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text("Expires in: $_daysLeftText",
                              style: const TextStyle(
                                  color: Color(0xFF059669),
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: animeMxPurple,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10))),
                        onPressed: () => Navigator.push(
                            context,
                            SmoothPageRoute(
                                page: UpgradePlanPage(
                                    currentPlanName: _activePlan!['plan']))),
                        child: const Text("Upgrade Plan",
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                )
              else
                GestureDetector(
                  onTap: () => Navigator.push(context,
                      SmoothPageRoute(page: const SubscriptionPage())),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                          colors: [Color(0xFF5B21B6), animeMxPurple]),
                      boxShadow: [
                        BoxShadow(
                            color: animeMxPurple.withOpacity(0.25),
                            blurRadius: 18,
                            offset: const Offset(0, 6))
                      ],
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.workspace_premium_rounded,
                            color: goldenColor, size: 42),
                        SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Unlock VIP Experience",
                                style: TextStyle(
                                    color: goldenColor,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900)),
                            Text("Ad-free • Early Access • Higher Limits",
                                style: TextStyle(
                                    color: Colors.white, fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              const Text("ACCOUNT",
                  style: TextStyle(
                      color: textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1)),
              const SizedBox(height: 8),
              Container(
                decoration: luxuryCardDecoration(radius: 18),
                child: Column(children: [
                  _buildGroupedItem(context,
                      title: "My Profile",
                      icon: Icons.person_outline,
                      iconColor: animeMxPurple,
                      onTap: () => Navigator.push(
                              context,
                              SmoothPageRoute(
                                  page: const EditProfileScreen()))
                          .then((_) => setState(() {}))),
                  const Divider(color: borderLight, height: 1),
                  _buildGroupedItem(context,
                      title: "My List",
                      icon: Icons.bookmark_border_outlined,
                      iconColor: const Color(0xFF7C3AED),
                      onTap: () => Navigator.push(context,
                          SmoothPageRoute(page: const MyListScreen()))),
                  const Divider(color: borderLight, height: 1),
                  _buildGroupedItem(context,
                      title: "Subscription",
                      icon: Icons.workspace_premium_outlined,
                      iconColor: goldenColor,
                      onTap: () => Navigator.push(context,
                          SmoothPageRoute(page: const SubscriptionPage()))),
                  const Divider(color: borderLight, height: 1),
                  _buildGroupedItem(context,
                      title: "Order History",
                      icon: Icons.history,
                      iconColor: const Color(0xFF059669),
                      onTap: () => Navigator.push(context,
                              SmoothPageRoute(page: const OrderHistoryPage()))
                          .then((_) => _fetchActivePlan())),
                ]),
              ),
              const SizedBox(height: 22),
              const Text("SUPPORT & INFO",
                  style: TextStyle(
                      color: textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1)),
              const SizedBox(height: 8),
              Container(
                decoration: luxuryCardDecoration(radius: 18),
                child: Column(children: [
                  _buildGroupedItem(context,
                      title: "Support",
                      icon: Icons.headset_mic_outlined,
                      iconColor: const Color(0xFF0D9488),
                      onTap: () => Navigator.push(context,
                          SmoothPageRoute(page: const SupportPage()))),
                  const Divider(color: borderLight, height: 1),
                  _buildGroupedItem(context,
                      title: "Privacy Policy",
                      icon: Icons.privacy_tip_outlined,
                      iconColor: const Color(0xFF4F46E5),
                      onTap: () => Navigator.push(context,
                          SmoothPageRoute(page: const PrivacyPolicyPage()))),
                  const Divider(color: borderLight, height: 1),
                  _buildGroupedItem(context,
                      title: "Terms & Conditions",
                      icon: Icons.description_outlined,
                      iconColor: const Color(0xFFD97706),
                      onTap: () => Navigator.push(context,
                          SmoothPageRoute(page: const TermsConditionsPage()))),
                  const Divider(color: borderLight, height: 1),
                  _buildGroupedItem(context,
                      title: "About Zynox TV",
                      icon: Icons.info_outline,
                      iconColor: animeMxPurple,
                      trailingText: "v$CURRENT_APP_VERSION",
                      showArrow: false,
                      onTap: () {}),
                  const Divider(color: borderLight, height: 1),
                  _buildGroupedItem(context,
                      title: "Log Out",
                      icon: Icons.logout,
                      iconColor: const Color(0xFFDC2626),
                      showArrow: false,
                      onTap: () async {
                        SharedPreferences prefs =
                            await SharedPreferences.getInstance();
                        await prefs.clear();
                        await Supabase.instance.client.auth.signOut();
                        if (context.mounted) {
                          Navigator.pushReplacement(context,
                              SmoothPageRoute(page: const AuthGate()));
                        }
                      }),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OrderHistoryPage extends StatefulWidget {
  const OrderHistoryPage({super.key});
  @override
  State<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends State<OrderHistoryPage> {
  List<dynamic> _orders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  Future<void> _fetchOrders() async {
    try {
      final res = await Supabase.instance.client
          .from('payment_requests')
          .select()
          .eq('user_id', currentUserId);
      List<dynamic> updatedOrders = [];
      for (var order in res) {
        String status = order['status'] ?? "Pending";
        if (status == 'Approved' && order['created_at'] != null) {
          DateTime? expiry =
              getPlanExpiryDate(order['created_at'], order['plan'] ?? "");
          if (expiry != null && DateTime.now().isAfter(expiry)) {
            status = "Expired";
          }
        }
        order['display_status'] = status;
        updatedOrders.add(order);
      }
      updatedOrders.sort((a, b) {
        if (a['created_at'] == null || b['created_at'] == null) return 0;
        return DateTime.parse(b['created_at'])
            .compareTo(DateTime.parse(a['created_at']));
      });
      setState(() {
        _orders = updatedOrders;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      appBar: AppBar(
          title: const Text("Order History",
              style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold)),
          backgroundColor: backgroundLight,
          bottom: appbarBottomLine()),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: animeMxPurple))
          : _orders.isEmpty
              ? const Center(
                  child: Text("No orders found.",
                      style: TextStyle(color: textSecondary, fontSize: 16)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _orders.length,
                  itemBuilder: (context, index) {
                    final order = _orders[index];
                    String status = order['display_status'] ?? "Pending";
                    Color statusColor = status == 'Approved'
                        ? const Color(0xFF059669)
                        : status == 'Rejected'
                            ? const Color(0xFFDC2626)
                            : status == 'Expired'
                                ? textSecondary
                                : const Color(0xFFD97706);

                    String date = "Unknown Time";
                    if (order['created_at'] != null) {
                      DateTime d = DateTime.parse(order['created_at']).toLocal();
                      date =
                          "${d.day}/${d.month}/${d.year} at ${d.hour}:${d.minute}";
                    }

                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(18),
                      decoration: luxuryCardDecoration(radius: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(order['plan'] ?? "Plan Name",
                                  style: const TextStyle(
                                      color: textPrimary,
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold)),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                    color: statusColor.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(16)),
                                child: Text(status.toUpperCase(),
                                    style: TextStyle(
                                        color: statusColor,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900)),
                              ),
                            ],
                          ),
                          const Divider(color: borderLight, height: 22),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("₹${order['amount'] ?? 0}",
                                  style: const TextStyle(
                                      color: textPrimary,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900)),
                              Text(date,
                                  style: const TextStyle(
                                      color: textSecondary, fontSize: 12)),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}

class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({super.key});
  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  int _selectedPlanIndex = 1;
  bool _isLoading = true;

  final List> _plans = [
    {
      "name": "Bronze",
      "desc": "30 Mins Daily Watch Limit",
      "price": "₹14",
      "duration": "month",
      "features": [
        "30 Mins Daily Limit",
        "Episodes unlock after 2 days",
        "Standard Quality"
      ]
    },
    {
      "name": "Silver",
      "desc": "3 Hours Daily Watch Limit",
      "price": "₹45",
      "duration": "month",
      "features": [
        "3 Hours Daily Limit",
        "Episodes unlock after 1 day",
        "Ad-free experience"
      ]
    },
    {
      "name": "Gold",
      "desc": "6 Hours Daily Watch Limit",
      "price": "₹99",
      "duration": "month",
      "features": [
        "6 Hours Daily Limit",
        "Watch on release day (Early Access)",
        "Ad-free experience"
      ]
    },
    {
      "name": "Diamond",
      "desc": "Unlimited Watching",
      "price": "₹150",
      "duration": "month",
      "features": [
        "Unlimited Watching",
        "Watch on release day (Early Access)",
        "4K Quality & No Ads"
      ]
    },
  ];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _isLoading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: backgroundLight,
        appBar: AppBar(
            backgroundColor: backgroundLight,
            title: const Text("Subscription",
                style:
                    TextStyle(color: textPrimary, fontWeight: FontWeight.bold)),
            bottom: appbarBottomLine()),
        body: const Center(child: CircularProgressIndicator(color: animeMxPurple)),
      );
    }

    return Scaffold(
      backgroundColor: backgroundLight,
      appBar: AppBar(
          backgroundColor: backgroundLight,
          title: const Text("Subscription",
              style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold)),
          bottom: appbarBottomLine()),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(18),
              itemCount: _plans.length,
              itemBuilder: (context, index) {
                bool isSelected = _selectedPlanIndex == index;
                final plan = _plans[index];
                return GestureDetector(
                  onTap: () => setState(() => _selectedPlanIndex = index),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: backgroundCards,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                          color: isSelected ? animeMxPurple : borderLight,
                          width: isSelected ? 2 : 1.2),
                    ),
                    child: Row(
                      children: [
                        Icon(
                            isSelected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: isSelected ? animeMxPurple : textSecondary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(plan['name'],
                                  style: const TextStyle(
                                      color: textPrimary,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold)),
                              Text(plan['desc'],
                                  style: const TextStyle(
                                      color: textSecondary, fontSize: 12)),
                            ],
                          ),
                        ),
                        Text("${plan['price']}/${plan['duration']}",
                            style: const TextStyle(
                                color: animeMxPurple,
                                fontSize: 15,
                                fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
            decoration: const BoxDecoration(
                color: backgroundCards,
                border: Border(top: BorderSide(color: borderLight))),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: animeMxPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14))),
                onPressed: () {
                  final p = _plans[_selectedPlanIndex];
                  Navigator.push(
                      context,
                      SmoothPageRoute(
                          page: UnifiedPaymentScreen(
                              planName: p['name'], price: p['price'])));
                },
                child: const Text("Continue to payment",
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class UpgradePlanPage extends StatefulWidget {
  final String currentPlanName;
  const UpgradePlanPage({super.key, required this.currentPlanName});
  @override
  State<UpgradePlanPage> createState() => _UpgradePlanPageState();
}

class _UpgradePlanPageState extends State<UpgradePlanPage> {
  int _selectedPlanIndex = 0;
  List> _upgradePlans = [];

  final List> _allPlans = [
    {"name": "Bronze", "desc": "30 Mins Daily Watch Limit", "price": "₹14"},
    {"name": "Silver", "desc": "3 Hours Daily Watch Limit", "price": "₹45"},
    {"name": "Gold", "desc": "6 Hours Daily Watch Limit", "price": "₹99"},
    {"name": "Diamond", "desc": "Unlimited Watching", "price": "₹150"},
  ];

  int _getPlanWeight(String name) {
    String n = name.toLowerCase();
    if (n.contains("bronze") || n.contains("14")) return 1;
    if (n.contains("silver") || n.contains("45")) return 2;
    if (n.contains("gold") || n.contains("99")) return 3;
    if (n.contains("diamond") || n.contains("150")) return 4;
    return 0;
  }

  @override
  void initState() {
    super.initState();
    int currentWeight = _getPlanWeight(widget.currentPlanName);
    _upgradePlans = _allPlans
        .where((p) => _getPlanWeight(p['name']) > currentWeight)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_upgradePlans.isEmpty) {
      return Scaffold(
        backgroundColor: backgroundLight,
        appBar: AppBar(backgroundColor: backgroundLight),
        body: Center(
          child: Text("Already on highest plan: ${widget.currentPlanName}",
              style: const TextStyle(
                  color: textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: backgroundLight,
      appBar: AppBar(
          title: const Text("Upgrade Plan",
              style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold)),
          backgroundColor: backgroundLight,
          bottom: appbarBottomLine()),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(18),
              itemCount: _upgradePlans.length,
              itemBuilder: (context, index) {
                bool isSelected = _selectedPlanIndex == index;
                final plan = _upgradePlans[index];
                return GestureDetector(
                  onTap: () => setState(() => _selectedPlanIndex = index),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: backgroundCards,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                          color: isSelected ? animeMxPurple : borderLight,
                          width: isSelected ? 2 : 1.2),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(plan['name'],
                                  style: const TextStyle(
                                      color: textPrimary,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold)),
                              Text(plan['desc'],
                                  style: const TextStyle(
                                      color: textSecondary, fontSize: 12)),
                            ]),
                        Text(plan['price'],
                            style: const TextStyle(
                                color: animeMxPurple,
                                fontSize: 16,
                                fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: animeMxPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14))),
                onPressed: () {
                  final p = _upgradePlans[_selectedPlanIndex];
                  Navigator.push(
                      context,
                      SmoothPageRoute(
                          page: UnifiedPaymentScreen(
                              planName: p['name'], price: p['price'])));
                },
                child: const Text("Continue to Upgrade",
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class UnifiedPaymentScreen extends StatefulWidget {
  final String planName;
  final String price;
  const UnifiedPaymentScreen(
      {super.key, required this.planName, required this.price});
  @override
  State<UnifiedPaymentScreen> createState() => _UnifiedPaymentScreenState();
}

class _UnifiedPaymentScreenState extends State<UnifiedPaymentScreen> {
  File? _imageFile;
  bool _isSubmitting = false;

  Future<void> _pickImage() async {
    final pickedFile =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (pickedFile != null) setState(() => _imageFile = File(pickedFile.path));
  }

  Future<void> _submitRequest() async {
    if (_imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please upload the Screenshot.")));
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final ext = _imageFile!.path.split('.').last;
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.$ext';
      await Supabase.instance.client.storage
          .from('payment_proofs')
          .upload(fileName, _imageFile!);
      String imageUrl = Supabase.instance.client.storage
          .from('payment_proofs')
          .getPublicUrl(fileName);
      double amount =
          double.tryParse(widget.price.replaceAll(RegExp(r'[^0-9.]'), '')) ??
              0.0;

      await Supabase.instance.client.from('payment_requests').insert({
        'user_id': currentUserId,
        'user_name': currentUserName,
        'uid': currentUserUid,
        'plan': widget.planName,
        'amount': amount,
        'transaction_id': "Screenshot Uploaded",
        'image_path': imageUrl,
        'status': 'Pending',
        'created_at': DateTime.now().toIso8601String(),
      });

      try {
        String botToken = "8946949205:AAF-6Z6ppJARoXwI-ek4JPh7TaWgQKBl8ds";
        String chatId = "8461822905";
        String message =
            "🚨 New Payment Received!\n\n👤 User: $currentUserName\n🆔 UID: $currentUserUid\n📦 Plan: ${widget.planName}\n💰 Amount: ₹$amount";
        await http.post(
          Uri.parse("https://api.telegram.org/bot$botToken/sendMessage"),
          body: {"chat_id": chatId, "text": message},
        );
      } catch (e) {}

      if (mounted) {
        Navigator.pushReplacement(
            context, SmoothPageRoute(page: const OrderHistoryPage()));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      appBar: AppBar(
          backgroundColor: backgroundLight,
          title: const Text("Payment",
              style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold)),
          bottom: appbarBottomLine()),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: luxuryCardDecoration(radius: 22, goldBorder: true),
              child: Column(
                children: [
                  const Text("AMOUNT TO PAY",
                      style: TextStyle(
                          color: animeMxPurple,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.4)),
                  const SizedBox(height: 6),
                  Text(widget.price,
                      style: const TextStyle(
                          color: textPrimary,
                          fontSize: 40,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 20),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(globalPaymentQrUrl,
                        width: 190, height: 190, fit: BoxFit.cover),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                        color: backgroundLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderLight)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(globalUpiId,
                            style: const TextStyle(
                                color: textPrimary,
                                fontWeight: FontWeight.bold)),
                        IconButton(
                          icon: const Icon(Icons.copy, color: animeMxPurple),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: globalUpiId));
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("UPI ID copied!")));
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: luxuryCardDecoration(radius: 22),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      height: 130,
                      width: double.infinity,
                      decoration: BoxDecoration(
                          color: backgroundLight,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: animeMxPurpleSoft, width: 2)),
                      child: _imageFile != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.file(_imageFile!, fit: BoxFit.cover))
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.image_outlined,
                                    color: animeMxPurple, size: 32),
                                SizedBox(height: 8),
                                Text("Tap to upload Screenshot",
                                    style: TextStyle(color: textSecondary)),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: animeMxPurple,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14))),
                      onPressed: _isSubmitting ? null : _submitRequest,
                      child: _isSubmitting
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text("Confirm Submission",
                              style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SupportPage extends StatelessWidget {
  const SupportPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      appBar: AppBar(
          title: const Text("Support",
              style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold)),
          backgroundColor: backgroundLight,
          bottom: appbarBottomLine()),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _tile("Telegram", "Chat with our support team", Icons.telegram,
              () => launchInBrowser(globalTelegramLink)),
          _tile("Instagram", "DM us for quick queries", Icons.camera_alt_outlined,
              () => launchInBrowser(globalInstagramLink)),
          _tile("Email Support", globalSupportEmail, Icons.email_outlined,
              () => launchInBrowser("mailto:$globalSupportEmail")),
          _tile("YouTube", "Subscribe for latest updates", Icons.play_circle_outline,
              () => launchInBrowser(globalYoutubeLink)),
          _tile("WhatsApp", "Join our community group", Icons.chat_outlined,
              () => launchInBrowser(globalWhatsappLink)),
        ],
      ),
    );
  }

  Widget _tile(String title, String sub, IconData icon, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: luxuryCardDecoration(radius: 16),
      child: ListTile(
        leading: Icon(icon, color: animeMxPurple),
        title: Text(title,
            style:
                const TextStyle(color: textPrimary, fontWeight: FontWeight.bold)),
        subtitle: Text(sub, style: const TextStyle(color: textSecondary)),
        trailing: const Icon(Icons.arrow_forward_ios,
            size: 14, color: textSecondary),
        onTap: onTap,
      ),
    );
  }
}

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      appBar: AppBar(
          title: const Text("Privacy Policy",
              style: TextStyle(color: textPrimary)),
          backgroundColor: backgroundLight,
          bottom: appbarBottomLine()),
      body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Text(globalPrivacyPolicy,
              style: const TextStyle(
                  color: textSecondary, fontSize: 14, height: 1.6))),
    );
  }
}

class TermsConditionsPage extends StatelessWidget {
  const TermsConditionsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      appBar: AppBar(
          title: const Text("Terms & Conditions",
              style: TextStyle(color: textPrimary)),
          backgroundColor: backgroundLight,
          bottom: appbarBottomLine()),
      body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Text(globalTermsConditions,
              style: const TextStyle(
                  color: textSecondary, fontSize: 14, height: 1.6))),
    );
  }
}

class SeeAllCategoryPage extends StatelessWidget {
  final String title;
  final List<Anime> animeList;
  final bool isLatestOnly;
  const SeeAllCategoryPage(
      {super.key,
      required this.title,
      required this.animeList,
      this.isLatestOnly = false});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      appBar: AppBar(
          backgroundColor: backgroundLight,
          title: Text(title,
              style: const TextStyle(
                  color: textPrimary, fontWeight: FontWeight.bold)),
          bottom: appbarBottomLine()),
      body: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            childAspectRatio: 0.56,
            crossAxisSpacing: 10,
            mainAxisSpacing: 14),
        itemCount: animeList.length,
        itemBuilder: (context, index) =>
            ExploreAnimeCard(anime: animeList[index]),
      ),
    );
  }
}

class DescriptionPage extends StatelessWidget {
  final Anime anime;
  const DescriptionPage({super.key, required this.anime});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundLight,
      appBar: AppBar(
          backgroundColor: backgroundLight,
          title: const Text("About Anime",
              style: TextStyle(color: textPrimary, fontWeight: FontWeight.bold)),
          bottom: appbarBottomLine()),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(anime.title,
              style: const TextStyle(
                  color: textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 14),
          Text(anime.description,
              style: const TextStyle(
                  color: textSecondary, fontSize: 15, height: 1.6)),
        ]),
      ),
    );
  }
}

class CustomRatingStar extends StatelessWidget {
  final bool isRated;
  const CustomRatingStar({super.key, required this.isRated});
  @override
  Widget build(BuildContext context) {
    return Icon(isRated ? Icons.star_rounded : Icons.star_border_rounded,
        color: isRated ? goldenColor : textSecondary, size: 28);
  }
}

class CustomTrackShape extends RoundedRectSliderTrackShape {
  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final double trackHeight = sliderTheme.trackHeight ?? 2.5;
    final double trackTop = offset.dy + (parentBox.size.height - trackHeight) / 2;
    return Rect.fromLTWH(offset.dx, trackTop, parentBox.size.width, trackHeight);
  }
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// VIDEO PLAYER PAGE (NO CAST / NO SUBTITLE ICON IN CONTROLLER)
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
class VideoPlayerPage extends StatefulWidget {
  final Anime anime;
  final int seasonIndex;
  final int episodeIndex;
  final Duration? startPosition;
  const VideoPlayerPage(
      {super.key,
      required this.anime,
      required this.seasonIndex,
      required this.episodeIndex,
      this.startPosition});
  @override
  State<VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage>
    with TickerProviderStateMixin {
  VideoPlayerController? _controller;
  bool _showControls = true;
  bool _isFullScreen = false;
  bool _isPlaying = false;
  bool _hasStartedPlaying = false;
  Timer? _hideTimer;
  Timer? _dbSyncTimer;

  late int _currentSeasonIndex;
  late int _currentEpisodeIndex;

  int _likeCount = 0;
  int _dislikeCount = 0;
  int _userLikeStatus = 0;
  bool _hasUserRated = false;
  bool _isSeasonMenuOpen = false;

  bool _isPremiumBlocked = false;
  String _premiumMessage = "";
  bool _isPlanVerified = false;
  bool _isSpeedMenuVisible = false;

  double _dailyWatchSeconds = 0.0;
  int _maxAllowedSeconds = 180;
  DateTime? _lastTick;

  bool _isLockedByEarlyAccess = false;
  String _earlyAccessMessage = "";
  DateTime? _unlockDate;
  Timer? _countdownTimer;

  bool _showForwardSkip = false;
  bool _showBackwardSkip = false;
  String _inlineActionMsg = "";
  bool _isInlineError = false;
  Timer? _inlineTimer;
  TapDownDetails? _doubleTapDetails;

  @override
  void initState() {
    super.initState();
    _currentSeasonIndex = widget.seasonIndex;
    _currentEpisodeIndex = widget.episodeIndex;
    if (widget.anime.seasonsList.isEmpty ||
        widget.anime.seasonsList[_currentSeasonIndex].episodes.isEmpty) return;

    _fetchEpisodeLikes();
    _fetchRatings();
    _incrementAndFetchViews();
    _verifyPlanAndInitPlayer();
  }

  void _showInlineNotification(String msg, bool isError) {
    if (isError) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.lightImpact();
    }
    if (!mounted) return;
    setState(() {
      _inlineActionMsg = msg;
      _isInlineError = isError;
    });
    _inlineTimer?.cancel();
    _inlineTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _inlineActionMsg = "");
    });
  }

  Future<void> _fetchDailyWatchLimit() async {
    try {
      String today = DateTime.now().toIso8601String().substring(0, 10);
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String savedDate = prefs.getString('watch_date_$currentUserId') ?? '';
      double savedSec = prefs.getDouble('watch_sec_$currentUserId') ?? 0.0;
      if (savedDate != today) savedSec = 0.0;

      try {
        final res = await Supabase.instance.client
            .from('user_daily_watch')
            .select()
            .eq('user_id', currentUserId)
            .eq('watch_date', today)
            .maybeSingle();
        if (res != null) {
          _dailyWatchSeconds =
              max((res['watched_seconds'] ?? 0).toDouble(), savedSec);
        } else {
          _dailyWatchSeconds = savedSec;
          await Supabase.instance.client.from('user_daily_watch').insert({
            'user_id': currentUserId,
            'watch_date': today,
            'watched_seconds': _dailyWatchSeconds.toInt()
          });
        }
      } catch (e) {
        _dailyWatchSeconds = savedSec;
      }
    } catch (e) {
      _dailyWatchSeconds = 0.0;
    }

    _dbSyncTimer?.cancel();
    _dbSyncTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_isPlaying && !_isPremiumBlocked && _hasStartedPlaying) {
        _syncWatchTimeWithDB();
      }
    });
  }

  Future<void> _syncWatchTimeWithDB() async {
    try {
      String today = DateTime.now().toIso8601String().substring(0, 10);
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('watch_date_$currentUserId', today);
      await prefs.setDouble('watch_sec_$currentUserId', _dailyWatchSeconds);
      await Supabase.instance.client.from('user_daily_watch').upsert({
        'user_id': currentUserId,
        'watch_date': today,
        'watched_seconds': _dailyWatchSeconds.toInt()
      }, onConflict: 'user_id, watch_date');
    } catch (e) {}
  }

  Future<void> _fetchEpisodeLikes() async {
    String currentEpisodeId =
        "${widget.anime.id}_${_currentSeasonIndex}_${_currentEpisodeIndex}";
    try {
      final res = await Supabase.instance.client
          .from('axion_episode_reactions')
          .select('is_like')
          .eq('episode_id', currentEpisodeId);
      int likes = 0, dislikes = 0;
      for (var r in res) {
        if (r['is_like'] == true) {
          likes++;
        } else if (r['is_like'] == false) {
          dislikes++;
        }
      }
      final userRes = await Supabase.instance.client
          .from('axion_episode_reactions')
          .select('is_like')
          .eq('episode_id', currentEpisodeId)
          .eq('user_id', currentUserId)
          .maybeSingle();
      int userStatus =
          userRes == null ? 0 : (userRes['is_like'] == true ? 1 : -1);
      if (mounted) {
        setState(() {
          _likeCount = likes;
          _dislikeCount = dislikes;
          _userLikeStatus = userStatus;
        });
      }
    } catch (e) {}
  }

  Future<void> _fetchRatings() async {
    try {
      final userRes = await Supabase.instance.client
          .from('axion_anime_ratings')
          .select('rating')
          .eq('anime_id', widget.anime.id)
          .eq('user_id', currentUserId)
          .maybeSingle();
      if (mounted) setState(() => _hasUserRated = userRes != null);
    } catch (e) {}
  }

  Future<void> _submitRating(int rating) async {
    try {
      await Supabase.instance.client.from('axion_anime_ratings').upsert({
        'anime_id': widget.anime.id,
        'user_id': currentUserId,
        'rating': rating
      }, onConflict: 'anime_id, user_id');
      if (mounted) {
        setState(() => _hasUserRated = true);
        _showInlineNotification("Thanks for rating $rating stars!", false);
      }
    } catch (e) {}
  }

  void _showRatingBottomSheet() {
    int tempRating = 0;
    showModalBottomSheet(
      context: context,
      backgroundColor: backgroundCards,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Rate this Anime",
                  style: TextStyle(
                      color: textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (i) => IconButton(
                    icon: Icon(
                        i < tempRating
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: goldenColor,
                        size: 40),
                    onPressed: () => setModalState(() => tempRating = i + 1),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: animeMxPurple,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14))),
                  onPressed: tempRating == 0
                      ? null
                      : () async {
                          await _submitRating(tempRating);
                          if (mounted) Navigator.pop(ctx);
                        },
                  child: const Text("Submit Rating",
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleLike(bool isLikeAction) async {
    String currentEpisodeId =
        "${widget.anime.id}_${_currentSeasonIndex}_${_currentEpisodeIndex}";
    int targetStatus = isLikeAction ? 1 : -1;
    bool isRemoving = _userLikeStatus == targetStatus;
    setState(() {
      if (_userLikeStatus == 1) _likeCount--;
      if (_userLikeStatus == -1) _dislikeCount--;
      if (isRemoving) {
        _userLikeStatus = 0;
      } else {
        _userLikeStatus = targetStatus;
        if (_userLikeStatus == 1) _likeCount++;
        if (_userLikeStatus == -1) _dislikeCount++;
      }
    });
    try {
      if (isRemoving) {
        await Supabase.instance.client
            .from('axion_episode_reactions')
            .delete()
            .match(
                {'episode_id': currentEpisodeId, 'user_id': currentUserId});
      } else {
        await Supabase.instance.client.from('axion_episode_reactions').upsert({
          'episode_id': currentEpisodeId,
          'user_id': currentUserId,
          'is_like': isLikeAction
        }, onConflict: 'episode_id, user_id');
      }
    } catch (e) {
      _fetchEpisodeLikes();
    }
  }

  void _setPremiumMessage() {
    String p = globalCurrentPlan.toLowerCase();
    if (p.contains("bronze") || p.contains("14")) {
      _premiumMessage =
          "Bronze Plan Daily Limit Reached!\nYour 30 minutes daily limit is over.";
    } else if (p.contains("silver") || p.contains("45")) {
      _premiumMessage =
          "Silver Plan Daily Limit Reached!\nYour 3 hours daily limit is over.";
    } else if (p.contains("gold") || p.contains("99")) {
      _premiumMessage =
          "Gold Plan Daily Limit Reached!\nYour 6 hours daily limit is over.";
    } else {
      _premiumMessage =
          "Free Trial Ended!\nYour 3 minutes daily limit is over. Upgrade your plan.";
    }
  }

  void _setEarlyAccessMessage() {
    String p = globalCurrentPlan.toLowerCase();
    if (p.contains("bronze") || p.contains("14")) {
      _earlyAccessMessage =
          "Bronze Plan allows access 2 days after release.";
    } else if (p.contains("silver") || p.contains("45")) {
      _earlyAccessMessage = "Silver Plan allows access 1 day after release.";
    } else {
      _earlyAccessMessage = "Free Plan allows access 2 days after release.";
    }
  }

  Future<void> _verifyPlanAndInitPlayer() async {
    String currentPlan = "Free";
    try {
      final res = await Supabase.instance.client
          .from('payment_requests')
          .select()
          .eq('user_id', currentUserId)
          .eq('status', 'Approved')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      if (res != null) {
        DateTime? expiry = getPlanExpiryDate(res['created_at'], res['plan']);
        if (expiry != null && expiry.isAfter(DateTime.now())) {
          currentPlan = res['plan'];
        }
      }
    } catch (e) {}

    globalCurrentPlan = currentPlan;
    String planCheck = currentPlan.toLowerCase();
    int delayDays = 2;
    _maxAllowedSeconds = 180;

    if (planCheck.contains("diamond") || planCheck.contains("150")) {
      _maxAllowedSeconds = -1;
      delayDays = 0;
    } else if (planCheck.contains("gold") || planCheck.contains("99")) {
      _maxAllowedSeconds = 6 * 3600;
      delayDays = 0;
    } else if (planCheck.contains("silver") || planCheck.contains("45")) {
      _maxAllowedSeconds = 3 * 3600;
      delayDays = 1;
    } else if (planCheck.contains("bronze") || planCheck.contains("14")) {
      _maxAllowedSeconds = 1800;
      delayDays = 2;
    }

    await _fetchDailyWatchLimit();
    if (_maxAllowedSeconds != -1 && _dailyWatchSeconds >= _maxAllowedSeconds) {
      if (mounted) {
        setState(() {
          _isPremiumBlocked = true;
          _setPremiumMessage();
          _isPlanVerified = true;
        });
      }
      return;
    }

    final ep = widget.anime.seasonsList[_currentSeasonIndex]
        .episodes[_currentEpisodeIndex];
    DateTime unlockDate = ep.createdAt.add(Duration(days: delayDays));
    if (unlockDate.isAfter(DateTime.now())) {
      _setEarlyAccessMessage();
      if (mounted) {
        setState(() {
          _isLockedByEarlyAccess = true;
          _unlockDate = unlockDate;
          _isPlanVerified = true;
        });
        _countdownTimer?.cancel();
        _countdownTimer =
            Timer.periodic(const Duration(seconds: 1), (t) => setState(() {}));
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isLockedByEarlyAccess = false;
        _isPlanVerified = true;
      });
    }
    _initPlayerActual();
  }

  void _initPlayerActual() {
    final ep = widget.anime.seasonsList[_currentSeasonIndex]
        .episodes[_currentEpisodeIndex];
    _controller = VideoPlayerController.networkUrl(Uri.parse(ep.videoUrl),
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true))
      ..initialize().then((_) {
        if (widget.startPosition != null &&
            _currentEpisodeIndex == widget.episodeIndex) {
          _controller?.seekTo(widget.startPosition!);
        }
        setState(() {});
      });

    _controller!.addListener(() {
      if (!mounted) return;
      if (_isPlaying && _controller!.value.isPlaying) {
        DateTime now = DateTime.now();
        if (_lastTick != null) {
          _dailyWatchSeconds +=
              now.difference(_lastTick!).inMilliseconds / 1000.0;
        }
        _lastTick = now;

        if (_maxAllowedSeconds != -1 &&
            _dailyWatchSeconds >= _maxAllowedSeconds &&
            !_isPremiumBlocked) {
          _controller!.pause();
          setState(() {
            _isPremiumBlocked = true;
            _setPremiumMessage();
            _isPlaying = false;
            _showControls = false;
            _syncWatchTimeWithDB();
          });
        }
      } else {
        _lastTick = null;
      }
    });
  }

  void _changeEpisode(int newIndex) {
    if (newIndex == _currentEpisodeIndex) return;
    _updateContinueWatching();
    _controller?.pause();
    _controller?.dispose();
    _countdownTimer?.cancel();
    setState(() {
      _currentEpisodeIndex = newIndex;
      _showControls = true;
      _isPlaying = false;
      _hasStartedPlaying = false;
      _isPlanVerified = false;
      _lastTick = null;
      _isSpeedMenuVisible = false;
      _isLockedByEarlyAccess = false;
      _isPremiumBlocked = false;
    });
    _fetchEpisodeLikes();
    _incrementAndFetchViews();
    _verifyPlanAndInitPlayer();
  }

  void _changeSeason(int newSeasonIndex) {
    if (newSeasonIndex == _currentSeasonIndex) return;
    _updateContinueWatching();
    _controller?.pause();
    _controller?.dispose();
    _countdownTimer?.cancel();
    setState(() {
      _currentSeasonIndex = newSeasonIndex;
      _currentEpisodeIndex = 0;
      _showControls = true;
      _isPlaying = false;
      _hasStartedPlaying = false;
      _isPlanVerified = false;
      _lastTick = null;
      _isSpeedMenuVisible = false;
      _isLockedByEarlyAccess = false;
      _isPremiumBlocked = false;
    });
    _fetchEpisodeLikes();
    _incrementAndFetchViews();
    _verifyPlanAndInitPlayer();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _dbSyncTimer?.cancel();
    _countdownTimer?.cancel();
    _inlineTimer?.cancel();
    _syncWatchTimeWithDB();
    if (widget.anime.seasonsList.isNotEmpty &&
        widget.anime.seasonsList[_currentSeasonIndex].episodes.isNotEmpty) {
      _updateContinueWatching();
      _controller?.dispose();
    }
    SystemChrome.setPreferredOrientations(
        [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
    super.dispose();
  }

  Future<void> _incrementAndFetchViews() async {
    final episodeId =
        "${widget.anime.title}_${_currentSeasonIndex}_${_currentEpisodeIndex}";
    try {
      final userView = await Supabase.instance.client
          .from('user_views')
          .select()
          .eq('user_id', currentUserId)
          .eq('episode_id', episodeId)
          .maybeSingle();
      if (userView == null) {
        await Supabase.instance.client.from('user_views').insert(
            {'user_id': currentUserId, 'episode_id': episodeId});
        final response = await Supabase.instance.client
            .from('episode_views')
            .select('view_count')
            .eq('episode_id', episodeId)
            .maybeSingle();
        int currentViews = response?['view_count'] ?? 0;
        await Supabase.instance.client.from('episode_views').upsert(
            {'episode_id': episodeId, 'view_count': currentViews + 1});
        if (mounted) {
          setState(() =>
              globalEpisodeViewsNotifier.value[episodeId] = currentViews + 1);
        }
      }
    } catch (e) {}
  }

  void _updateContinueWatching() {
    if (_controller == null || !_controller!.value.isInitialized) return;
    final pos = _controller!.value.position;
    final dur = _controller!.value.duration;
    if (pos > const Duration(seconds: 2)) {
      final list = List<CWItem>.from(continueWatchingNotifier.value);
      final existingIdx = list.indexWhere((item) =>
          item.anime.title == widget.anime.title &&
          item.seasonIndex == _currentSeasonIndex &&
          item.episodeIndex == _currentEpisodeIndex);
      if (existingIdx != -1) {
        list[existingIdx].position = pos;
        list[existingIdx].totalDuration = dur;
        list[existingIdx].lastWatched = DateTime.now();
        final item = list.removeAt(existingIdx);
        list.insert(0, item);
      } else {
        list.insert(
            0,
            CWItem(
                anime: widget.anime,
                seasonIndex: _currentSeasonIndex,
                episodeIndex: _currentEpisodeIndex,
                position: pos,
                totalDuration: dur,
                lastWatched: DateTime.now()));
      }
      continueWatchingNotifier.value = list;
      CWService().saveCWList(currentUserId, list);
    }
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _isPlaying && !_isSpeedMenuVisible) {
        setState(() => _showControls = false);
      }
    });
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
      if (!_showControls) _isSpeedMenuVisible = false;
    });
    if (_showControls) {
      _startHideTimer();
    } else {
      _hideTimer?.cancel();
    }
  }

  void _toggleFullScreen() {
    setState(() => _isFullScreen = !_isFullScreen);
    SystemChrome.setPreferredOrientations(_isFullScreen
        ? [DeviceOrientation.landscapeRight, DeviceOrientation.landscapeLeft]
        : [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  }

  void _skipForward() {
    if (_isPremiumBlocked) return;
    _controller
        ?.seekTo(_controller!.value.position + const Duration(seconds: 10));
    setState(() => _showForwardSkip = true);
    _startHideTimer();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _showForwardSkip = false);
    });
  }

  void _skipBackward() {
    if (_isPremiumBlocked) return;
    _controller
        ?.seekTo(_controller!.value.position - const Duration(seconds: 10));
    setState(() => _showBackwardSkip = true);
    _startHideTimer();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _showBackwardSkip = false);
    });
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return "${twoDigits(duration.inMinutes.remainder(60))}:${twoDigits(duration.inSeconds.remainder(60))}";
  }

  void _toggleSaveAnime() {
    final list = List<SavedEpisode>.from(myListNotifier.value);
    final isSaved = list.any((item) => item.anime.title == widget.anime.title);
    if (isSaved) {
      list.removeWhere((item) => item.anime.title == widget.anime.title);
    } else {
      list.add(SavedEpisode(
          anime: widget.anime, seasonIndex: 0, episodeIndex: 0));
    }
    myListNotifier.value = list;
    MyListService().saveMyList(currentUserId, list);
    _showInlineNotification(
        isSaved ? "Removed from My List" : "Successfully added to My List",
        isSaved);
  }

  String _getCountdownText() {
    if (_unlockDate == null) return "";
    Duration diff = _unlockDate!.difference(DateTime.now());
    if (diff.isNegative) return "Unlocking...";
    return "${diff.inHours}h ${diff.inMinutes.remainder(60)}m ${diff.inSeconds.remainder(60)}s";
  }

  Widget _buildInlineMessage() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
          color: _isInlineError
              ? const Color(0xFFDC2626)
              : const Color(0xFF059669),
          borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Icon(
            _isInlineError
                ? Icons.error_outline
                : Icons.check_circle_outline,
            color: Colors.white,
            size: 20),
        const SizedBox(width: 10),
        Expanded(
            child: Text(_inlineActionMsg,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.anime.seasonsList.isEmpty ||
        widget.anime.seasonsList[_currentSeasonIndex].episodes.isEmpty) {
      return Scaffold(
        backgroundColor: backgroundLight,
        appBar: AppBar(backgroundColor: backgroundLight),
        body: const Center(
            child: Text("Episodes Coming Soon!",
                style: TextStyle(
                    color: textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold))),
      );
    }

    final currentSeason = widget.anime.seasonsList[_currentSeasonIndex];
    List<Episode> displayedEpisodes = currentSeason.episodes;
    final ep = displayedEpisodes[_currentEpisodeIndex];
    String thumbnailImage =
        ep.image.isNotEmpty ? ep.image : widget.anime.image;
    String episodeTitle = (ep.title.isNotEmpty && ep.title != "Episode")
        ? ep.title
        : "Episode ${_currentEpisodeIndex + 1}";

    Widget videoContent = Stack(
      children: [
        if (_isLockedByEarlyAccess || _isPremiumBlocked)
          Container(
            color: Colors.black87,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                        _isLockedByEarlyAccess
                            ? "Unlocks in: ${_getCountdownText()}\n$_earlyAccessMessage"
                            : _premiumMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: goldenColor,
                          foregroundColor: Colors.black),
                      onPressed: () => Navigator.push(context,
                          SmoothPageRoute(page: const SubscriptionPage())),
                      child: const Text("Upgrade Plan",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ),
          )
        else if (_controller != null && _controller!.value.isInitialized)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _doubleTapDetails = d,
            onDoubleTap: () {
              if (_doubleTapDetails != null) {
                if (_doubleTapDetails!.globalPosition.dx <
                    MediaQuery.of(context).size.width / 2) {
                  _skipBackward();
                } else {
                  _skipForward();
                }
              }
            },
            onTap: _toggleControls,
            child: Center(
              child: AspectRatio(
                  aspectRatio: _controller!.value.aspectRatio,
                  child: VideoPlayer(_controller!)),
            ),
          )
        else
          const Center(
              child: CircularProgressIndicator(color: animeMxPurple)),
        if (!_isPremiumBlocked &&
            !_isLockedByEarlyAccess &&
            !_hasStartedPlaying)
          Positioned.fill(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(thumbnailImage, fit: BoxFit.cover),
                Container(color: Colors.black38),
                Center(
                  child: IconButton(
                    iconSize: 64,
                    icon: const Icon(Icons.play_circle_fill,
                        color: Colors.white),
                    onPressed: () {
                      if (_isPlanVerified) {
                        setState(() {
                          _hasStartedPlaying = true;
                          _isPlaying = true;
                          _controller?.play();
                          _showControls = false;
                          _startHideTimer();
                        });
                      }
                    },
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down,
                          color: Colors.white, size: 28),
                      onPressed: () => Navigator.pop(context)),
                ),
              ],
            ),
          ),
        if (_showForwardSkip)
          const Positioned(
              right: 36,
              top: 0,
              bottom: 0,
              child: Center(
                  child: Icon(Icons.fast_forward,
                      color: Colors.white, size: 38))),
        if (_showBackwardSkip)
          const Positioned(
              left: 36,
              top: 0,
              bottom: 0,
              child: Center(
                  child:
                      Icon(Icons.fast_rewind, color: Colors.white, size: 38))),
        if (!_isPremiumBlocked &&
            !_isLockedByEarlyAccess &&
            _hasStartedPlaying &&
            _controller != null &&
            _controller!.value.isInitialized)
          AnimatedOpacity(
            opacity: _showControls ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 250),
            child: IgnorePointer(
              ignoring: !_showControls,
              child: Container(
                color: Colors.black45,
                child: Stack(
                  children: [
                    Positioned(
                      top: 10,
                      left: 14,
                      right: 14,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onTap: () => _isFullScreen
                                ? _toggleFullScreen()
                                : Navigator.pop(context),
                            child: const Icon(Icons.keyboard_arrow_down,
                                color: Colors.white, size: 28),
                          ),
                          // Only Settings gear (Cast & Subtitles removed as requested)
                          GestureDetector(
                            onTap: () => setState(() =>
                                _isSpeedMenuVisible = !_isSpeedMenuVisible),
                            child: const Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(Icons.settings_outlined,
                                    color: Colors.white, size: 22)),
                          ),
                        ],
                      ),
                    ),
                    Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                              icon: const Icon(Icons.replay_10,
                                  color: Colors.white, size: 32),
                              onPressed: _skipBackward),
                          const SizedBox(width: 28),
                          IconButton(
                            iconSize: 48,
                            icon: Icon(
                                _controller!.value.isPlaying
                                    ? Icons.pause_circle_filled
                                    : Icons.play_circle_filled,
                                color: Colors.white),
                            onPressed: () {
                              setState(() {
                                _isPlaying = !_isPlaying;
                                _controller!.value.isPlaying
                                    ? _controller!.pause()
                                    : _controller!.play();
                              });
                              _startHideTimer();
                            },
                          ),
                          const SizedBox(width: 28),
                          IconButton(
                              icon: const Icon(Icons.forward_10,
                                  color: Colors.white, size: 32),
                              onPressed: _skipForward),
                        ],
                      ),
                    ),
                    Positioned(
                      bottom: 6,
                      left: 14,
                      right: 14,
                      child: Row(
                        children: [
                          Expanded(
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 2.5,
                                activeTrackColor: animeMxPurple,
                                inactiveTrackColor: Colors.white38,
                                thumbColor: goldenColor,
                                trackShape: CustomTrackShape(),
                              ),
                              child: Slider(
                                min: 0.0,
                                max: _controller!.value.duration.inSeconds
                                            .toDouble() ==
                                        0
                                    ? 100
                                    : _controller!.value.duration.inSeconds
                                        .toDouble(),
                                value: _controller!.value.position.inSeconds
                                    .toDouble()
                                    .clamp(
                                        0.0,
                                        _controller!.value.duration.inSeconds
                                                    .toDouble() ==
                                                0
                                            ? 100
                                            : _controller!.value.duration
                                                .inSeconds
                                                .toDouble()),
                                onChanged: (val) => _controller!
                                    .seekTo(Duration(seconds: val.toInt())),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                              "${_formatDuration(_controller!.value.position)} / ${_formatDuration(_controller!.value.duration)}",
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 11)),
                          IconButton(
                              icon: Icon(
                                  _isFullScreen
                                      ? Icons.fullscreen_exit
                                      : Icons.fullscreen,
                                  color: Colors.white),
                              onPressed: _toggleFullScreen),
                        ],
                      ),
                    ),
                    if (_isSpeedMenuVisible)
                      Positioned(
                        right: 14,
                        top: 46,
                        child: Container(
                          width: 116,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                              color: Colors.black87,
                              borderRadius: BorderRadius.circular(12)),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [2.0, 1.5, 1.25, 1.0, 0.75, 0.5]
                                .map((s) => ListTile(
                                      dense: true,
                                      title: Text(
                                          s == 1.0 ? "Normal" : "${s}x",
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 13)),
                                      onTap: () async {
                                        await _controller!.setPlaybackSpeed(s);
                                        setState(
                                            () => _isSpeedMenuVisible = false);
                                      },
                                    ))
                                .toList(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );

    if (_isFullScreen) {
      return Scaffold(
          backgroundColor: Colors.black, body: Center(child: videoContent));
    }

    return Scaffold(
      backgroundColor: backgroundLight,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                AspectRatio(aspectRatio: 16 / 9, child: videoContent),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 60),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.push(
                              context,
                              SmoothPageRoute(
                                  page: DescriptionPage(anime: widget.anime))),
                          child: Row(
                            children: [
                              Expanded(
                                  child: Text(episodeTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: textPrimary,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800))),
                              const Icon(Icons.arrow_forward_ios,
                                  color: textSecondary, size: 14),
                            ],
                          ),
                        ),
                        const Divider(color: borderLight, height: 26),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              height: 42,
                              decoration: luxuryCardDecoration(radius: 22),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => _toggleLike(true),
                                    icon: Icon(
                                        _userLikeStatus == 1
                                            ? Icons.thumb_up
                                            : Icons.thumb_up_alt_outlined,
                                        color: animeMxPurple,
                                        size: 18),
                                    label: Text("$_likeCount",
                                        style: const TextStyle(
                                            color: textPrimary,
                                            fontWeight: FontWeight.bold)),
                                  ),
                                  const VerticalDivider(
                                      color: borderLight, width: 1),
                                  IconButton(
                                    onPressed: () => _toggleLike(false),
                                    icon: Icon(
                                        _userLikeStatus == -1
                                            ? Icons.thumb_down
                                            : Icons.thumb_down_alt_outlined,
                                        color: textSecondary,
                                        size: 18),
                                  ),
                                ],
                              ),
                            ),
                            Row(children: [
                              ValueListenableBuilder<List<SavedEpisode>>(
                                valueListenable: myListNotifier,
                                builder: (context, savedList, child) {
                                  bool isSaved = savedList.any((item) =>
                                      item.anime.title == widget.anime.title);
                                  return IconButton(
                                    icon: Icon(
                                        isSaved
                                            ? Icons.bookmark
                                            : Icons.bookmark_border,
                                        color: isSaved
                                            ? animeMxPurple
                                            : textSecondary,
                                        size: 26),
                                    onPressed: _toggleSaveAnime,
                                  );
                                },
                              ),
                              IconButton(
                                  icon: CustomRatingStar(isRated: _hasUserRated),
                                  onPressed: _showRatingBottomSheet),
                              IconButton(
                                icon: const Icon(Icons.file_download_outlined,
                                    color: textSecondary, size: 26),
                                onPressed: () => _showInlineNotification(
                                    "Download Failed! Content restricted by owner.",
                                    true),
                              ),
                            ]),
                          ],
                        ),
                        const Divider(color: borderLight, height: 26),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Episode Lists",
                                style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900)),
                            PopupMenuButton<int>(
                              color: backgroundCards,
                              onOpened: () =>
                                  setState(() => _isSeasonMenuOpen = true),
                              onCanceled: () =>
                                  setState(() => _isSeasonMenuOpen = false),
                              onSelected: (val) {
                                setState(() => _isSeasonMenuOpen = false);
                                _changeSeason(val);
                              },
                              itemBuilder: (context) => widget.anime.seasonsList
                                  .asMap()
                                  .entries
                                  .map((e) => PopupMenuItem(
                                        value: e.key,
                                        child: Text(e.value.name.isEmpty
                                            ? "Season ${e.key + 1}"
                                            : e.value.name),
                                      ))
                                  .toList(),
                              child: Container(
                                height: 38,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: luxuryCardDecoration(radius: 10),
                                child: Row(children: [
                                  Text(
                                      widget.anime.seasonsList[_currentSeasonIndex]
                                              .name.isEmpty
                                          ? "Season ${_currentSeasonIndex + 1}"
                                          : widget
                                              .anime
                                              .seasonsList[_currentSeasonIndex]
                                              .name,
                                      style: const TextStyle(
                                          color: textPrimary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold)),
                                  const SizedBox(width: 6),
                                  Icon(
                                      _isSeasonMenuOpen
                                          ? Icons.keyboard_arrow_up
                                          : Icons.keyboard_arrow_down,
                                      color: textPrimary),
                                ]),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 5,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.78,
                          ),
                          itemCount: displayedEpisodes.length,
                          itemBuilder: (context, index) {
                            bool isActive = index == _currentEpisodeIndex;
                            String epId =
                                "${widget.anime.title}_${_currentSeasonIndex}_$index";
                            String formattedViews = formatViewsCount(
                                globalEpisodeViewsNotifier.value[epId] ?? 0);

                            return BouncingCard(
                              onTap: () => _changeEpisode(index),
                              child: Column(children: [
                                AspectRatio(
                                  aspectRatio: 1,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: isActive
                                          ? animeMxPurple
                                          : backgroundCards,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: isActive
                                              ? animeMxPurple
                                              : borderLight),
                                    ),
                                    child: Center(
                                      child: Text("${index + 1}",
                                          style: TextStyle(
                                              color: isActive
                                                  ? Colors.white
                                                  : textPrimary,
                                              fontSize: 17,
                                              fontWeight: FontWeight.w900)),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(formattedViews,
                                    style: const TextStyle(
                                        color: textSecondary,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold)),
                              ]),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (_inlineActionMsg.isNotEmpty)
              Positioned(
                  bottom: 16,
                  left: 16,
                  right: 16,
                  child: _buildInlineMessage()),
          ],
        ),
      ),
    );
  }
}
