class AppLinks {
  AppLinks._();

  static const String baseUrl = 'https://dassbet.onrender.com';


  static String lienInvitation(String code) => '$baseUrl/#/invite/$code';
}
