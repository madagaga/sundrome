part of 'app_pages.dart';

abstract class Routes {
  Routes._();
  
  static const NAVIGATION = _Paths.NAVIGATION;
  static const HOME = _Paths.HOME;
  static const LIBRARY = _Paths.LIBRARY;
  static const SEARCH = _Paths.SEARCH;
  static const PLAYER = _Paths.PLAYER;
  static const SETTINGS = _Paths.SETTINGS;
  static const DETAIL = _Paths.DETAIL;
}

abstract class _Paths {
  _Paths._();
  
  static const NAVIGATION = '/';
  static const HOME = '/home';
  static const LIBRARY = '/library';
  static const SEARCH = '/search';
  static const PLAYER = '/player';
  static const SETTINGS = '/settings';
  static const DETAIL = '/detail';
}
