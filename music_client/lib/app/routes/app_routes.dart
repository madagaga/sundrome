part of 'app_pages.dart';

abstract class Routes {
  Routes._();
  
  static const navigation = _Paths.navigation;
  static const home = _Paths.home;
  static const library = _Paths.library;
  static const search = _Paths.search;
  static const player = _Paths.player;
  static const settings = _Paths.settings;
  static const detail = _Paths.detail;
}

abstract class _Paths {
  _Paths._();
  
  static const navigation = '/';
  static const home = '/home';
  static const library = '/library';
  static const search = '/search';
  static const player = '/player';
  static const settings = '/settings';
  static const detail = '/detail';
}
