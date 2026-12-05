import 'dart:async';
import 'package:flutter/material.dart';
import 'api.dart';
import 'app_settings.dart';
import 'feature_screens.dart';

String titleOf(Json r) =>
    (r['salon_name'] ??
            r['service_name'] ??
            r['job_title'] ??
            r['title'] ??
            r['name'] ??
            (r['user'] is Map ? (r['user'] as Map)['name'] : null) ??
            r['category_name'] ??
            r['booking_status'] ??
            r['status'] ??
            'Record ${r['id'] ?? ''}')
        .toString();
String subOf(Json r) =>
    (r['address'] ??
            r['description'] ??
            r['email'] ??
            r['booking_date'] ??
            r['message'] ??
            r['position'] ??
            '')
        .toString();

String? salonImageUrl(Json salon) =>
    api.imageUrl(salon['cover_image'], salon['logo']);

String? serviceImageUrl(Json service) {
  final imageRows = service['images'];
  final firstImage =
      imageRows is List && imageRows.isNotEmpty && imageRows.first is Map
      ? (imageRows.first as Map)['image_path']
      : null;
  final imageValue =
      [
        service['image'],
        service['service_image'],
        service['image_url'],
        service['image_path'],
        firstImage,
      ].firstWhere(
        (value) => value != null && value.toString().trim().isNotEmpty,
        orElse: () => null,
      );
  return api.imageUrl(imageValue);
}

Widget beautyImagePlaceholder(BuildContext context, {double iconSize = 42}) =>
    Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.spa_outlined,
          size: iconSize,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
void notice(BuildContext c, String s) {
  if (c.mounted)
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(s)));
}

Future<bool> perform(BuildContext c, Future<void> Function() f) async {
  try {
    await f();
    notice(c, api.demo ? 'Saved in preview only' : 'Success');
    return true;
  } catch (e) {
    notice(c, e.toString());
    return false;
  }
}

class AuthPage extends StatefulWidget {
  final VoidCallback onChange;
  const AuthPage({super.key, required this.onChange});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final email = TextEditingController(),
      password = TextEditingController(),
      name = TextEditingController(),
      phone = TextEditingController(),
      telegramChatId = TextEditingController(),
      otpCode = TextEditingController();
  bool register = false,
      telegramSignup = false,
      telegramLogin = false,
      busy = false,
      hide = true,
      otpSent = false;
  @override
  void dispose() {
    for (final c in [email, password, name, phone, telegramChatId, otpCode]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> sendRegistrationCode() async {
    try {
      await api.request('POST', 'otp/send', {
        'telegram_chat_id': telegramChatId.text.trim(),
        'purpose': 'register',
      });
      if (mounted) setState(() => otpSent = true);
      if (mounted) notice(context, tr('Verification code sent to Telegram.'));
    } catch (e) {
      if (mounted) notice(context, e.toString());
    }
  }

  Future<void> sendTelegramLoginCode() async {
    if (telegramChatId.text.trim().isEmpty) {
      notice(context, tr('Enter your Telegram chat ID first.'));
      return;
    }
    try {
      await api.request('POST', 'otp/send', {
        'telegram_chat_id': telegramChatId.text.trim(),
        'purpose': 'telegram_login',
      });
      if (mounted) setState(() => otpSent = true);
      if (mounted) {
        notice(
          context,
          tr('If your account is linked, a sign-in code was sent to Telegram.'),
        );
      }
    } catch (e) {
      if (mounted) notice(context, e.toString());
    }
  }

  Future<void> submit() async {
    if ((register && telegramSignup || !register && telegramLogin) &&
        telegramChatId.text.trim().isEmpty) {
      notice(context, tr('Enter your Telegram chat ID first.'));
      return;
    }
    if ((register && telegramSignup || !register && telegramLogin) &&
        otpCode.text.trim().length != 6) {
      notice(context, tr('Enter the 6-digit Telegram code.'));
      return;
    }
    if ((register && !telegramSignup || !register && !telegramLogin) &&
        email.text.trim().isEmpty) {
      notice(context, tr('Enter your email first.'));
      return;
    }
    if (!register && !telegramLogin && password.text.isEmpty) {
      notice(context, tr('Enter your password.'));
      return;
    }
    if (register && !telegramSignup && password.text.length < 8) {
      notice(context, tr('Password must be at least 8 characters.'));
      return;
    }
    setState(() => busy = true);
    try {
      if (register) {
        await api.register({
          'method': telegramSignup ? 'telegram' : 'email',
          'name': name.text,
          if (phone.text.trim().isNotEmpty) 'phone': phone.text.trim(),
          if (telegramSignup) ...{
            'telegram_chat_id': telegramChatId.text.trim(),
            'otp_code': otpCode.text.trim(),
          } else ...{
            'email': email.text.trim(),
            'password': password.text,
            'password_confirmation': password.text,
          },
        });
      } else if (telegramLogin) {
        await api.loginWithTelegram(
          telegramChatId.text.trim(),
          otpCode.text.trim(),
        );
      } else {
        await api.login(email.text.trim(), password.text);
      }
      widget.onChange();
    } catch (e) {
      notice(context, e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 28),
          const Icon(Icons.spa_rounded, size: 64, color: Color(0xff1687d9)),
          const Center(
            child: Text(
              'Glowly',
              style: TextStyle(
                fontSize: 38,
                fontWeight: FontWeight.w800,
                color: Color(0xff1687d9),
              ),
            ),
          ),
          const Center(child: Text('Beauty starts with you')),
          const SizedBox(height: 32),
          Text(
            tr(register ? 'Create account' : 'Welcome back'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          if (register) ...[
            Text(tr('Choose how you want to create your account.')),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text(tr('Email')),
                  selected: !telegramSignup,
                  onSelected: (_) => setState(() {
                    telegramSignup = false;
                    otpSent = false;
                    otpCode.clear();
                  }),
                ),
                ChoiceChip(
                  label: Text(tr('Telegram')),
                  selected: telegramSignup,
                  onSelected: (_) => setState(() {
                    telegramSignup = true;
                    otpSent = false;
                    otpCode.clear();
                  }),
                ),
              ],
            ),
            field(name, 'Full name'),
            field(phone, 'Phone'),
            if (telegramSignup) ...[
              field(telegramChatId, 'Telegram chat ID'),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  tr('Start the Glowly Telegram bot before requesting a code.'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              OutlinedButton.icon(
                onPressed: busy || otpSent ? null : sendRegistrationCode,
                icon: const Icon(Icons.send_to_mobile_outlined),
                label: Text(tr('Send Telegram code')),
              ),
              if (otpSent) field(otpCode, '6-digit Telegram code'),
            ] else ...[
              field(email, 'Email'),
              field(password, 'Password', obscure: true),
            ],
          ] else ...[
            if (telegramLogin) ...[
              field(telegramChatId, 'Telegram chat ID'),
              Text(
                tr(
                  'A one-time sign-in code will be sent to your Telegram account.',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              OutlinedButton.icon(
                onPressed: busy || otpSent ? null : sendTelegramLoginCode,
                icon: const Icon(Icons.send_to_mobile_outlined),
                label: Text(tr('Send Telegram sign-in code')),
              ),
              if (otpSent) field(otpCode, '6-digit Telegram code'),
            ] else ...[
              field(email, 'Email'),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: password,
                  obscureText: hide,
                  decoration: InputDecoration(
                    labelText: tr('Password'),
                    suffixIcon: IconButton(
                      icon: Icon(
                        hide ? Icons.visibility : Icons.visibility_off,
                      ),
                      onPressed: () => setState(() => hide = !hide),
                    ),
                  ),
                ),
              ),
            ],
          ],
          FilledButton(
            onPressed: busy ? null : submit,
            child: Text(
              tr(
                busy
                    ? 'Connecting…'
                    : register
                    ? 'Register'
                    : telegramLogin
                    ? 'Sign in with Telegram'
                    : 'Sign in',
              ),
            ),
          ),
          TextButton(
            onPressed: () => setState(() {
              register = !register;
              telegramSignup = false;
              telegramLogin = false;
              otpSent = false;
              otpCode.clear();
            }),
            child: Text(
              tr(register ? 'Already have an account?' : 'Create an account'),
            ),
          ),
          if (!register)
            TextButton(
              onPressed: () => setState(() {
                telegramLogin = !telegramLogin;
                otpSent = false;
                otpCode.clear();
                telegramChatId.clear();
              }),
              child: Text(
                tr(
                  telegramLogin
                      ? 'Use email and password'
                      : 'Sign in with Telegram',
                ),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const TelegramPasswordResetPage(),
              ),
            ),
            child: Text(tr('Forgot password?')),
          ),
          const Divider(),
          OutlinedButton.icon(
            onPressed: () async {
              final c = TextEditingController(text: api.baseUrl);
              final value = await showDialog<String>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('API URL'),
                  content: TextField(controller: c),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, c.text),
                      child: Text(tr('Save')),
                    ),
                  ],
                ),
              );
              if (value != null) {
                await api.setUrl(value);
              }
              c.dispose();
            },
            icon: const Icon(Icons.settings),
            label: Text(tr('API settings')),
          ),
          const SizedBox(height: 12),
          const SettingsControls(),
        ],
      ),
    ),
  );
}

Widget field(TextEditingController c, String label, {bool obscure = false}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        obscureText: obscure,
        decoration: InputDecoration(labelText: tr(label)),
      ),
    );

class TelegramPasswordResetPage extends StatefulWidget {
  const TelegramPasswordResetPage({super.key});
  @override
  State<TelegramPasswordResetPage> createState() =>
      _TelegramPasswordResetPageState();
}

class _TelegramPasswordResetPageState extends State<TelegramPasswordResetPage> {
  final email = TextEditingController(),
      code = TextEditingController(),
      password = TextEditingController(),
      confirmation = TextEditingController();
  bool sent = false, verified = false, busy = false;
  @override
  void dispose() {
    email.dispose();
    code.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    try {
      await api.request('POST', 'otp/send', {
        'email': email.text.trim(),
        'purpose': 'password_reset',
      });
      if (mounted)
        setState(() {
          sent = true;
          verified = false;
        });
      if (mounted)
        notice(
          context,
          tr(
            'If the account details match, a verification code has been sent.',
          ),
        );
    } catch (e) {
      if (mounted) notice(context, e.toString());
    }
  }

  Future<void> _verifyCode() async {
    try {
      await api.request('POST', 'otp/verify', {
        'email': email.text.trim(),
        'otp_code': code.text.trim(),
        'purpose': 'password_reset',
      });
      if (mounted) setState(() => verified = true);
      if (mounted) notice(context, tr('Telegram code verified.'));
    } catch (e) {
      if (mounted) notice(context, e.toString());
    }
  }

  Future<void> _resetPassword() async {
    if (password.text.length < 8 || password.text != confirmation.text) {
      notice(
        context,
        tr('Use at least 8 characters and make both new passwords match.'),
      );
      return;
    }
    setState(() => busy = true);
    try {
      await api.request('POST', 'password/reset', {
        'email': email.text.trim(),
        'otp_code': code.text.trim(),
        'password': password.text,
        'password_confirmation': confirmation.text,
      });
      if (mounted) {
        notice(
          context,
          tr('Password updated. Sign in with your new password.'),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) notice(context, e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('Reset password'))),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          tr(
            'A code will be sent to the Telegram chat already linked to your account.',
          ),
        ),
        field(email, 'Email'),
        OutlinedButton.icon(
          onPressed: sent ? null : _sendCode,
          icon: const Icon(Icons.send_to_mobile_outlined),
          label: Text(tr('Send Telegram code')),
        ),
        if (sent) ...[
          field(code, 'Verification code'),
          FilledButton.tonal(
            onPressed: verified ? null : _verifyCode,
            child: Text(tr(verified ? 'Verified' : 'Verify code')),
          ),
        ],
        if (verified) ...[
          field(password, 'New password', obscure: true),
          field(confirmation, 'Confirm new password', obscure: true),
          FilledButton(
            onPressed: busy ? null : _resetPassword,
            child: Text(tr('Update password')),
          ),
        ],
      ],
    ),
  );
}

class Entry {
  final String title, path;
  final IconData icon;
  const Entry(this.title, this.path, this.icon);
}

const salons = Entry('Salons', 'salons', Icons.spa_outlined),
    nearbySalons = Entry('Nearby salons', 'nearby-salons', Icons.map_outlined),
    bookings = Entry('Bookings', 'bookings', Icons.calendar_month_outlined),
    jobs = Entry('Jobs', 'jobs', Icons.work_outline),
    profile = Entry('Profile', 'profile', Icons.person_outline),
    home = Entry('Home', 'home', Icons.home_outlined);

class Shell extends StatefulWidget {
  final VoidCallback onChange;
  const Shell({super.key, required this.onChange});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int index = 0;
  List<Entry> get tabs => switch (api.role) {
    'staff' => [
      home,
      bookings,
      const Entry('Attendance', 'attendance', Icons.qr_code_scanner),
      const Entry('Schedule', 'manage/schedules', Icons.schedule),
      profile,
    ],
    'job_seeker' => [
      home,
      jobs,
      const Entry(
        'Applications',
        'manage/applications',
        Icons.assignment_outlined,
      ),
      profile,
    ],
    'salon_owner' || 'administrator' => [
      home,
      bookings,
      const Entry('Attendance QR', 'attendance-qr', Icons.qr_code),
      jobs,
      profile,
    ],
    _ => [
      home,
      const Entry('Explore', 'services', Icons.content_cut_outlined),
      nearbySalons,
      bookings,
      profile,
    ],
  };
  @override
  Widget build(BuildContext context) {
    final list = tabs;
    final e = list[index];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          e.path == 'home' ? 'Glowly' : tr(e.title),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (api.role == 'customer')
            IconButton(
              tooltip: tr('Favorites'),
              onPressed: () => open(
                context,
                const Entry('Favorites', 'favorites', Icons.favorite_outline),
              ),
              icon: const Icon(Icons.favorite_outline),
            ),
          IconButton(
            onPressed: () => open(
              context,
              const Entry(
                'Notifications',
                'notifications',
                Icons.notifications_none,
              ),
            ),
            icon: const Icon(Icons.notifications_none),
          ),
        ],
      ),
      body: Column(
        children: [
          if (api.demo)
            Material(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Center(
                  child: Text(tr('OFFLINE PREVIEW · sample data only')),
                ),
              ),
            ),
          Expanded(
            child: e.path == 'home'
                ? Dashboard(onChange: widget.onChange)
                : e.path == 'profile'
                ? Profile(onChange: widget.onChange)
                : e.path == 'services'
                ? const ServicesBrowsePage()
                : e.path == 'nearby-salons'
                ? NearbySalonsPage(
                    onSalonTap: (salon) => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SalonDetailPage(salon: salon),
                      ),
                    ),
                  )
                : e.path == 'attendance'
                ? const AttendanceScanPage()
                : e.path == 'attendance-qr'
                ? const AttendanceQrPage()
                : ResourcePage(key: ValueKey(e.path), entry: e),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: list
            .map(
              (e) =>
                  NavigationDestination(icon: Icon(e.icon), label: tr(e.title)),
            )
            .toList(),
      ),
    );
  }
}

void open(BuildContext c, Entry e) => Navigator.push(
  c,
  MaterialPageRoute(
    builder: (_) => switch (e.path) {
      'favorites' => const FavoritesPage(),
      'services' => const ServicesBrowsePage(),
      'nearby-salons' => NearbySalonsPage(
        onSalonTap: (salon) => Navigator.push(
          c,
          MaterialPageRoute(builder: (_) => SalonDetailPage(salon: salon)),
        ),
      ),
      'attendance' => const AttendanceScanPage(),
      'attendance-qr' => const AttendanceQrPage(),
      _ => Scaffold(
        appBar: AppBar(title: Text(tr(e.title))),
        body: ResourcePage(entry: e),
      ),
    },
  ),
);
List<Entry> features() => switch (api.role) {
  'staff' => [
    bookings,
    const Entry('Attendance', 'attendance', Icons.qr_code_scanner),
    const Entry('Schedules', 'manage/schedules', Icons.schedule),
    const Entry('Leave requests', 'manage/leaves', Icons.event_busy),
  ],
  'job_seeker' => [
    jobs,
    const Entry('Applications', 'manage/applications', Icons.assignment),
    const Entry('Notifications', 'notifications', Icons.notifications_none),
  ],
  'salon_owner' || 'administrator' => [
    bookings,
    const Entry('Attendance QR', 'attendance-qr', Icons.qr_code),
    if (api.role == 'salon_owner')
      const Entry('Manage salons', 'manage/salons', Icons.store),
    const Entry('Services', 'manage/services', Icons.content_cut),
    const Entry('Staff', 'manage/staff', Icons.groups),
    Entry(
      'Categories',
      api.role == 'administrator' ? 'manage/categories' : 'categories',
      Icons.category,
    ),
    const Entry('Jobs', 'manage/jobs', Icons.work),
    if (api.role == 'administrator')
      const Entry('Applications', 'manage/applications', Icons.assignment),
    const Entry('Leave requests', 'manage/leaves', Icons.event_busy),
    const Entry('Payments', 'payments', Icons.payments),
    const Entry('Promotions', 'manage/promotions', Icons.local_offer),
    if (api.role == 'administrator')
      const Entry('Users', 'admin/users', Icons.people),
    if (api.role == 'administrator')
      const Entry('Salon approvals', 'manage/salons', Icons.verified),
  ],
  _ => [
    salons,
    nearbySalons,
    const Entry('Services', 'services', Icons.content_cut),
    const Entry('Categories', 'categories', Icons.category),
    bookings,
    const Entry('Payments', 'payments', Icons.payments_outlined),
    jobs,
    const Entry('Promotions', 'promotions', Icons.local_offer),
  ],
};

class Dashboard extends StatelessWidget {
  final VoidCallback onChange;
  const Dashboard({super.key, required this.onChange});
  @override
  Widget build(BuildContext context) => api.role == 'customer'
      ? const CustomerDiscoveryPage()
      : ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              '${tr('Hello')}, ${api.user['name'] ?? 'there'}',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(api.role.replaceAll('_', ' ')),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xff087dce), Color(0xff66bdf4)],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.auto_awesome, color: Colors.white, size: 38),
                  const SizedBox(height: 15),
                  Text(
                    tr('Find your glow'),
                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    tr('Beauty, bookings & opportunities'),
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              tr('Explore Glowly'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.4,
              children: features()
                  .map(
                    (e) => Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => open(context, e),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              e.icon,
                              size: 32,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(height: 8),
                            Text(tr(e.title), textAlign: TextAlign.center),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        );
}

class CustomerDiscoveryPage extends StatefulWidget {
  const CustomerDiscoveryPage({super.key});

  @override
  State<CustomerDiscoveryPage> createState() => _CustomerDiscoveryPageState();
}

class _CustomerDiscoveryPageState extends State<CustomerDiscoveryPage> {
  late Future<List<List<Json>>> data;
  String query = '';
  String? categoryId;

  @override
  void initState() {
    super.initState();
    data = _load();
  }

  Future<List<List<Json>>> _load() => Future.wait([
    api.list('salons'),
    api.list('services'),
    api.list('categories'),
  ]);

  void _openSalon(Json salon) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => SalonDetailPage(salon: salon)),
  );

  void _openService(Json service) => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => BookingForm(record: service, isSalon: false),
    ),
  );

  Widget _sectionHeading(String title, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        TextButton(onPressed: onTap, child: Text(tr('See all'))),
      ],
    ),
  );

  Widget _categoryChip(Json category) {
    final selected = categoryId == category['id'].toString();
    final image = api.imageUrl(category['image']);
    return SizedBox(
      width: 94,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(
          () => categoryId = selected ? null : category['id'].toString(),
        ),
        child: Column(
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: selected
                    ? Border.all(
                        color: Theme.of(context).colorScheme.primary,
                        width: 2,
                      )
                    : null,
              ),
              clipBehavior: Clip.antiAlias,
              child: image == null
                  ? beautyImagePlaceholder(context, iconSize: 30)
                  : Image.network(
                      image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          beautyImagePlaceholder(context, iconSize: 30),
                    ),
            ),
            const SizedBox(height: 6),
            Text(
              '${category['name'] ?? category['category_name'] ?? tr('Beauty')}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _salonCard(Json salon) => SizedBox(
    width: 230,
    child: Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openSalon(salon),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                SizedBox(
                  height: 132,
                  width: double.infinity,
                  child: salonImageUrl(salon) == null
                      ? beautyImagePlaceholder(context)
                      : Image.network(
                          salonImageUrl(salon)!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              beautyImagePlaceholder(context),
                        ),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: Material(
                    color: Theme.of(context).colorScheme.surface,
                    shape: const CircleBorder(),
                    child: FavoriteSalonButton(salonId: salon['id']),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleOf(salon),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${salon['city'] ?? salon['address'] ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _serviceCard(Json service) => SizedBox(
    width: 205,
    child: Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openService(service),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              height: 120,
              child: serviceImageUrl(service) == null
                  ? beautyImagePlaceholder(context)
                  : Image.network(
                      serviceImageUrl(service)!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          beautyImagePlaceholder(context),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleOf(service),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${service['description'] ?? ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    [
                      if (service['price'] != null) '\$${service['price']}',
                      if (service['duration'] != null)
                        '${service['duration']} min',
                    ].join(' · '),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<List<List<Json>>>(
    future: data,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${snapshot.error}', textAlign: TextAlign.center),
              TextButton(
                onPressed: () => setState(() => data = _load()),
                child: Text(tr('Retry')),
              ),
            ],
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final allSalons = snapshot.data![0];
      final allServices = snapshot.data![1];
      final categories = snapshot.data![2];
      final needle = query.trim().toLowerCase();
      final visibleSalons = allSalons.where((salon) {
        return needle.isEmpty ||
            '${salon['salon_name']} ${salon['city']} ${salon['address']}'
                .toLowerCase()
                .contains(needle);
      }).toList();
      final visibleServices = allServices.where((service) {
        final matchesQuery =
            needle.isEmpty ||
            '${service['service_name']} ${service['description']}'
                .toLowerCase()
                .contains(needle);
        final matchesCategory =
            categoryId == null ||
            service['category_id'].toString() == categoryId;
        return matchesQuery && matchesCategory;
      }).toList();
      return RefreshIndicator(
        onRefresh: () async => setState(() => data = _load()),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text(
              '${tr('Hello')}, ${api.user['name'] ?? tr('there')}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 2),
            Text(
              tr('Find a little time for yourself.'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            TextField(
              onChanged: (value) => setState(() => query = value),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: tr('Search salons and services'),
                suffixIcon: const Icon(Icons.tune),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.primary,
                    Theme.of(context).colorScheme.primaryContainer,
                  ],
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Your next self-care moment'),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.onPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tr('Discover salons and book a service nearby.'),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.tonal(
                          onPressed: () => open(
                            context,
                            const Entry(
                              'Explore',
                              'services',
                              Icons.content_cut,
                            ),
                          ),
                          child: Text(tr('Explore services')),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.auto_awesome,
                    size: 34,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _sectionHeading(
              tr('Browse categories'),
              () => open(
                context,
                const Entry('Explore', 'services', Icons.content_cut),
              ),
            ),
            SizedBox(
              height: 108,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, index) => _categoryChip(categories[index]),
              ),
            ),
            const SizedBox(height: 18),
            _sectionHeading(tr('Featured salons'), () => open(context, salons)),
            if (visibleSalons.isEmpty)
              Text(tr('No salons found'))
            else
              SizedBox(
                height: 218,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: visibleSalons.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, index) => _salonCard(visibleSalons[index]),
                ),
              ),
            const SizedBox(height: 18),
            _sectionHeading(
              tr('Popular services'),
              () => open(
                context,
                const Entry('Explore', 'services', Icons.content_cut),
              ),
            ),
            if (visibleServices.isEmpty)
              Text(tr('No services available yet.'))
            else
              SizedBox(
                height: 238,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: visibleServices.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, index) =>
                      _serviceCard(visibleServices[index]),
                ),
              ),
            const SizedBox(height: 18),
            _sectionHeading(
              tr('Salons nearby'),
              () => open(context, nearbySalons),
            ),
            ...visibleSalons
                .take(3)
                .map(
                  (salon) => Card(
                    child: ListTile(
                      onTap: () => _openSalon(salon),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 52,
                          height: 52,
                          child: salonImageUrl(salon) == null
                              ? beautyImagePlaceholder(context, iconSize: 24)
                              : Image.network(
                                  salonImageUrl(salon)!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      beautyImagePlaceholder(
                                        context,
                                        iconSize: 24,
                                      ),
                                ),
                        ),
                      ),
                      title: Text(titleOf(salon)),
                      subtitle: Text(
                        '${salon['city'] ?? salon['address'] ?? ''}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                    ),
                  ),
                ),
          ],
        ),
      );
    },
  );
}

class ServicesBrowsePage extends StatefulWidget {
  const ServicesBrowsePage({super.key});

  @override
  State<ServicesBrowsePage> createState() => _ServicesBrowsePageState();
}

class _ServicesBrowsePageState extends State<ServicesBrowsePage> {
  late Future<List<List<Json>>> data;
  String search = '';
  String? categoryId;

  @override
  void initState() {
    super.initState();
    data = _load();
  }

  Future<List<List<Json>>> _load() =>
      Future.wait([api.list('services'), api.list('categories')]);

  @override
  Widget build(BuildContext context) => FutureBuilder<List<List<Json>>>(
    future: data,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${snapshot.error}', textAlign: TextAlign.center),
              TextButton(
                onPressed: () => setState(() => data = _load()),
                child: Text(tr('Retry')),
              ),
            ],
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final services = snapshot.data![0].where((service) {
        final matchesSearch =
            search.trim().isEmpty ||
            '${service['service_name']} ${service['description']}'
                .toLowerCase()
                .contains(search.trim().toLowerCase());
        final matchesCategory =
            categoryId == null ||
            service['category_id'].toString() == categoryId;
        return matchesSearch && matchesCategory;
      }).toList();
      final categories = snapshot.data![1];
      return RefreshIndicator(
        onRefresh: () async {
          final next = _load();
          setState(() => data = next);
          await next;
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              tr('Explore beauty services'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(tr('Choose a service and book at a salon you love.')),
            const SizedBox(height: 16),
            TextField(
              onChanged: (value) => setState(() => search = value),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: tr('Search beauty treatments'),
              ),
            ),
            const SizedBox(height: 14),
            if (categories.isNotEmpty)
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(tr('All')),
                        selected: categoryId == null,
                        onSelected: (_) => setState(() => categoryId = null),
                      ),
                    ),
                    ...categories.map(
                      (category) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            '${category['name'] ?? category['category_name'] ?? ''}',
                          ),
                          selected: categoryId == category['id'].toString(),
                          onSelected: (_) => setState(
                            () => categoryId =
                                categoryId == category['id'].toString()
                                ? null
                                : category['id'].toString(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            if (services.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text(tr('No services found'))),
              )
            else
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.69,
                children: services.map((service) {
                  final photo = serviceImageUrl(service);
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              BookingForm(record: service, isSalon: false),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: SizedBox(
                              width: double.infinity,
                              child: photo == null
                                  ? beautyImagePlaceholder(
                                      context,
                                      iconSize: 34,
                                    )
                                  : Image.network(
                                      photo,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          beautyImagePlaceholder(
                                            context,
                                            iconSize: 34,
                                          ),
                                    ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  titleOf(service),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${service['description'] ?? ''}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  [
                                    if (service['price'] != null)
                                      '\$${service['price']}',
                                    if (service['duration'] != null)
                                      '${service['duration']} min',
                                  ].join(' · '),
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      );
    },
  );
}

class ResourcePage extends StatefulWidget {
  final Entry entry;
  const ResourcePage({super.key, required this.entry});
  @override
  State<ResourcePage> createState() => _ResourcePageState();
}

class _ResourcePageState extends State<ResourcePage> {
  late Future<List<Json>> future;
  String query = '';
  String city = '';
  Timer? _searchTimer;
  String get path => widget.entry.path;
  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    future = api.list(api.demo ? path.split('/').last : path);
  }

  void _searchCatalog() {
    if (api.demo || path != 'salons') return;
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final filters = <String, String>{
        if (query.trim().isNotEmpty) 'search': query.trim(),
        if (city.trim().isNotEmpty) 'city': city.trim(),
      };
      final suffix = filters.entries
          .map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}')
          .join('&');
      setState(
        () => future = api.list('salons${suffix.isEmpty ? '' : '?$suffix'}'),
      );
    });
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    super.dispose();
  }

  Widget _recordLeading(Json row) {
    if (path == 'salons') {
      final image = api.imageUrl(row['logo'] ?? row['cover_image']);
      if (image != null) {
        return ClipOval(
          child: Image.network(
            image,
            width: 40,
            height: 40,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                CircleAvatar(child: Icon(widget.entry.icon)),
          ),
        );
      }
    }
    return CircleAvatar(child: Icon(widget.entry.icon));
  }

  void refresh() => setState(reload);
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          onChanged: (s) {
            setState(() => query = s.toLowerCase());
            _searchCatalog();
          },
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: tr('Search'),
          ),
        ),
      ),
      if (path == 'salons')
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: TextField(
            onChanged: (value) {
              city = value;
              _searchCatalog();
            },
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.location_city),
              hintText: tr('Filter by city'),
            ),
          ),
        ),
      if (path.startsWith('manage/') &&
          createFields.containsKey(path.split('/').last))
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: FilledButton.icon(
            onPressed: () async {
              await showFields(
                context,
                'Add ${tr(widget.entry.title)}',
                path,
                createFields[path.split('/').last]!,
              );
              if (mounted) refresh();
            },
            icon: const Icon(Icons.add),
            label: Text(tr('Add new')),
          ),
        ),
      if (path == 'admin/users' && api.role == 'administrator')
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: FilledButton.icon(
            onPressed: () async {
              await showFields(context, tr('Create account'), 'admin/users', {
                'name': 'Full name',
                'email': 'Email',
                'password': 'Password',
                'role': 'Role (administrator, salon_owner, staff, job_seeker)',
              });
              if (mounted) refresh();
            },
            icon: const Icon(Icons.person_add_alt_1),
            label: Text(tr('Create account')),
          ),
        ),
      Expanded(
        child: FutureBuilder<List<Json>>(
          future: future,
          builder: (context, s) {
            if (s.connectionState != ConnectionState.done)
              return const Center(child: CircularProgressIndicator());
            if (s.hasError)
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off, size: 44),
                      Text('${s.error}', textAlign: TextAlign.center),
                      TextButton(onPressed: refresh, child: Text(tr('Retry'))),
                    ],
                  ),
                ),
              );
            final rows = (s.data ?? [])
                .where((r) => r.toString().toLowerCase().contains(query))
                .toList();
            return RefreshIndicator(
              onRefresh: () async {
                refresh();
                await future;
              },
              child: ListView(
                padding: const EdgeInsets.all(12),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  if (rows.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(tr('No records found')),
                      ),
                    ),
                  for (final r in rows)
                    Card(
                      child: ListTile(
                        leading: _recordLeading(r),
                        title: Text(titleOf(r)),
                        subtitle: Text(subOf(r)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  Detail(entry: widget.entry, record: r),
                            ),
                          );
                          if (mounted) refresh();
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    ],
  );
}

const createFields = <String, Map<String, String>>{
  'salons': {'salon_name': 'Salon name', 'address': 'Address'},
  'services': {
    'salon_id': 'Salon ID',
    'category_id': 'Category ID',
    'service_name': 'Service name',
    'price': 'Price',
    'duration': 'Duration',
  },
  'categories': {'name': 'Name'},
  'staff': {
    'user_id': 'User ID',
    'salon_id': 'Salon ID',
    'position': 'Position',
  },
  'jobs': {
    'salon_id': 'Salon ID',
    'job_title': 'Job title',
    'description': 'Description',
    'requirements': 'Requirements',
    'employment_type': 'Employment type',
    'salary_min': 'Minimum salary',
    'salary_max': 'Maximum salary',
    'deadline': 'Application deadline',
  },
  'leaves': {
    'start_date': 'Start date',
    'end_date': 'End date',
    'reason': 'Reason',
  },
  'promotions': {
    'salon_id': 'Salon ID',
    'title': 'Title',
    'description': 'Description',
  },
};
Future<void> showFields(
  BuildContext context,
  String title,
  String path,
  Map<String, String> fields, {
  String method = 'POST',
  Json initial = const {},
}) async {
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => EditPage(
        title: title,
        path: path,
        fields: fields,
        method: method,
        initial: initial,
      ),
    ),
  );
}

class EditPage extends StatefulWidget {
  final String title, path, method;
  final Map<String, String> fields;
  final Json initial;
  const EditPage({
    super.key,
    required this.title,
    required this.path,
    required this.fields,
    required this.method,
    required this.initial,
  });
  @override
  State<EditPage> createState() => _EditPageState();
}

class _EditPageState extends State<EditPage> {
  late final cs = {
    for (final k in widget.fields.keys)
      k: TextEditingController(text: widget.initial[k]?.toString() ?? ''),
  };
  bool busy = false;
  @override
  void dispose() {
    for (final c in cs.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(widget.title))),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        for (final e in widget.fields.entries)
          if (e.key.contains('date'))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: cs[e.key],
                readOnly: true,
                decoration: InputDecoration(
                  labelText: tr(e.value),
                  suffixIcon: const Icon(Icons.calendar_month),
                ),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (d != null && mounted)
                    cs[e.key]!.text = d.toIso8601String().split('T').first;
                },
              ),
            )
          else
            field(cs[e.key]!, e.value, obscure: e.key == 'password'),
        FilledButton(
          onPressed: busy
              ? null
              : () async {
                  setState(() => busy = true);
                  final body = <String, dynamic>{
                    for (final e in cs.entries)
                      e.key:
                          e.key.endsWith('_id') ||
                              e.key == 'price' ||
                              e.key == 'rating' ||
                              e.key == 'duration'
                          ? num.tryParse(e.value.text) ?? e.value.text
                          : e.value.text,
                  };
                  final ok = await perform(
                    context,
                    () => api.mutate(widget.method, widget.path, body),
                  );
                  if (mounted) {
                    setState(() => busy = false);
                    if (ok) {
                      if (widget.path == 'me') {
                        api.user.addAll(body);
                        await api.saveUser();
                      }
                      if (mounted) Navigator.pop(context);
                    }
                  }
                },
          child: Text(tr('Save')),
        ),
      ],
    ),
  );
}

class Detail extends StatelessWidget {
  final Entry entry;
  final Json record;
  const Detail({super.key, required this.entry, required this.record});
  @override
  Widget build(BuildContext context) {
    if (entry.path == 'salons') {
      return SalonDetailPage(salon: record);
    }
    final id = record['id'];
    final path = entry.path;
    return Scaffold(
      appBar: AppBar(title: Text(titleOf(record))),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            height: 135,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(24),
            ),
            clipBehavior: Clip.antiAlias,
            child: Icon(
              entry.icon,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            titleOf(record),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          for (final e in record.entries)
            if (e.value is! Map &&
                e.value is! List &&
                !['password', 'remember_token', 'token'].contains(e.key))
              ListTile(
                title: Text(e.key.replaceAll('_', ' ')),
                subtitle: Text('${e.value ?? ''}'),
              ),
          if (path == 'salons' || path == 'services')
            FilledButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      BookingForm(record: record, isSalon: path == 'salons'),
                ),
              ),
              icon: const Icon(Icons.calendar_month),
              label: Text(tr('Book appointment')),
            ),
          if (path == 'salons')
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: Text(tr('Reviews'))),
                    body: ResourcePage(
                      entry: Entry(
                        'Reviews',
                        'salons/$id/reviews',
                        Icons.star_outline,
                      ),
                    ),
                  ),
                ),
              ),
              icon: const Icon(Icons.star_outline),
              label: Text(tr('Read reviews')),
            ),
          if (path == 'jobs' && api.role == 'job_seeker')
            FilledButton(
              onPressed: () => showFields(
                context,
                'Apply for job',
                'manage/applications',
                {
                  'job_id': 'Job ID',
                  'cv_path': 'CV URL',
                  'cover_letter': 'Cover letter',
                },
                initial: {'job_id': id},
              ),
              child: Text(tr('Apply now')),
            ),
          if (path == 'bookings') ...[
            if (api.role == 'customer' &&
                ['pending', 'confirmed'].contains(record['booking_status']))
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BookingForm(
                      record: record,
                      isSalon: false,
                      isReschedule: true,
                    ),
                  ),
                ),
                icon: const Icon(Icons.event_repeat),
                label: Text(tr('Reschedule booking')),
              ),
            if (api.role == 'customer' &&
                ['pending', 'confirmed'].contains(record['booking_status']))
              OutlinedButton.icon(
                onPressed: () => changeBookingStatus(context, id, 'cancelled'),
                icon: const Icon(Icons.cancel_outlined),
                label: Text(tr('Cancel booking')),
              ),
            if (api.role == 'staff' && record['booking_status'] == 'confirmed')
              FilledButton(
                onPressed: () =>
                    changeBookingStatus(context, id, 'in_progress'),
                child: Text(tr('Start service')),
              ),
            if (api.role == 'staff' &&
                record['booking_status'] == 'in_progress')
              FilledButton(
                onPressed: () => changeBookingStatus(context, id, 'completed'),
                child: Text(tr('Complete service')),
              ),
            if ((api.role == 'salon_owner' || api.role == 'administrator') &&
                record['booking_status'] == 'pending') ...[
              FilledButton(
                onPressed: () => changeBookingStatus(context, id, 'confirmed'),
                child: Text(tr('Confirm booking')),
              ),
              OutlinedButton(
                onPressed: () => changeBookingStatus(context, id, 'rejected'),
                child: Text(tr('Reject booking')),
              ),
            ],
            if (api.role == 'customer' &&
                !['cancelled', 'rejected'].contains(record['booking_status']))
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PaymentPage(booking: record),
                  ),
                ),
                icon: const Icon(Icons.payment),
                label: Text(tr('Payment')),
              ),
            if (api.role == 'customer' &&
                record['booking_status'] == 'completed')
              OutlinedButton.icon(
                onPressed: () => writeReview(context, id),
                icon: const Icon(Icons.star_outline),
                label: Text(tr('Write a review')),
              ),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BookingHistoryPage(bookingId: id),
                ),
              ),
              icon: const Icon(Icons.history),
              label: Text(tr('Booking history')),
            ),
          ],
          if (path == 'notifications' && record['is_read'] != true)
            FilledButton.icon(
              onPressed: () async {
                if (await perform(
                      context,
                      () => api.mutate('PATCH', 'notifications/$id/read', {}),
                    ) &&
                    context.mounted) {
                  Navigator.pop(context);
                }
              },
              icon: const Icon(Icons.mark_email_read_outlined),
              label: Text(tr('Mark as read')),
            ),
          if (path == 'manage/salons' &&
              api.role == 'administrator' &&
              record['approval_status'] == 'pending') ...[
            FilledButton.icon(
              onPressed: () => _workflowAction(
                context,
                'admin/salons/$id/approval',
                {'status': 'approved'},
              ),
              icon: const Icon(Icons.verified_outlined),
              label: Text(tr('Approve salon')),
            ),
            OutlinedButton.icon(
              onPressed: () => _workflowAction(
                context,
                'admin/salons/$id/approval',
                {'status': 'rejected'},
              ),
              icon: const Icon(Icons.block_outlined),
              label: Text(tr('Reject salon')),
            ),
          ],
          if (path == 'admin/users' &&
              api.role == 'administrator' &&
              record['id'] != api.user['id'])
            OutlinedButton.icon(
              onPressed: () =>
                  _workflowAction(context, 'admin/users/$id/status', {
                    'status': record['status'] == 'active'
                        ? 'inactive'
                        : 'active',
                  }),
              icon: const Icon(Icons.manage_accounts_outlined),
              label: Text(
                tr(
                  record['status'] == 'active'
                      ? 'Deactivate account'
                      : 'Activate account',
                ),
              ),
            ),
          if (path == 'payments' &&
              (api.role == 'salon_owner' || api.role == 'administrator') &&
              record['payment_status'] == 'pending')
            FilledButton.icon(
              onPressed: () async {
                final ok = await perform(
                  context,
                  () => api.mutate('PATCH', 'payments/$id/confirm', {}),
                );
                if (ok && context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.verified_outlined),
              label: Text(tr('Confirm payment received')),
            ),
          if (path.startsWith('manage/') &&
              createFields.containsKey(path.split('/').last)) ...[
            FilledButton(
              onPressed: () => showFields(
                context,
                'Edit record',
                '$path/$id',
                createFields[path.split('/').last]!,
                method: 'PUT',
                initial: record,
              ),
              child: Text(tr('Edit')),
            ),
            if (!['salons', 'staff', 'leaves'].contains(path.split('/').last))
              OutlinedButton(
                onPressed: () async {
                  final yes = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: Text(tr('Delete this record?')),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c, false),
                          child: Text(tr('Cancel')),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: Text(tr('Delete')),
                        ),
                      ],
                    ),
                  );
                  if (yes == true &&
                      context.mounted &&
                      await perform(
                        context,
                        () => api.mutate('DELETE', '$path/$id', {}),
                      ) &&
                      context.mounted)
                    Navigator.pop(context);
                },
                child: Text(tr('Delete')),
              ),
          ],
        ],
      ),
    );
  }
}

class SalonDetailPage extends StatefulWidget {
  final Json salon;
  const SalonDetailPage({super.key, required this.salon});

  @override
  State<SalonDetailPage> createState() => _SalonDetailPageState();
}

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  late Future<List<Json>> rows = api.favorites();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('My favorites'))),
    body: FutureBuilder<List<Json>>(
      future: rows,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('${snapshot.error}'));
        }
        final salons = snapshot.data ?? [];
        if (salons.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.favorite_border,
                    size: 54,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('No favorites yet'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(tr('Tap the heart on a salon to save it here.')),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.explore_outlined),
                    label: Text(tr('Explore salons')),
                  ),
                ],
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: salons.length,
          itemBuilder: (context, index) {
            final salon = salons[index];
            final image = salonImageUrl(salon);
            return Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SalonDetailPage(salon: salon),
                  ),
                ),
                contentPadding: const EdgeInsets.all(10),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 68,
                    height: 68,
                    child: image == null
                        ? beautyImagePlaceholder(context)
                        : Image.network(
                            image,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                beautyImagePlaceholder(context),
                          ),
                  ),
                ),
                title: Text(
                  titleOf(salon),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${salon['city'] ?? salon['address'] ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  tooltip: tr('Remove favorite'),
                  icon: const Icon(Icons.favorite, color: Colors.redAccent),
                  onPressed: () async {
                    try {
                      await api.toggleFavorite(salon['id']);
                      if (mounted) setState(() => salons.removeAt(index));
                    } catch (error) {
                      if (mounted) notice(context, error.toString());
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

class FavoriteSalonButton extends StatefulWidget {
  final dynamic salonId;
  const FavoriteSalonButton({super.key, required this.salonId});

  @override
  State<FavoriteSalonButton> createState() => _FavoriteSalonButtonState();
}

class _FavoriteSalonButtonState extends State<FavoriteSalonButton> {
  bool ready = api.favoritesLoaded;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    api
        .ensureFavoritesLoaded()
        .then((_) {
          if (mounted) setState(() => ready = true);
        })
        .catchError((_) {
          if (mounted) setState(() => ready = true);
        });
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tr('Save salon'),
    onPressed: busy
        ? null
        : () async {
            setState(() => busy = true);
            try {
              await api.toggleFavorite(widget.salonId);
            } catch (error) {
              if (mounted) notice(context, error.toString());
            } finally {
              if (mounted) setState(() => busy = false);
            }
          },
    icon: !ready
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(
            api.favoriteSalonIds.contains(widget.salonId.toString())
                ? Icons.favorite
                : Icons.favorite_border,
            color: api.favoriteSalonIds.contains(widget.salonId.toString())
                ? Colors.redAccent
                : null,
          ),
  );
}

class _SalonDetailPageState extends State<SalonDetailPage> {
  late Future<List<Json>> services;

  @override
  void initState() {
    super.initState();
    services = _loadServices();
  }

  Future<List<Json>> _loadServices() async {
    final salonId = widget.salon['id'];
    final rows = await api.list(
      api.demo ? 'services' : 'services?salon_id=$salonId',
    );
    return rows
        .where((row) => row['salon_id'].toString() == salonId.toString())
        .toList();
  }

  Widget _serviceCard(Json service) {
    final photo = serviceImageUrl(service);
    final title = (service['service_name'] ?? service['name'] ?? 'Service')
        .toString();
    final description = (service['description'] ?? '').toString().trim();
    final price = service['price'];
    final duration = service['duration'];
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BookingForm(record: service, isSalon: false),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 150,
              width: double.infinity,
              child: photo == null
                  ? Container(
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                      child: Icon(
                        Icons.spa_outlined,
                        size: 48,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    )
                  : Image.network(
                      photo,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                        child: Icon(
                          Icons.spa_outlined,
                          size: 48,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (price != null || duration != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      [
                        if (price != null) '\$$price',
                        if (duration != null) '$duration min',
                      ].join(' · '),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final salon = widget.salon;
    final image = api.imageUrl(salon['cover_image'], salon['logo']);
    final title = (salon['salon_name'] ?? salon['name'] ?? 'Salon').toString();
    final description = (salon['description'] ?? '').toString().trim();
    final location = [salon['address'], salon['city']]
        .where((value) => value != null && value.toString().trim().isNotEmpty)
        .join(', ');
    return Scaffold(
      appBar: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [FavoriteSalonButton(salonId: salon['id'])],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 190,
              width: double.infinity,
              child: image == null
                  ? Container(
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                      child: Icon(
                        Icons.spa_outlined,
                        size: 64,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    )
                  : Image.network(
                      image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                        child: Icon(
                          Icons.spa_outlined,
                          size: 64,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(description),
          ],
          if (location.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 18),
                const SizedBox(width: 4),
                Expanded(child: Text(location)),
              ],
            ),
          ],
          const SizedBox(height: 22),
          Text(tr('Services'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          FutureBuilder<List<Json>>(
            future: services,
            builder: (context, snapshot) {
              if (snapshot.hasError)
                return Text(tr('Could not load services.'));
              if (!snapshot.hasData)
                return const Center(child: CircularProgressIndicator());
              if (snapshot.data!.isEmpty)
                return Text(tr('No services available yet.'));
              return Column(
                children: snapshot.data!.map(_serviceCard).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

Future<void> _workflowAction(
  BuildContext context,
  String path,
  Json body,
) async {
  final ok = await perform(context, () => api.mutate('PATCH', path, body));
  if (ok && context.mounted) Navigator.pop(context);
}

Future<void> changeBookingStatus(
  BuildContext context,
  dynamic id,
  String status,
) async {
  final ok = await perform(
    context,
    () => api.mutate('PATCH', 'bookings/$id/status', {'status': status}),
  );
  if (ok && context.mounted) Navigator.pop(context);
}

Future<void> writeReview(BuildContext context, dynamic bookingId) async {
  final comment = TextEditingController();
  var rating = 5;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, refresh) => AlertDialog(
        title: Text(tr('Write a review')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<int>(
              initialValue: rating,
              decoration: InputDecoration(labelText: tr('Rating')),
              items: [1, 2, 3, 4, 5]
                  .map((v) => DropdownMenuItem(value: v, child: Text('$v ★')))
                  .toList(),
              onChanged: (v) {
                if (v != null) refresh(() => rating = v);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: comment,
              maxLines: 4,
              decoration: InputDecoration(labelText: tr('Comment')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () async {
              final ok = await perform(
                context,
                () => api.mutate('POST', 'reviews', {
                  'booking_id': bookingId,
                  'rating': rating,
                  'comment': comment.text.trim(),
                }),
              );
              if (ok && dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: Text(tr('Submit')),
          ),
        ],
      ),
    ),
  );
  comment.dispose();
}

class BookingHistoryPage extends StatelessWidget {
  final dynamic bookingId;
  const BookingHistoryPage({super.key, required this.bookingId});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('Booking history'))),
    body: FutureBuilder<List<Json>>(
      future: api.demo
          ? Future.value([])
          : api.list('bookings/$bookingId/history'),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
        final rows = snapshot.data ?? [];
        if (rows.isEmpty) return Center(child: Text(tr('No history yet')));
        return ListView(
          children: rows
              .map(
                (row) => ListTile(
                  leading: const Icon(Icons.history),
                  title: Text(
                    (row['new_status'] ?? row['status'] ?? '').toString(),
                  ),
                  subtitle: Text(
                    '${row['created_at'] ?? ''} ${row['note'] ?? ''}',
                  ),
                ),
              )
              .toList(),
        );
      },
    ),
  );
}

class PaymentPage extends StatefulWidget {
  final Json booking;
  const PaymentPage({super.key, required this.booking});
  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  String method = 'khqr';
  Json? payment;
  bool busy = false;
  late final Future<void> lookup = _lookup();
  Future<void> _lookup() async {
    if (api.demo) return;
    final payments = await api.list('payments');
    final found = payments.where(
      (p) => p['booking_id'].toString() == widget.booking['id'].toString(),
    );
    if (found.isNotEmpty) payment = found.first;
  }

  Future<void> createPayment() async {
    setState(() => busy = true);
    try {
      final body = {
        'booking_id': widget.booking['id'],
        'payment_method': method,
      };
      if (api.demo) {
        await api.mutate('POST', 'payments', body);
        payment = {
          'id': 'preview',
          ...body,
          'payment_status': 'pending',
          'amount':
              widget.booking['total_amount'] ?? widget.booking['service_price'],
        };
      } else {
        final result = await api.request('POST', 'payments', body);
        payment = Map<String, dynamic>.from(
          result is Map && result['data'] is Map
              ? result['data']
              : result as Map,
        );
      }
    } catch (e) {
      if (mounted) notice(context, e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('Payment'))),
    body: FutureBuilder<void>(
      future: lookup,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
        final p = payment;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              '${tr('Booking')} #${widget.booking['booking_code'] ?? widget.booking['id']}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              '${tr('Amount')}: ${p?['amount'] ?? widget.booking['total_amount'] ?? widget.booking['service_price'] ?? '—'}',
            ),
            if (p != null) ...[
              ListTile(
                leading: const Icon(Icons.receipt_long),
                title: Text(tr('Payment status')),
                subtitle: Text((p['payment_status'] ?? 'pending').toString()),
              ),
              ListTile(
                title: Text(tr('Payment method')),
                subtitle: Text((p['payment_method'] ?? '').toString()),
              ),
              if (p['payment_method'] == 'khqr')
                Text(
                  tr(
                    'Complete payment using your salon’s KHQR instructions. The salon confirms receipt.',
                  ),
                ),
            ] else ...[
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: InputDecoration(labelText: tr('Payment method')),
                items: const [
                  DropdownMenuItem(value: 'khqr', child: Text('KHQR')),
                  DropdownMenuItem(value: 'cash', child: Text('Cash at salon')),
                  DropdownMenuItem(
                    value: 'bank_transfer',
                    child: Text('Bank transfer'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => method = value);
                },
              ),
              const SizedBox(height: 16),
              Text(
                tr(
                  'This creates a pending payment record. It does not charge your bank account.',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: busy ? null : createPayment,
                child: Text(tr('Create payment record')),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class BookingForm extends StatefulWidget {
  final Json record;
  final bool isSalon;
  final bool isReschedule;
  const BookingForm({
    super.key,
    required this.record,
    required this.isSalon,
    this.isReschedule = false,
  });
  @override
  State<BookingForm> createState() => _BookingFormState();
}

class _BookingFormState extends State<BookingForm> {
  late final Future<List<List<Json>>> data;
  Future<List<Json>>? availableSlots;
  String? service, staff;
  DateTime? date;
  TimeOfDay? time;
  bool busy = false;
  int step = 0;
  String get salonId =>
      (widget.isSalon ? widget.record['id'] : widget.record['salon_id'])
          .toString();
  @override
  void initState() {
    super.initState();
    if (widget.isReschedule) {
      service = widget.record['service_id']?.toString();
      staff = widget.record['staff_profile_id']?.toString();
      final dateValue = DateTime.tryParse(
        '${widget.record['booking_date'] ?? ''}',
      );
      if (dateValue != null) {
        final today = DateTime.now();
        date = dateValue.isBefore(DateTime(today.year, today.month, today.day))
            ? today
            : dateValue;
      }
      step = 1;
    } else if (!widget.isSalon) {
      service = widget.record['id'].toString();
    }
    data = Future.wait([
      api.list(api.demo ? 'services' : 'services?salon_id=$salonId'),
      api.list(api.demo ? 'staff' : 'salons/$salonId/staff'),
    ]);
    if (widget.isReschedule &&
        service != null &&
        staff != null &&
        date != null) {
      final dateValue = date!.toIso8601String().split('T').first;
      availableSlots = api.list(
        'services/$service/availability?staff_profile_id=$staff&date=$dateValue',
      );
    }
  }

  void _refreshAvailableSlots() {
    if (service == null || staff == null || date == null) {
      setState(() {
        availableSlots = null;
        time = null;
      });
      return;
    }
    final dateValue = date!.toIso8601String().split('T').first;
    final path =
        'services/$service/availability?staff_profile_id=$staff&date=$dateValue';
    setState(() {
      time = null;
      availableSlots = api.demo
          ? Future.value([
              {'start_time': '09:00'},
              {'start_time': '09:15'},
              {'start_time': '09:30'},
              {'start_time': '09:45'},
              {'start_time': '10:00'},
              {'start_time': '10:15'},
            ])
          : api.list(path);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        tr(widget.isReschedule ? 'Reschedule booking' : 'Book appointment'),
      ),
    ),
    body: FutureBuilder<List<List<Json>>>(
      future: data,
      builder: (context, s) {
        if (s.hasError) return Center(child: Text('${s.error}'));
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final services = s.data![0]
            .where((r) => r['salon_id'].toString() == salonId)
            .toList();
        final people = s.data![1]
            .where((r) => r['salon_id'].toString() == salonId)
            .toList();
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0)
                    Expanded(
                      child: Divider(
                        color: step >= i
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                    ),
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: step >= i
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        color: step >= i ? Colors.white : null,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              tr(['Service', 'Choose date & time', 'Confirm'][step]),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text(
              titleOf(widget.record),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 20),
            if (step == 0)
              DropdownButtonFormField<String>(
                initialValue: services.any((r) => r['id'].toString() == service)
                    ? service
                    : null,
                decoration: InputDecoration(labelText: tr('Service')),
                items: services
                    .map(
                      (r) => DropdownMenuItem(
                        value: r['id'].toString(),
                        child: Text(titleOf(r)),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  setState(() => service = v);
                  _refreshAvailableSlots();
                },
              ),
            if (step == 0) const SizedBox(height: 12),
            if (step <= 1)
              DropdownButtonFormField<String>(
                initialValue: staff,
                decoration: InputDecoration(labelText: tr('Staff')),
                items: people
                    .map(
                      (r) => DropdownMenuItem(
                        value: r['id'].toString(),
                        child: Text(titleOf(r)),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  setState(() => staff = v);
                  _refreshAvailableSlots();
                },
              ),
            if (step <= 1) const SizedBox(height: 12),
            if (step == 2)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Booking summary'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${tr('Service')}: ${services.where((r) => r['id'].toString() == service).map(titleOf).firstOrNull ?? ''}',
                      ),
                      Text(
                        '${tr('Staff')}: ${people.where((r) => r['id'].toString() == staff).map(titleOf).firstOrNull ?? ''}',
                      ),
                      Text(
                        '${tr('Date')}: ${date?.toIso8601String().split('T').first ?? ''}',
                      ),
                      Text('${tr('Time')}: ${time?.format(context) ?? ''}'),
                    ],
                  ),
                ),
              ),
            if (step <= 1) ...[
              Card(
                child: ListTile(
                  leading: const Icon(Icons.calendar_month),
                  title: Text(
                    date?.toIso8601String().split('T').first ??
                        tr('Choose date'),
                  ),
                  onTap: () async {
                    final now = DateTime.now();
                    final d = await showDatePicker(
                      context: context,
                      initialDate: date ?? now,
                      firstDate: now,
                      lastDate: now.add(const Duration(days: 365)),
                    );
                    if (d != null && mounted) {
                      setState(() => date = d);
                      _refreshAvailableSlots();
                    }
                  },
                ),
              ),
              if (availableSlots == null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    tr(
                      'Choose a service, staff member, and date to see available times.',
                    ),
                  ),
                )
              else
                FutureBuilder<List<Json>>(
                  future: availableSlots,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snapshot.hasError) return Text('${snapshot.error}');
                    final slots = snapshot.data ?? [];
                    if (slots.isEmpty)
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          tr(
                            'No available times for this date. Choose another date or staff member.',
                          ),
                        ),
                      );
                    final timeValue = time == null
                        ? null
                        : '${time!.hour.toString().padLeft(2, '0')}:${time!.minute.toString().padLeft(2, '0')}';
                    return DropdownButtonFormField<String>(
                      initialValue:
                          slots.any(
                            (slot) =>
                                slot['start_time'].toString().substring(0, 5) ==
                                timeValue,
                          )
                          ? timeValue
                          : null,
                      decoration: InputDecoration(
                        labelText: tr('Available times'),
                      ),
                      items: slots.map((slot) {
                        final value = slot['start_time'].toString().substring(
                          0,
                          5,
                        );
                        return DropdownMenuItem(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          final parts = value
                              .split(':')
                              .map(int.parse)
                              .toList();
                          setState(
                            () => time = TimeOfDay(
                              hour: parts[0],
                              minute: parts[1],
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (step == 0) {
                        if (service == null) {
                          notice(context, 'Choose a service');
                          return;
                        }
                        setState(() => step = 1);
                        return;
                      }
                      if (step == 1) {
                        if (staff == null || date == null || time == null) {
                          notice(context, 'Choose staff, date and time');
                          return;
                        }
                        setState(() => step = 2);
                        return;
                      }
                      if (service == null ||
                          staff == null ||
                          date == null ||
                          time == null) {
                        notice(context, 'Choose service, date and time');
                        return;
                      }
                      setState(() => busy = true);
                      final ok = await perform(
                        context,
                        () => api.mutate(
                          widget.isReschedule ? 'PATCH' : 'POST',
                          widget.isReschedule
                              ? 'bookings/${widget.record['id']}/reschedule'
                              : 'bookings',
                          {
                            'service_id': int.tryParse(service!),
                            'staff_profile_id': int.tryParse(staff ?? ''),
                            'booking_date': date!
                                .toIso8601String()
                                .split('T')
                                .first,
                            'start_time':
                                '${time!.hour.toString().padLeft(2, '0')}:${time!.minute.toString().padLeft(2, '0')}',
                          },
                        ),
                      );
                      if (mounted) {
                        setState(() => busy = false);
                        if (ok) Navigator.pop(context);
                      }
                    },
              child: Text(
                tr(
                  step == 2
                      ? (widget.isReschedule
                            ? 'Confirm new time'
                            : 'Confirm booking')
                      : step == 0
                      ? 'Choose time'
                      : 'Review booking',
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class TelegramLinkPage extends StatefulWidget {
  const TelegramLinkPage({super.key});
  @override
  State<TelegramLinkPage> createState() => _TelegramLinkPageState();
}

class _TelegramLinkPageState extends State<TelegramLinkPage> {
  final chatId = TextEditingController(), code = TextEditingController();
  bool sent = false, busy = false;
  @override
  void dispose() {
    chatId.dispose();
    code.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    try {
      await api.request('POST', 'me/telegram/send', {
        'telegram_chat_id': chatId.text.trim(),
      });
      if (mounted) setState(() => sent = true);
      if (mounted) notice(context, tr('Verification code sent to Telegram.'));
    } catch (e) {
      if (mounted) notice(context, e.toString());
    }
  }

  Future<void> _verifyCode() async {
    setState(() => busy = true);
    try {
      await api.request('POST', 'me/telegram/verify', {
        'otp_code': code.text.trim(),
      });
      if (mounted) {
        notice(context, tr('Telegram account linked.'));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) notice(context, e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('Link Telegram'))),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        field(chatId, 'Telegram chat ID'),
        Text(
          tr('Start the Glowly Telegram bot before requesting a code.'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: sent ? null : _sendCode,
          icon: const Icon(Icons.send_to_mobile_outlined),
          label: Text(tr('Send Telegram code')),
        ),
        if (sent) ...[
          field(code, 'Verification code'),
          FilledButton(
            onPressed: busy ? null : _verifyCode,
            child: Text(tr('Verify code')),
          ),
        ],
      ],
    ),
  );
}

class ChangePasswordPage extends StatefulWidget {
  final VoidCallback onComplete;
  const ChangePasswordPage({super.key, required this.onComplete});
  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final current = TextEditingController(),
      next = TextEditingController(),
      confirm = TextEditingController();
  bool busy = false;
  @override
  void dispose() {
    current.dispose();
    next.dispose();
    confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('Change password'))),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        field(current, 'Current password', obscure: true),
        field(next, 'New password', obscure: true),
        field(confirm, 'Confirm new password', obscure: true),
        FilledButton(
          onPressed: busy
              ? null
              : () async {
                  if (next.text.length < 8 || next.text != confirm.text) {
                    notice(
                      context,
                      tr(
                        'Use at least 8 characters and make both new passwords match.',
                      ),
                    );
                    return;
                  }
                  setState(() => busy = true);
                  try {
                    await api.request('PUT', 'password', {
                      'current_password': current.text,
                      'password': next.text,
                      'password_confirmation': confirm.text,
                    });
                    await api.logout();
                    widget.onComplete();
                    if (mounted) Navigator.pop(context);
                  } catch (e) {
                    if (mounted) notice(context, e.toString());
                  } finally {
                    if (mounted) setState(() => busy = false);
                  }
                },
          child: Text(tr('Update password')),
        ),
      ],
    ),
  );
}

class Profile extends StatelessWidget {
  final VoidCallback onChange;
  const Profile({super.key, required this.onChange});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const CircleAvatar(radius: 42, child: Icon(Icons.person, size: 42)),
      const SizedBox(height: 12),
      Center(
        child: Text(
          '${api.user['name'] ?? 'User'}',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
      Center(child: Text(api.role)),
      const SizedBox(height: 20),
      ListTile(
        leading: const Icon(Icons.email_outlined),
        title: Text('${api.user['email'] ?? ''}'),
      ),
      ListTile(
        leading: const Icon(Icons.edit_outlined),
        title: Text(tr('Edit profile')),
        onTap: () => showFields(
          context,
          'Edit profile',
          'me',
          {'name': 'Name', 'phone': 'Phone', 'address': 'Address'},
          method: 'PUT',
          initial: api.user,
        ),
      ),
      ListTile(
        leading: const Icon(Icons.lock_outline),
        title: Text(tr('Change password')),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangePasswordPage(onComplete: onChange),
          ),
        ),
      ),
      ListTile(
        leading: const Icon(Icons.send_to_mobile_outlined),
        title: Text(tr('Link Telegram')),
        subtitle: Text(tr('Set up Telegram OTP for password resets.')),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TelegramLinkPage()),
        ),
      ),
      ListTile(
        leading: const Icon(Icons.chat_outlined),
        title: Text(tr('Chat')),
        onTap: () => open(
          context,
          const Entry('Chat', 'chat/messages', Icons.chat_outlined),
        ),
      ),
      ListTile(
        leading: const Icon(Icons.send),
        title: Text(tr('Send message')),
        onTap: () => showFields(context, 'Send message', 'chat/messages', {
          'message': 'Message',
        }),
      ),
      ListTile(
        leading: const Icon(Icons.help_outline),
        title: Text(tr('API connection')),
        subtitle: Text(api.baseUrl),
      ),
      const Divider(),
      const SettingsControls(),
      FilledButton.icon(
        onPressed: () async {
          await api.logout();
          onChange();
        },
        icon: const Icon(Icons.logout),
        label: Text(tr('Log out')),
      ),
    ],
  );
}

class SettingsControls extends StatelessWidget {
  const SettingsControls({super.key});
  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        leading: const Icon(Icons.language),
        title: Text(tr('Language')),
        subtitle: Text(appSettings.khmer ? 'ភាសាខ្មែរ' : 'English'),
        trailing: const Icon(Icons.swap_horiz),
        onTap: () => appSettings.setLanguage(!appSettings.khmer),
      ),
      SwitchListTile(
        secondary: const Icon(Icons.dark_mode_outlined),
        title: Text(tr('Dark theme')),
        value: appSettings.dark,
        onChanged: appSettings.setDark,
      ),
    ],
  );
}
