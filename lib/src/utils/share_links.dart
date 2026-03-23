class ShareLinks {
  const ShareLinks._();

  static const String _baseUrl = 'https://garcon.app';

  static String restaurant(String restaurantId) => '$_baseUrl/r/$restaurantId';

  static String topList({String city = 'all'}) => '$_baseUrl/top?city=$city';

  static String savedList(String listId) => '$_baseUrl/l/$listId';
}
