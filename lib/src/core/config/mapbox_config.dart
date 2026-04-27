class MapboxConfig {

  static const accessToken  = "YOUR_MAPBOX_TOKEN";

  static String forwardGeocodingUrl(String query) =>
      'https://api.mapbox.com/search/geocode/v6/forward?q=$query&autocomplete=true&limit=6&language=en&access_token=$accessToken';

  static String reverseGeocodingUrl({
    required double latitude,
    required double longitude,
  }) =>
      'https://api.mapbox.com/search/geocode/v6/reverse?longitude=$longitude&latitude=$latitude&limit=1&language=en&access_token=$accessToken';
}
