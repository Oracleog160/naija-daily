import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'core/config.dart';
import 'core/theme.dart';
import 'i18n/app_strings.dart';
import 'models/models.dart';
import 'repositories/repositories.dart';
import 'services/ai_service.dart';
import 'services/auth_service.dart';
import 'services/preferences_service.dart';

// App-wide singletons, initialised in main(). Screens read data only
// through [repo]; they never query Supabase directly.
late final Repositories repo;
late final AuthService auth;
late final PreferencesService prefs;
final aiService = AiService();
final languageNotifier = ValueNotifier<String>('en');
final darkModeNotifier = ValueNotifier<bool>(false);

AppStrings get s => AppStrings(languageNotifier.value);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = PreferencesService();
  await prefs.init();
  languageNotifier.value =
      AppConfig.supportedLanguages.contains(prefs.language)
          ? prefs.language
          : 'en';
  darkModeNotifier.value = prefs.darkMode;

  SupabaseClient? client;
  if (AppConfig.hasBackend) {
    // Anon/publishable key only, via --dart-define. Never service_role.
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );
    client = Supabase.instance.client;
  }
  repo = Repositories(client);
  auth = AuthService(client);
  runApp(const NaijaDailyApp());
}

class NaijaDailyApp extends StatelessWidget {
  const NaijaDailyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: languageNotifier,
      builder: (_, __, ___) => ValueListenableBuilder<bool>(
        valueListenable: darkModeNotifier,
        builder: (_, dark, __) => MaterialApp(
          title: 'NAIJA DAILY',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          // Interface strings come from lib/i18n/app_strings.dart
          // (en/yo/ig/ha); framework locale stays en for date/number
          // formatting until human-reviewed ARB translations land.
          locale: const Locale('en'),
          supportedLocales: const [Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const SplashScreen(),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- helpers
void snack(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));

Future<bool> requireAuth(BuildContext context) async {
  if (auth.isSignedIn) return true;
  final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AuthScreen()));
  return ok == true && auth.isSignedIn;
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});
  final IconData icon;
  final String message;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
          ]),
        ),
      );
}

class BackendBanner extends StatelessWidget {
  const BackendBanner({super.key});
  @override
  Widget build(BuildContext context) {
    if (repo.configured) return const SizedBox.shrink();
    return MaterialBanner(
      leading: const Icon(Icons.cloud_off),
      content: Text(s.t('backend_off')),
      actions: [
        TextButton(
            onPressed: () =>
                ScaffoldMessenger.of(context).hideCurrentMaterialBanner(),
            child: const Text('OK')),
      ],
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});
  final PriceStatus status;
  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      PriceStatus.verified => (s.t('verified'), Colors.green),
      PriceStatus.communityReported => (s.t('community_reported'), Colors.blue),
      PriceStatus.pending => (s.t('pending'), Colors.orange),
      PriceStatus.rejected => (s.t('rejected'), Colors.red),
      PriceStatus.expired => (s.t('expired'), Colors.grey),
    };
    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      avatar: Icon(Icons.verified, size: 14, color: color),
      visualDensity: VisualDensity.compact,
    );
  }
}

class PriceTile extends StatelessWidget {
  const PriceTile({super.key, required this.report, this.isCheapest = false});
  final PriceReport report;
  final bool isCheapest;
  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: const CircleAvatar(child: Icon(Icons.storefront)),
          title: Text(
              '${report.productName ?? ''} — ${formatNaira(report.priceNgn)}'
              ' / ${report.quantity} ${report.unit}'),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(report.marketName ?? ''),
              if (report.submittedAt != null)
                Text('Reported ${report.submittedAt!.toLocal()}'
                    .split('.')
                    .first),
              Wrap(spacing: 6, children: [
                StatusChip(status: report.status),
                if (isCheapest)
                  Chip(
                      label: Text(s.t('cheapest'),
                          style: const TextStyle(fontSize: 11)),
                      avatar: const Icon(Icons.emoji_events, size: 14),
                      visualDensity: VisualDensity.compact),
              ]),
            ],
          ),
        ),
      );
}

// ------------------------------------------------------------------ splash
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => prefs.onboardingSeen
              ? const HomeShell()
              : const OnboardingScreen()));
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.green,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.flag_circle, size: 96, color: Colors.white),
            const SizedBox(height: 16),
            const Text('NAIJA DAILY',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.bold)),
            Text(s.t('tagline'),
                style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 24),
            const CircularProgressIndicator(color: Colors.white),
          ]),
        ),
      );
}

// -------------------------------------------------------------- onboarding
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  Future<void> _finish() async {
    await prefs.setOnboardingSeen();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeShell()));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      (Icons.price_check, s.t('pricecheck'), s.t('onboard1')),
      (Icons.work, '${s.t('jobs')} • ${s.t('services')}', s.t('onboard2')),
      (Icons.account_balance_wallet, s.t('budget'), s.t('onboard3')),
    ];
    return Scaffold(
      appBar: AppBar(actions: [
        TextButton(onPressed: _finish, child: Text(s.t('skip'))),
      ]),
      body: Column(children: [
        Expanded(
          child: PageView.builder(
            controller: _controller,
            itemCount: pages.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(pages[i].$1,
                        size: 110, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(height: 24),
                    Text(pages[i].$2,
                        style: Theme.of(context).textTheme.headlineSmall,
                        textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    Text(pages[i].$3, textAlign: TextAlign.center),
                  ]),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < pages.length; i++)
              Container(
                margin: const EdgeInsets.all(4),
                width: _page == i ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: _page == i
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: FilledButton(
            onPressed: () => _page == pages.length - 1
                ? _finish()
                : _controller.nextPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut),
            child: Text(
                _page == pages.length - 1 ? s.t('get_started') : s.t('next')),
          ),
        ),
      ]),
    );
  }
}

// -------------------------------------------------------------------- auth
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _signUp = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      if (_signUp) {
        final signedIn = await auth.signUp(
            email: _email.text,
            password: _password.text,
            displayName: _name.text);
        if (!mounted) return;
        snack(context,
            signedIn ? s.t('welcome') : 'Check your email to confirm your account, then sign in.');
        if (signedIn) Navigator.of(context).pop(true);
      } else {
        await auth.signIn(email: _email.text, password: _password.text);
        if (!mounted) return;
        Navigator.of(context).pop(true);
      }
    } on AuthException catch (e) {
      if (mounted) snack(context, e.message);
    } catch (e) {
      if (mounted) snack(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(_signUp ? s.t('sign_up') : s.t('sign_in'))),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          const BackendBanner(),
          const SizedBox(height: 12),
          Text(s.t('welcome'),
              style: Theme.of(context).textTheme.headlineSmall),
          Text(s.t('tagline')),
          const SizedBox(height: 20),
          Form(
            key: _form,
            child: Column(children: [
              if (_signUp) ...[
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                      labelText: 'Display name',
                      prefixIcon: Icon(Icons.person)),
                ),
                const SizedBox(height: 14),
              ],
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                    labelText: s.t('email'),
                    prefixIcon: const Icon(Icons.email)),
                validator: (v) =>
                    (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _password,
                obscureText: true,
                decoration: InputDecoration(
                    labelText: s.t('password'),
                    prefixIcon: const Icon(Icons.lock)),
                validator: (v) =>
                    (v == null || v.length < 6) ? 'At least 6 characters' : null,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const CircularProgressIndicator()
                    : Text(_signUp ? s.t('sign_up') : s.t('sign_in')),
              ),
            ]),
          ),
          TextButton(
            onPressed: () => setState(() => _signUp = !_signUp),
            child: Text(_signUp ? s.t('sign_in') : s.t('sign_up')),
          ),
          if (!_signUp)
            TextButton(
              onPressed: () async {
                if (!_email.text.contains('@')) {
                  snack(context, 'Enter your email first');
                  return;
                }
                try {
                  await auth.sendPasswordReset(_email.text);
                  if (mounted) snack(context, 'Password reset email sent');
                } catch (e) {
                  if (mounted) snack(context, '$e');
                }
              },
              child: const Text('Forgot password?'),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(s.t('continue_guest')),
          ),
        ]),
      );
}

// --------------------------------------------------------------- home shell
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(onExplore: () => setState(() => _tab = 1)),
      const ExploreScreen(),
      const SubmitPriceScreen(),
      const SavedScreen(),
      const ProfileScreen(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('NAIJA DAILY'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: s.t('notifications'),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const NotificationsScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: s.t('settings'),
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: Column(children: [
        const BackendBanner(),
        Expanded(child: screens[_tab]),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home), label: s.t('home')),
          NavigationDestination(
              icon: const Icon(Icons.explore), label: s.t('explore')),
          NavigationDestination(
              icon: const Icon(Icons.add_circle), label: s.t('submit')),
          NavigationDestination(
              icon: const Icon(Icons.bookmark), label: s.t('saved')),
          NavigationDestination(
              icon: const Icon(Icons.person), label: s.t('profile')),
        ],
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onExplore});
  final VoidCallback onExplore;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<PriceReport>> _latest;
  late Future<List<Category>> _categories;
  late Future<List<Map<String, dynamic>>> _ads;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _latest = repo.latestPrices();
    _categories = repo.productCategories();
    _ads = repo.activeAds('home');
  }

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final modules = <(IconData, String, Widget)>[
      (Icons.price_check, s.t('pricecheck'), const ExploreScreen()),
      (Icons.work, s.t('jobs'), const ModuleListScreen(kind: ModuleKind.jobs)),
      (Icons.handyman, s.t('services'),
          const ModuleListScreen(kind: ModuleKind.services)),
      (Icons.storefront, s.t('marketplace'),
          const ModuleListScreen(kind: ModuleKind.marketplace)),
      (Icons.account_balance_wallet, s.t('budget'), const BudgetScreen()),
      (Icons.smart_toy, s.t('ai'), const AiScreen()),
      (Icons.settings, s.t('settings'), const SettingsScreen()),
      (Icons.admin_panel_settings, s.t('admin'), const AdminScreen()),
    ];
    return RefreshIndicator(
      onRefresh: () async => setState(_reload),
      child: ListView(children: [
        Card(
          color: AppTheme.green,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.t('welcome'),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold)),
                  Text(s.t('tagline'),
                      style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 14),
                  InkWell(
                    onTap: widget.onExplore,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12)),
                      child: Row(children: [
                        const Icon(Icons.search, color: Colors.grey),
                        const SizedBox(width: 10),
                        Text(s.t('search_hint'),
                            style: const TextStyle(color: Colors.grey)),
                      ]),
                    ),
                  ),
                ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(s.t('categories'),
              style: Theme.of(context).textTheme.titleMedium),
        ),
        FutureBuilder<List<Category>>(
          future: _categories,
          builder: (_, snap) {
            final cats = snap.data ?? [];
            if (cats.isEmpty) return const SizedBox.shrink();
            return SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final c in cats)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                          label: Text(c.name), onPressed: widget.onExplore),
                    ),
                ],
              ),
            );
          },
        ),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          children: [
            for (final m in modules)
              InkWell(
                onTap: () => _open(m.$3),
                borderRadius: BorderRadius.circular(14),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                          radius: 24,
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .primaryContainer,
                          child: Icon(m.$1)),
                      const SizedBox(height: 6),
                      Text(m.$2,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: const TextStyle(fontSize: 11)),
                    ]),
              ),
          ],
        ),
        // Sponsored slot: renders only when a real, active ad row exists.
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _ads,
          builder: (_, snap) {
            final ads = snap.data ?? [];
            if (ads.isEmpty) return const SizedBox.shrink();
            final ad = ads.first;
            return Card(
              child: ListTile(
                leading: const Icon(Icons.campaign),
                title: Text('${ad['title'] ?? ''}'),
                subtitle: Text(s.t('sponsored')),
                trailing: const Icon(Icons.open_in_new),
                onTap: () {
                  final link = ad['link_url'] as String?;
                  if (link != null) launchUrl(Uri.parse(link));
                },
              ),
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(s.t('latest_prices'),
              style: Theme.of(context).textTheme.titleMedium),
        ),
        FutureBuilder<List<PriceReport>>(
          future: _latest,
          builder: (_, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()));
            }
            final prices = snap.data ?? [];
            if (prices.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: EmptyState(
                    icon: Icons.price_change_outlined,
                    message: s.t('no_prices')),
              );
            }
            return Column(
                children: [for (final p in prices) PriceTile(report: p)]);
          },
        ),
        const SizedBox(height: 24),
      ]),
    );
  }
}

// ----------------------------------------------------------------- explore
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _search = TextEditingController();
  late Future<List<Category>> _categories;
  late Future<List<Product>> _products;
  late Future<Set<String>> _savedIds;
  String? _categoryId;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _categories = repo.productCategories();
    _reload();
  }

  void _reload() {
    _products =
        repo.products(query: _search.text, categoryId: _categoryId);
    _savedIds = repo.savedProductIds();
  }

  @override
  void dispose() {
    _search.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _toggleSaved(Product p, bool saved) async {
    if (!await requireAuth(context)) return;
    try {
      await repo.setSaved(p.id, !saved);
      if (mounted) setState(_reload);
    } catch (e) {
      if (mounted) snack(context, '$e');
    }
  }

  void _showPrices(Product p) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        builder: (_, controller) => FutureBuilder<List<PriceReport>>(
          future: repo.pricesForProduct(p.id),
          builder: (_, snap) {
            final prices = snap.data ?? [];
            // Cheapest is judged only inside the same unit+quantity group.
            final cheapestByGroup = <String, num>{};
            for (final r in prices) {
              final cur = cheapestByGroup[r.comparisonKey];
              if (cur == null || r.priceNgn < cur) {
                cheapestByGroup[r.comparisonKey] = r.priceNgn;
              }
            }
            return ListView(controller: controller, children: [
              ListTile(
                title: Text('${p.name} (${p.defaultUnit})',
                    style: Theme.of(context).textTheme.titleLarge),
                subtitle: Text(p.categoryName ?? ''),
              ),
              if (snap.connectionState == ConnectionState.waiting)
                const Center(child: CircularProgressIndicator())
              else if (prices.isEmpty)
                EmptyState(
                    icon: Icons.price_change_outlined,
                    message: s.t('no_prices'))
              else
                for (final r in prices)
                  PriceTile(
                      report: r,
                      isCheapest:
                          cheapestByGroup[r.comparisonKey] == r.priceNgn),
              const SizedBox(height: 24),
            ]);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _search,
            decoration: InputDecoration(
                hintText: s.t('search_hint'),
                prefixIcon: const Icon(Icons.search)),
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 350),
                  () => setState(_reload));
            },
          ),
        ),
        FutureBuilder<List<Category>>(
          future: _categories,
          builder: (_, snap) {
            final cats = snap.data ?? [];
            return SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('All'),
                      selected: _categoryId == null,
                      onSelected: (_) => setState(() {
                        _categoryId = null;
                        _reload();
                      }),
                    ),
                  ),
                  for (final c in cats)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c.name),
                        selected: _categoryId == c.id,
                        onSelected: (_) => setState(() {
                          _categoryId = c.id;
                          _reload();
                        }),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        Expanded(
          child: FutureBuilder<List<Product>>(
            future: _products,
            builder: (_, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return EmptyState(
                    icon: Icons.error_outline, message: '${snap.error}');
              }
              final products = snap.data ?? [];
              if (products.isEmpty) {
                return EmptyState(
                    icon: Icons.search_off, message: s.t('no_prices'));
              }
              return FutureBuilder<Set<String>>(
                future: _savedIds,
                builder: (_, savedSnap) {
                  final saved = savedSnap.data ?? {};
                  return ListView.builder(
                    itemCount: products.length,
                    itemBuilder: (_, i) {
                      final p = products[i];
                      final isSaved = saved.contains(p.id);
                      return Card(
                        child: ListTile(
                          leading: p.imageUrl == null
                              ? const CircleAvatar(
                                  child: Icon(Icons.shopping_basket))
                              : CircleAvatar(
                                  backgroundImage:
                                      CachedNetworkImageProvider(p.imageUrl!)),
                          title: Text(p.name),
                          subtitle:
                              Text('${p.categoryName ?? ''} • ${p.defaultUnit}'),
                          trailing: IconButton(
                            icon: Icon(isSaved
                                ? Icons.bookmark
                                : Icons.bookmark_border),
                            onPressed: () => _toggleSaved(p, isSaved),
                          ),
                          onTap: () => _showPrices(p),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ]);
}

// ------------------------------------------------------------------ submit
class SubmitPriceScreen extends StatefulWidget {
  const SubmitPriceScreen({super.key});
  @override
  State<SubmitPriceScreen> createState() => _SubmitPriceScreenState();
}

class _SubmitPriceScreenState extends State<SubmitPriceScreen> {
  final _form = GlobalKey<FormState>();
  final _price = TextEditingController();
  final _quantity = TextEditingController(text: '1');
  final _unit = TextEditingController();
  final _note = TextEditingController();
  final _newMarket = TextEditingController();
  late Future<(List<Product>, List<Market>)> _catalog;
  Product? _product;
  Market? _market;
  bool _suggestMarket = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _catalog = () async {
      final results = await Future.wait([repo.products(), repo.markets()]);
      return (results[0] as List<Product>, results[1] as List<Market>);
    }();
  }

  @override
  void dispose() {
    for (final c in [_price, _quantity, _unit, _note, _newMarket]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate() || _product == null) return;
    if (!await requireAuth(context)) return;
    setState(() => _busy = true);
    try {
      final market = (_suggestMarket || _market == null)
          ? await repo.suggestMarket(_newMarket.text)
          : _market!;
      await repo.submitPrice(
        productId: _product!.id,
        marketId: market.id,
        priceNgn: num.parse(_price.text.replaceAll(',', '')),
        quantity: num.parse(_quantity.text),
        unit: _unit.text.trim(),
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      );
      if (!mounted) return;
      snack(context,
          'Thank you! Your price is ${s.t('pending').toLowerCase()} and will show with its label once reviewed.');
      _price.clear();
      _note.clear();
    } catch (e) {
      if (mounted) snack(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<(List<Product>, List<Market>)>(
        future: _catalog,
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final (products, markets) = snap.data ?? (<Product>[], <Market>[]);
          final suggesting = _suggestMarket || markets.isEmpty;
          if (products.isEmpty) {
            return EmptyState(
                icon: Icons.cloud_off, message: s.t('backend_off'));
          }
          return Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Text(s.t('submit_price'),
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text(s.t('no_prices')),
              const SizedBox(height: 18),
              DropdownButtonFormField<Product>(
                value: _product,
                decoration: InputDecoration(labelText: s.t('product')),
                items: [
                  for (final p in products)
                    DropdownMenuItem(
                        value: p, child: Text('${p.name} (${p.defaultUnit})')),
                ],
                onChanged: (p) => setState(() {
                  _product = p;
                  if (p != null) _unit.text = p.defaultUnit;
                }),
                validator: (v) => v == null ? 'Choose a product' : null,
              ),
              const SizedBox(height: 14),
              if (!suggesting)
                DropdownButtonFormField<Market>(
                  value: _market,
                  decoration: InputDecoration(labelText: s.t('market')),
                  items: [
                    for (final m in markets)
                      DropdownMenuItem(
                          value: m,
                          child: Text(m.cityName == null
                              ? m.name
                              : '${m.name}, ${m.cityName}')),
                  ],
                  onChanged: (m) => setState(() => _market = m),
                  validator: (v) =>
                      (!suggesting && v == null) ? 'Choose a market' : null,
                )
              else
                TextFormField(
                  controller: _newMarket,
                  decoration: InputDecoration(
                      labelText: '${s.t('market')} name',
                      helperText:
                          'New markets stay hidden until an admin verifies them.'),
                  validator: (v) => (suggesting &&
                          (v == null || v.trim().length < 3))
                      ? 'Enter the market name'
                      : null,
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Market not listed? Suggest it'),
                value: suggesting,
                onChanged: markets.isEmpty
                    ? null
                    : (v) => setState(() => _suggestMarket = v),
              ),
              Row(children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: s.t('price_ngn')),
                    validator: (v) {
                      final n = num.tryParse((v ?? '').replaceAll(',', ''));
                      return (n == null || n <= 0)
                          ? 'Enter the real price you saw'
                          : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _quantity,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: s.t('quantity')),
                    validator: (v) {
                      final n = num.tryParse(v ?? '');
                      return (n == null || n <= 0) ? 'Invalid' : null;
                    },
                  ),
                ),
              ]),
              const SizedBox(height: 14),
              TextFormField(
                controller: _unit,
                decoration: InputDecoration(
                    labelText: s.t('unit'),
                    helperText:
                        'e.g. paint bucket, derica, kg, bag, crate, litre'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter the unit' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _note,
                maxLines: 2,
                decoration: InputDecoration(labelText: s.t('note')),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _busy ? null : _submit,
                icon: const Icon(Icons.send),
                label: Text(s.t('send')),
              ),
            ]),
          );
        },
      );
}

// ------------------------------------------------------------------- saved
class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});
  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  late Future<List<Product>> _saved;
  @override
  void initState() {
    super.initState();
    _saved = repo.savedProducts();
  }

  @override
  Widget build(BuildContext context) {
    if (!auth.isSignedIn) {
      return EmptyState(
          icon: Icons.bookmark_border,
          message: '${s.t('no_saved')}\n${s.t('sign_in')}');
    }
    return RefreshIndicator(
      onRefresh: () async => setState(() => _saved = repo.savedProducts()),
      child: FutureBuilder<List<Product>>(
        future: _saved,
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data ?? [];
          if (items.isEmpty) {
            return ListView(children: [
              const SizedBox(height: 120),
              EmptyState(icon: Icons.bookmark_border, message: s.t('no_saved')),
            ]);
          }
          return ListView.builder(
            itemCount: items.length,
            itemBuilder: (_, i) {
              final p = items[i];
              return Card(
                child: ListTile(
                  leading:
                      const CircleAvatar(child: Icon(Icons.shopping_basket)),
                  title: Text(p.name),
                  subtitle: Text('${p.categoryName ?? ''} • ${p.defaultUnit}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.bookmark_remove),
                    onPressed: () async {
                      await repo.setSaved(p.id, false);
                      if (mounted) {
                        setState(() => _saved = repo.savedProducts());
                      }
                    },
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

// ----------------------------------------------------------------- profile
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<UserProfile?> _profile;
  @override
  void initState() {
    super.initState();
    _profile = repo.myProfile();
  }

  void _refresh() => setState(() => _profile = repo.myProfile());

  @override
  Widget build(BuildContext context) => ListView(children: [
        const SizedBox(height: 16),
        Center(
          child: CircleAvatar(
            radius: 42,
            child: Icon(auth.isSignedIn ? Icons.person : Icons.person_outline,
                size: 44),
          ),
        ),
        const SizedBox(height: 10),
        FutureBuilder<UserProfile?>(
          future: _profile,
          builder: (_, snap) {
            final p = snap.data;
            final name = p?.displayName ??
                auth.currentUser?.email ??
                s.t('continue_guest');
            return Column(children: [
              Text(name, style: Theme.of(context).textTheme.titleLarge),
              if (p != null) Chip(label: Text(p.role)),
            ]);
          },
        ),
        const SizedBox(height: 16),
        if (!auth.isSignedIn)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FilledButton(
              onPressed: () async {
                await requireAuth(context);
                if (mounted) _refresh();
              },
              child: Text('${s.t('sign_in')} / ${s.t('sign_up')}'),
            ),
          ),
        ListTile(
          leading: const Icon(Icons.bookmark),
          title: Text(s.t('saved')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SavedScreen())),
        ),
        ListTile(
          leading: const Icon(Icons.account_balance_wallet),
          title: Text(s.t('budget')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const BudgetScreen())),
        ),
        ListTile(
          leading: const Icon(Icons.notifications_outlined),
          title: Text(s.t('notifications')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => const NotificationsScreen())),
        ),
        ListTile(
          leading: const Icon(Icons.settings),
          title: Text(s.t('settings')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen())),
        ),
        ListTile(
          leading: const Icon(Icons.admin_panel_settings),
          title: Text(s.t('admin')),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminScreen())),
        ),
        ListTile(
          leading: const Icon(Icons.handyman),
          title: const Text('Oracle OG Pro Connect'),
          subtitle: const Text('Find artisans & services'),
          trailing: const Icon(Icons.open_in_new),
          onTap: () => launchUrl(Uri.parse(AppConfig.oracleOgUrl),
              mode: LaunchMode.externalApplication),
        ),
        if (auth.isSignedIn)
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: Text(s.t('sign_out')),
            onTap: () async {
              await auth.signOut();
              if (mounted) _refresh();
            },
          ),
      ]);
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(s.t('notifications'))),
        body: FutureBuilder<List<AppNotification>>(
          future: repo.myNotifications(),
          builder: (_, snap) {
            final items = snap.data ?? [];
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (items.isEmpty) {
              return EmptyState(
                  icon: Icons.notifications_none,
                  message: s.t('notifications'));
            }
            return ListView.builder(
              itemCount: items.length,
              itemBuilder: (_, i) => Card(
                child: ListTile(
                  leading: Icon(items[i].isRead
                      ? Icons.notifications_none
                      : Icons.notifications_active),
                  title: Text(items[i].title),
                  subtitle: Text(items[i].body ?? ''),
                ),
              ),
            );
          },
        ),
      );
}

// ------------------------------------------- jobs / services / marketplace
enum ModuleKind { jobs, services, marketplace }

class ModuleListScreen extends StatefulWidget {
  const ModuleListScreen({super.key, required this.kind});
  final ModuleKind kind;
  @override
  State<ModuleListScreen> createState() => _ModuleListScreenState();
}

class _ModuleListScreenState extends State<ModuleListScreen> {
  final _search = TextEditingController();
  late Future<List<Widget>> _cards;
  Timer? _debounce;

  String get _title => switch (widget.kind) {
        ModuleKind.jobs => s.t('jobs'),
        ModuleKind.services => s.t('services'),
        ModuleKind.marketplace => s.t('marketplace'),
      };

  String get _empty => switch (widget.kind) {
        ModuleKind.jobs => s.t('no_jobs'),
        ModuleKind.services => s.t('no_services'),
        ModuleKind.marketplace => s.t('no_listings'),
      };

  @override
  void initState() {
    super.initState();
    _cards = _load();
  }

  Future<List<Widget>> _load() async {
    final q = _search.text;
    switch (widget.kind) {
      case ModuleKind.jobs:
        return [
          for (final j in await repo.jobs(query: q))
            Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.work)),
                title: Text(j.title),
                subtitle: Text([
                  if (j.companyName != null) j.companyName!,
                  if (j.locationText != null) j.locationText!,
                  if (j.jobType != null) j.jobType!,
                  // Salary only when the employer actually stated it.
                  j.salaryMinNgn == null
                      ? '${s.t('not_stated')} salary'
                      : '${formatNaira(j.salaryMinNgn)}'
                          '${j.salaryMaxNgn == null ? '' : ' – ${formatNaira(j.salaryMaxNgn)}'}',
                ].join(' • ')),
                isThreeLine: true,
              ),
            ),
        ];
      case ModuleKind.services:
        return [
          for (final v in await repo.services(query: q))
            Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.handyman)),
                title: Text(v.title),
                subtitle: Text([
                  if (v.vendorName != null) v.vendorName!,
                  if (v.locationText != null) v.locationText!,
                  v.priceFromNgn == null
                      ? s.t('not_stated')
                      : 'From ${formatNaira(v.priceFromNgn)}',
                ].join(' • ')),
                isThreeLine: true,
              ),
            ),
        ];
      case ModuleKind.marketplace:
        return [
          for (final l in await repo.listings(query: q))
            Card(
              child: ListTile(
                leading: l.imageUrl == null
                    ? const CircleAvatar(child: Icon(Icons.storefront))
                    : CircleAvatar(
                        backgroundImage:
                            CachedNetworkImageProvider(l.imageUrl!)),
                title: Text(l.title),
                subtitle: Text([
                  formatNaira(l.priceNgn),
                  if (l.condition != null) l.condition!,
                  if (l.locationText != null) l.locationText!,
                ].join(' • ')),
              ),
            ),
        ];
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(_title)),
        body: Column(children: [
          const BackendBanner(),
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                  hintText: 'Search $_title…',
                  prefixIcon: const Icon(Icons.search)),
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 350),
                    () => setState(() => _cards = _load()));
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Widget>>(
              future: _cards,
              builder: (_, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final cards = snap.data ?? [];
                if (cards.isEmpty) {
                  return EmptyState(
                      icon: Icons.inbox_outlined, message: _empty);
                }
                return ListView(children: cards);
              },
            ),
          ),
        ]),
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: Text(s.t('submit')),
          onPressed: () async {
            // Posting flows land with vendor/employer onboarding; for now
            // route people to sign in and explain moderation honestly.
            if (!await requireAuth(context)) return;
            if (!mounted) return;
            showDialog<void>(
              context: context,
              builder: (_) => AlertDialog(
                title: Text('Post to $_title'),
                content: const Text(
                    'Posting opens after vendor/employer verification. '
                    'Every post is reviewed before it appears publicly — '
                    'no fake jobs, services or listings.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('OK')),
                ],
              ),
            );
          },
        ),
      );
}

// ------------------------------------------------------------------ budget
class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});
  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  late Future<List<BudgetEntry>> _entries;
  final List<BudgetEntry> _local = []; // guest mode, device-memory only

  @override
  void initState() {
    super.initState();
    _entries = repo.budgetEntries();
  }

  void _reload() => setState(() => _entries = repo.budgetEntries());

  Future<void> _add() async {
    final title = TextEditingController();
    final amount = TextEditingController();
    var kind = 'expense';
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (_, setLocal) => AlertDialog(
          title: Text(s.t('add_entry')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'income', label: Text(s.t('income'))),
                ButtonSegment(value: 'expense', label: Text(s.t('expense'))),
              ],
              selected: {kind},
              onSelectionChanged: (v) => setLocal(() => kind = v.first),
            ),
            const SizedBox(height: 14),
            TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Title')),
            const SizedBox(height: 14),
            TextField(
              controller: amount,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: s.t('price_ngn')),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(s.t('add_entry'))),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final value = num.tryParse(amount.text.replaceAll(',', ''));
    if (title.text.trim().isEmpty || value == null || value <= 0) {
      if (mounted) snack(context, 'Enter a title and a valid amount');
      return;
    }
    final entry = BudgetEntry(
        kind: kind, title: title.text.trim(), amountNgn: value,
        entryDate: DateTime.now());
    try {
      if (auth.isSignedIn) {
        await repo.addBudgetEntry(entry);
        if (mounted) _reload();
      } else {
        setState(() => _local.insert(0, entry));
      }
    } catch (e) {
      if (mounted) snack(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(s.t('budget'))),
        body: FutureBuilder<List<BudgetEntry>>(
          future: _entries,
          builder: (_, snap) {
            final entries =
                auth.isSignedIn ? (snap.data ?? []) : _local;
            final income = entries
                .where((e) => e.kind == 'income')
                .fold<num>(0, (a, e) => a + e.amountNgn);
            final expense = entries
                .where((e) => e.kind == 'expense')
                .fold<num>(0, (a, e) => a + e.amountNgn);
            return ListView(children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Icon(Icons.lock_outline, size: 18),
                          const SizedBox(width: 8),
                          Expanded(child: Text(s.t('budget_private'))),
                        ]),
                        const SizedBox(height: 14),
                        Text('${s.t('income')}: ${formatNaira(income)}'),
                        Text('${s.t('expense')}: ${formatNaira(expense)}'),
                        Text(
                          'Balance: ${formatNaira(income - expense)}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (!auth.isSignedIn)
                          TextButton(
                            onPressed: () async {
                              if (await requireAuth(context) && mounted) {
                                _reload();
                              }
                            },
                            child: Text(
                                '${s.t('sign_in')} to save your budget'),
                          ),
                      ]),
                ),
              ),
              if (entries.isEmpty)
                EmptyState(
                    icon: Icons.account_balance_wallet_outlined,
                    message: s.t('add_entry'))
              else
                for (final e in entries)
                  Card(
                    child: ListTile(
                      leading: Icon(
                        e.kind == 'income'
                            ? Icons.arrow_downward
                            : Icons.arrow_upward,
                        color:
                            e.kind == 'income' ? Colors.green : Colors.red,
                      ),
                      title: Text(e.title),
                      subtitle: Text(e.category ?? ''),
                      trailing: Text(
                          '${e.kind == 'income' ? '+' : '-'}${formatNaira(e.amountNgn)}'),
                      onLongPress: e.id == null
                          ? null
                          : () async {
                              await repo.deleteBudgetEntry(e.id!);
                              if (mounted) _reload();
                            },
                    ),
                  ),
            ]);
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _add,
          icon: const Icon(Icons.add),
          label: Text(s.t('add_entry')),
        ),
      );
}

// ---------------------------------------------------------------------- AI
class AiScreen extends StatefulWidget {
  const AiScreen({super.key});
  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  final _input = TextEditingController();
  final List<(bool, String)> _messages = []; // (isUser, text)
  bool _busy = false;

  Future<void> _send() async {
    final q = _input.text.trim();
    if (q.isEmpty || _busy) return;
    setState(() {
      _messages.add((true, q));
      _input.clear();
      _busy = true;
    });
    final answer = await aiService.ask(q,
        notConnectedMessage: s.t('ai_not_connected'));
    if (!mounted) return;
    setState(() {
      _messages.add((false, answer));
      _busy = false;
    });
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(s.t('ai'))),
        body: Column(children: [
          MaterialBanner(
            leading: const Icon(Icons.info_outline),
            content: Text(s.t('ai_disclaimer')),
            actions: const [SizedBox.shrink()],
          ),
          Expanded(
            child: _messages.isEmpty
                ? EmptyState(icon: Icons.smart_toy_outlined, message: s.t('ai'))
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length,
                    itemBuilder: (_, i) {
                      final (isUser, text) = _messages[i];
                      return Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.all(12),
                          constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.8),
                          decoration: BoxDecoration(
                            color: isUser
                                ? Theme.of(context).colorScheme.primaryContainer
                                : Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!isUser)
                                  const Text('AI',
                                      style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold)),
                                Text(text),
                              ]),
                        ),
                      );
                    },
                  ),
          ),
          if (_busy) const LinearProgressIndicator(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    decoration: InputDecoration(hintText: s.t('ask_ai')),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                    onPressed: _send, icon: const Icon(Icons.send)),
              ]),
            ),
          ),
        ]),
      );
}

// ---------------------------------------------------------------- settings
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(s.t('settings'))),
        body: ListView(children: [
          const BackendBanner(),
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(s.t('language')),
            subtitle: Text(AppStrings.languageNames[languageNotifier.value] ??
                'English'),
          ),
          for (final entry in AppStrings.languageNames.entries)
            RadioListTile<String>(
              value: entry.key,
              groupValue: languageNotifier.value,
              title: Text(entry.value),
              onChanged: (v) async {
                if (v == null) return;
                languageNotifier.value = v;
                await prefs.setLanguage(v);
                if (auth.isSignedIn) {
                  try {
                    await repo.updateMyProfile(language: v);
                  } catch (_) {
                    // Local preference already saved; sync retries later.
                  }
                }
              },
            ),
          const Divider(),
          ValueListenableBuilder<bool>(
            valueListenable: darkModeNotifier,
            builder: (_, dark, __) => SwitchListTile(
              secondary: const Icon(Icons.dark_mode),
              title: Text(s.t('dark_mode')),
              value: dark,
              onChanged: (v) async {
                darkModeNotifier.value = v;
                await prefs.setDarkMode(v);
              },
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.notifications),
            title: Text(s.t('notifications')),
            value: prefs.notifications,
            onChanged: (v) async {
              await prefs.setNotifications(v);
              // Rebuild this screen to reflect the toggle.
              (context as Element).markNeedsBuild();
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(s.t('about')),
            subtitle: const Text(
                'NAIJA DAILY by ORACLE OG PROCONNECT HUB\nOne App. Everyday Solutions.'),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'NAIJA DAILY',
              applicationVersion: '0.2.0',
              children: [Text(s.t('no_prices'))],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy'),
            subtitle: Text(s.t('budget_private')),
          ),
        ]),
      );
}

// ------------------------------------------------------------------- admin
/// Admin placeholder: real moderation queue for pending prices, gated by
/// the signed-in profile's role. RLS enforces the same rule server-side,
/// so this screen grants nothing by itself.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late Future<UserProfile?> _profile;
  late Future<List<PriceReport>> _pending;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _profile = repo.myProfile();
    _pending = repo.pendingPrices();
  }

  Future<void> _moderate(PriceReport r, PriceStatus decision) async {
    try {
      await repo.moderatePrice(r.id, decision);
      if (mounted) {
        snack(context, '${r.productName ?? 'Price'} → ${decision.dbValue}');
        setState(_reload);
      }
    } catch (e) {
      if (mounted) snack(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(s.t('admin'))),
        body: FutureBuilder<UserProfile?>(
          future: _profile,
          builder: (_, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final profile = snap.data;
            if (profile == null || !profile.isModerator) {
              return EmptyState(
                  icon: Icons.admin_panel_settings_outlined,
                  message: s.t('admin_only'));
            }
            return FutureBuilder<List<PriceReport>>(
              future: _pending,
              builder: (_, pendingSnap) {
                final items = pendingSnap.data ?? [];
                return RefreshIndicator(
                  onRefresh: () async => setState(_reload),
                  child: ListView(children: [
                    ListTile(
                      title: Text('${s.t('pending')} (${items.length})'),
                      subtitle: const Text(
                          'Jobs, services, listings and market suggestions '
                          'join this queue as those posting flows open.'),
                    ),
                    if (items.isEmpty)
                      EmptyState(
                          icon: Icons.task_alt, message: s.t('pending'))
                    else
                      for (final r in items)
                        Card(
                          child: Column(children: [
                            PriceTile(report: r),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () =>
                                      _moderate(r, PriceStatus.rejected),
                                  child: Text(s.t('reject')),
                                ),
                                TextButton(
                                  onPressed: () => _moderate(
                                      r, PriceStatus.communityReported),
                                  child: Text(s.t('community_reported')),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      _moderate(r, PriceStatus.verified),
                                  child: Text(s.t('approve')),
                                ),
                                const SizedBox(width: 8),
                              ],
                            ),
                          ]),
                        ),
                  ]),
                );
              },
            );
          },
        ),
      );
}
