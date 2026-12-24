/// Application-wide constants for Haventra Wedding Planner
class AppConstants {
  AppConstants._();

  static const String appName = 'Haventra Wedding Planner';
  static const String companyName = 'Artigence Ai Hub';
  static const String appTagline = 'PLAN • CONNECT • CELEBRATE';
  static const String logoAssetPath = 'assets/images/haventra_logo.jpg';

  static const String tamilWeddingHallImageUrl =
      'https://upload.wikimedia.org/wikipedia/commons/thumb/5/57/Wedding_ceremony_in_Tamil_Nadu_01.jpg/960px-Wedding_ceremony_in_Tamil_Nadu_01.jpg';
  static const String tamilNadaswaramImageUrl =
      'https://upload.wikimedia.org/wikipedia/commons/thumb/4/43/Nadaswaram_being_performed_in_South_Indian_Marriage_JEG6777.JPG/960px-Nadaswaram_being_performed_in_South_Indian_Marriage_JEG6777.JPG';
  static const String tamilFeastImageUrl =
      'https://upload.wikimedia.org/wikipedia/commons/thumb/b/bc/Tamil_Nadu_Hindu_Marriage_Lunch.jpg/960px-Tamil_Nadu_Hindu_Marriage_Lunch.jpg';
  static const String tamilKolamImageUrl =
      'https://upload.wikimedia.org/wikipedia/commons/thumb/9/9d/Kolam%40TamilWedding.jpg/1280px-Kolam%40TamilWedding.jpg';

  /// Initial regional hubs across Tamil Nadu
  static const List<String> defaultLocations = [
    'Thiruvarur',
    'Nagapattinam',
    'Thanjavur',
    'Mayiladuthurai',
    'Thiruthuraipoondi',
  ];

  /// 9 primary customer service categories
  static const List<String> serviceCategories = [
    'Wedding Halls',
    'Photography',
    'Catering',
    'Decoration',
    'Makeup',
    'Mehendi',
    'Bridal Wear',
    'Groom Wear',
    'Jewellery',
    'Wedding Invitations',
    'DJ/Music',
    'Other Wedding Services',
  ];

  /// User persona roles
  static const String roleCustomer = 'Customer';
  static const String roleVendor = 'Wedding Vendor';
  static const String roleAdmin = 'Administrator';
}
