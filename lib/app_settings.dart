import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings extends ChangeNotifier {
  bool khmer = false;
  bool dark = false;

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    khmer = prefs.getBool('languageKhmer') ?? false;
    dark = prefs.getBool('darkTheme') ?? false;
    notifyListeners();
  }

  Future<void> setLanguage(bool value) async {
    khmer = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('languageKhmer', value);
  }

  Future<void> setDark(bool value) async {
    dark = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('darkTheme', value);
  }
}

final appSettings = AppSettings();

String tr(String value) {
  if (!appSettings.khmer) return value;
  return _khmer[value] ?? value;
}

const _khmer = <String, String>{
  'Home': 'ទំព័រដើម',
  'Explore': 'ស្វែងយល់',
  'Salons': 'ហាងកែសម្ផស្ស',
  'Bookings': 'ការកក់',
  'Jobs': 'ការងារ',
  'Profile': 'ប្រវត្តិរូប',
  'Telegram': 'Telegram',
  'Telegram chat ID': 'លេខសម្គាល់ជជែក Telegram',
  'Choose how you want to create your account.': 'ជ្រើសរើសវិធីបង្កើតគណនី។',
  'A one-time sign-in code will be sent to your Telegram account.':
      'លេខកូដចូលមួយដងនឹងផ្ញើទៅគណនី Telegram របស់អ្នក។',
  'Enter your Telegram chat ID first.':
      'សូមបញ្ចូលលេខសម្គាល់ជជែក Telegram ជាមុន។',
  'Verification code sent to Telegram.': 'បានផ្ញើលេខកូដផ្ទៀងផ្ទាត់ទៅ Telegram។',
  'Send Telegram code': 'ផ្ញើលេខកូដ Telegram',
  'Sign in with Telegram': 'ចូលដោយ Telegram',
  'Use email and password': 'ប្រើអ៊ីមែល និងពាក្យសម្ងាត់',
  'Send Telegram sign-in code': 'ផ្ញើលេខកូដចូលតាម Telegram',
  '6-digit Telegram code': 'លេខកូដ Telegram ៦ ខ្ទង់',
  'A one-time sign-in code will be sent to the Telegram account linked to your profile.':
      'លេខកូដចូលមួយដងនឹងផ្ញើទៅគណនី Telegram ដែលភ្ជាប់នឹងប្រវត្តិរូបរបស់អ្នក។',
  'If your account is linked, a sign-in code was sent to Telegram.':
      'ប្រសិនបើគណនីរបស់អ្នកបានភ្ជាប់ លេខកូដចូលត្រូវបានផ្ញើទៅ Telegram។',
  'Enter your email first.': 'សូមបញ្ចូលអ៊ីមែលជាមុន។',
  'Enter the 6-digit Telegram code.': 'សូមបញ្ចូលលេខកូដ Telegram ៦ ខ្ទង់។',
  'Enter your password.': 'សូមបញ្ចូលពាក្យសម្ងាត់។',
  'Password must be at least 8 characters.':
      'ពាក្យសម្ងាត់ត្រូវមានយ៉ាងតិច ៨ តួអក្សរ។',
  'Nearby salons': 'ហាងក្បែរខ្ញុំ',
  'See all': 'មើលទាំងអស់',
  'Find a little time for yourself.': 'ចំណាយពេលបន្តិចដើម្បីថែរក្សាខ្លួនអ្នក។',
  'Search salons and services': 'ស្វែងរកហាង និងសេវាកម្ម',
  'Your next self-care moment': 'ពេលវេលាថែរក្សាខ្លួនអ្នកបន្ទាប់',
  'Discover salons and book a service nearby.':
      'ស្វែងរកហាង និងកក់សេវាកម្មនៅជិតអ្នក។',
  'Explore services': 'ស្វែងរកសេវាកម្ម',
  'Browse categories': 'ស្វែងរកតាមប្រភេទ',
  'Featured salons': 'ហាងពិសេស',
  'No salons found': 'រកមិនឃើញហាងទេ',
  'Popular services': 'សេវាកម្មពេញនិយម',
  'No services available yet.': 'មិនទាន់មានសេវាកម្មទេ។',
  'Salons nearby': 'ហាងនៅក្បែរ',
  'Explore beauty services': 'ស្វែងរកសេវាកម្មថែរក្សាសម្រស់',
  'Choose a service and book at a salon you love.':
      'ជ្រើសរើសសេវាកម្ម និងកក់នៅហាងដែលអ្នកចូលចិត្ត។',
  'Search beauty treatments': 'ស្វែងរកសេវាកម្មថែរក្សាសម្រស់',
  'All': 'ទាំងអស់',
  'No services found': 'រកមិនឃើញសេវាកម្មទេ',
  'Could not load services.': 'មិនអាចផ្ទុកសេវាកម្មបានទេ។',
  'Beauty': 'សម្រស់',
  'Map view': 'ផែនទី',
  'List view': 'បញ្ជី',
  'salons nearby': 'ហាងនៅក្បែរ',
  'nearby': 'នៅក្បែរ',
  'Attendance': 'វត្តមាន',
  'Attendance QR': 'QR វត្តមាន',
  'Scan attendance': 'ស្កេនវត្តមាន',
  'Generate QR': 'បង្កើត QR',
  'Check in': 'ចូលធ្វើការ',
  'Check out': 'ចេញពីការងារ',
  'Salon ID': 'លេខសម្គាល់ហាង',
  'Scan another': 'ស្កេនមួយទៀត',
  'Directions': 'ទិសដៅ',
  'Salons need map coordinates to appear here.':
      'ត្រូវការកូអរដោនេទីតាំង ដើម្បីបង្ហាញហាងនៅលើផែនទី។',
  'Location services are turned off.': 'សេវាកម្មទីតាំងត្រូវបានបិទ។',
  'Location permission was not granted.': 'មិនបានអនុញ្ញាតសិទ្ធិទីតាំងទេ។',
  'Attendance recorded.': 'បានកត់ត្រាវត្តមាន។',
  'A code will be sent to the Telegram chat already linked to your account.':
      'លេខកូដនឹងផ្ញើទៅ Telegram ដែលបានភ្ជាប់ជាមួយគណនីរបស់អ្នក។',
  'Schedule': 'កាលវិភាគ',
  'Applications': 'ពាក្យស្នើសុំ',
  'Welcome back': 'សូមស្វាគមន៍មកវិញ',
  'Create account': 'បង្កើតគណនី',
  'Full name': 'ឈ្មោះពេញ',
  'Phone': 'ទូរស័ព្ទ',
  'Email': 'អ៊ីមែល',
  'Password': 'ពាក្យសម្ងាត់',
  'Sign in': 'ចូលគណនី',
  'Register': 'ចុះឈ្មោះ',
  'Already have an account?': 'មានគណនីរួចហើយមែនទេ?',
  'Create an account': 'បង្កើតគណនី',
  'Forgot password?': 'ភ្លេចពាក្យសម្ងាត់?',
  'API settings': 'ការកំណត់ API',
  'Explore demo (no server required)': 'សាកល្បង (មិនត្រូវការម៉ាស៊ីនមេ)',
  'OFFLINE PREVIEW · sample data only':
      'មើលសាកល្បងក្រៅបណ្ដាញ · ទិន្នន័យគំរូប៉ុណ្ណោះ',
  'Hello': 'សួស្តី',
  'Find your glow': 'ស្វែងរកភាពស្រស់ស្អាតរបស់អ្នក',
  'Beauty, bookings & opportunities': 'សម្រស់ ការកក់ និងឱកាស',
  'Explore Glowly': 'ស្វែងយល់ពី Glowly',
  'Search': 'ស្វែងរក',
  'Add new': 'បន្ថែមថ្មី',
  'No records found': 'រកមិនឃើញទិន្នន័យ',
  'Retry': 'ព្យាយាមម្ដងទៀត',
  'Save': 'រក្សាទុក',
  'Edit profile': 'កែប្រែប្រវត្តិរូប',
  'Chat': 'ជជែក',
  'Send message': 'ផ្ញើសារ',
  'API connection': 'ការតភ្ជាប់ API',
  'Log out': 'ចាកចេញ',
  'Name': 'ឈ្មោះ',
  'Address': 'អាសយដ្ឋាន',
  'Language': 'ភាសា',
  'English': 'អង់គ្លេស',
  'ភាសាខ្មែរ': 'ភាសាខ្មែរ',
  'Theme': 'រូបរាង',
  'Light': 'ភ្លឺ',
  'Dark': 'ងងឹត',
  'Dark theme': 'រូបរាងងងឹត',
  'Beauty starts with you': 'សម្រស់ចាប់ផ្តើមពីអ្នក',
  'Connecting…': 'កំពុងភ្ជាប់…',
  'Services': 'សេវាកម្ម',
  'Notifications': 'ការជូនដំណឹង',
  'Manage salons': 'គ្រប់គ្រងហាង',
  'Categories': 'ប្រភេទ',
  'Payments': 'ការទូទាត់',
  'Reviews': 'ការវាយតម្លៃ',
  'Favorites': 'ចំណូលចិត្ត',
  'My favorites': 'ចំណូលចិត្តរបស់ខ្ញុំ',
  'No favorites yet': 'មិនទាន់មានហាងក្នុងចំណូលចិត្តទេ',
  'Tap the heart on a salon to save it here.':
      'ចុចរូបបេះដូងលើហាង ដើម្បីរក្សាទុកនៅទីនេះ។',
  'Explore salons': 'ស្វែងរកហាង',
  'Remove favorite': 'ដកចេញពីចំណូលចិត្ត',
  'Save salon': 'រក្សាទុកហាង',
  'Reschedule booking': 'ប្តូរពេលការកក់',
  'Choose date & time': 'ជ្រើសរើសថ្ងៃ និងម៉ោង',
  'Confirm': 'បញ្ជាក់',
  'Booking summary': 'សេចក្តីសង្ខេបការកក់',
  'Date': 'កាលបរិច្ឆេទ',
  'Time': 'ម៉ោង',
  'Review booking': 'ពិនិត្យការកក់',
  'Confirm new time': 'បញ្ជាក់ពេលថ្មី',
  'Choose a service': 'សូមជ្រើសរើសសេវាកម្ម',
  'Choose staff, date and time': 'សូមជ្រើសរើសបុគ្គលិក ថ្ងៃ និងម៉ោង',
  'Read reviews': 'មើលការវាយតម្លៃ',
  'Apply now': 'ដាក់ពាក្យឥឡូវនេះ',
  'Book appointment': 'កក់ពេលណាត់',
  'Choose date': 'ជ្រើសរើសកាលបរិច្ឆេទ',
  'Choose time': 'ជ្រើសរើសម៉ោង',
  'Confirm booking': 'បញ្ជាក់ការកក់',
  'Staff': 'បុគ្គលិក',
  'Edit': 'កែប្រែ',
  'Delete': 'លុប',
  'Cancel': 'បោះបង់',
  'Delete this record?': 'លុបទិន្នន័យនេះមែនទេ?',
  'Change password': 'ប្ដូរពាក្យសម្ងាត់',
  'Current password': 'ពាក្យសម្ងាត់បច្ចុប្បន្ន',
  'New password': 'ពាក្យសម្ងាត់ថ្មី',
  'Confirm new password': 'បញ្ជាក់ពាក្យសម្ងាត់ថ្មី',
  'Update password': 'ធ្វើបច្ចុប្បន្នភាពពាក្យសម្ងាត់',
  'Use at least 8 characters and make both new passwords match.':
      'ប្រើយ៉ាងតិច ៨ តួអក្សរ ហើយបញ្ចូលពាក្យសម្ងាត់ថ្មីឱ្យដូចគ្នា។',
  'Password reset is not available yet':
      'មិនទាន់អាចកំណត់ពាក្យសម្ងាត់ឡើងវិញបានទេ',
  'Cancel booking': 'បោះបង់ការកក់',
  'Start service': 'ចាប់ផ្តើមសេវាកម្ម',
  'Complete service': 'បញ្ចប់សេវាកម្ម',
  'Reject booking': 'បដិសេធការកក់',
  'Write a review': 'សរសេរការវាយតម្លៃ',
  'Booking history': 'ប្រវត្តិការកក់',
  'No history yet': 'មិនទាន់មានប្រវត្តិទេ',
  'Payment': 'ការទូទាត់',
  'Amount': 'ចំនួនទឹកប្រាក់',
  'Payment status': 'ស្ថានភាពទូទាត់',
  'Payment method': 'វិធីសាស្ត្រទូទាត់',
  'Create payment record': 'បង្កើតកំណត់ត្រាទូទាត់',
  'This creates a pending payment record. It does not charge your bank account.':
      'វាបង្កើតកំណត់ត្រាទូទាត់ដែលកំពុងរង់ចាំប៉ុណ្ណោះ។ វាមិនដកប្រាក់ពីគណនីធនាគាររបស់អ្នកទេ។',
  'Complete payment using your salon’s KHQR instructions. The salon confirms receipt.':
      'សូមទូទាត់តាមការណែនាំ KHQR របស់ហាង។ ហាងនឹងបញ្ជាក់ពេលទទួលប្រាក់។',
  'Mark as read': 'សម្គាល់ថាបានអាន',
  'Confirm payment received': 'បញ្ជាក់ថាបានទទួលប្រាក់',
  'Rating': 'ពិន្ទុ',
  'Comment': 'មតិយោបល់',
  'Submit': 'ដាក់ស្នើ',
  'Verification code': 'លេខកូដផ្ទៀងផ្ទាត់',
  'Verify code': 'ផ្ទៀងផ្ទាត់លេខកូដ',
  'Verified': 'បានផ្ទៀងផ្ទាត់',
  'Telegram code verified.': 'បានផ្ទៀងផ្ទាត់លេខកូដ Telegram។',
  'If the account details match, a verification code has been sent.':
      'ប្រសិនបើព័ត៌មានត្រូវគ្នា លេខកូដផ្ទៀងផ្ទាត់នឹងត្រូវបានផ្ញើ។',
  'Reset password': 'កំណត់ពាក្យសម្ងាត់ឡើងវិញ',
  'Filter by city': 'ត្រងតាមទីក្រុង',
  'Available times': 'ម៉ោងដែលអាចកក់បាន',
  'Choose a service, staff member, and date to see available times.':
      'ជ្រើសរើសសេវាកម្ម បុគ្គលិក និងកាលបរិច្ឆេទ ដើម្បីមើលម៉ោងដែលអាចកក់បាន។',
  'No available times for this date. Choose another date or staff member.':
      'មិនមានម៉ោងទំនេរសម្រាប់ថ្ងៃនេះទេ។ សូមជ្រើសរើសថ្ងៃ ឬបុគ្គលិកផ្សេង។',
  'Link Telegram': 'ភ្ជាប់ Telegram',
  'Set up Telegram OTP for password resets.':
      'រៀបចំ OTP តាម Telegram សម្រាប់កំណត់ពាក្យសម្ងាត់ឡើងវិញ។',
  'Telegram account linked.': 'បានភ្ជាប់គណនី Telegram។',
};
