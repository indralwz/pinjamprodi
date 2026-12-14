import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';

class AppState extends ChangeNotifier {
  AppState({required this.api, required this.store}) {
    api.onUnauthorized = () {
      user = null;
      api.token = null;
      items = [];
      loans = [];
      notices = [];
      stats = {};
      store.clear();
      notifyListeners();
    };
  }
  final Api api;
  final TokenStore store;
  User? user;
  bool ready = false;
  String? startupError;
  List<Inventory> items = [];
  List<Loan> loans = [];
  List<Notice> notices = [];
  Json stats = {};
  bool get isAdmin => user?.isAdmin ?? false;
  int get unread => notices.where((n) => !n.isRead).length;

  Future<void> initialize() async {
    startupError = null;
    ready = false;
    notifyListeners();
    try {
      api.token = await store.read();
      if (api.token != null) {
        user = User.fromJson(await api.request('GET', '/me') as Json);
        await refresh();
      }
    } on ApiFailure catch (e) {
      if (e.status != 401) startupError = e.message;
    } catch (_) {
      startupError = 'Sesi belum dapat dibuka. Silakan coba kembali.';
    }
    ready = true;
    notifyListeners();
  }

  Future<void> authenticate(Json data, {bool register = false}) async {
    final body =
        await api.request(
              'POST',
              register ? '/auth/register' : '/auth/login',
              data: data,
            )
            as Json;
    final token = body['access_token'] as String;
    await store.write(token);
    api.token = token;
    user = User.fromJson(body['user'] as Json);
    try {
      await refresh();
    } catch (_) {
      user = null;
      api.token = null;
      await store.clear();
      rethrow;
    }
    notifyListeners();
  }

  int _revision = 0;
  Future<void> refresh() async {
    if (user?.profileComplete != true) return;
    final revision = ++_revision;
    final result = await Future.wait([
      api.request('GET', '/items'),
      api.request('GET', '/loans'),
      api.request('GET', '/notifications'),
      api.request('GET', '/dashboard'),
    ]);
    if (user == null || revision != _revision) return;
    items = (result[0] as List)
        .map((j) => Inventory.fromJson(j as Json))
        .toList();
    loans = (result[1] as List).map((j) => Loan.fromJson(j as Json)).toList();
    notices = (result[2] as List)
        .map((j) => Notice.fromJson(j as Json))
        .toList();
    stats = result[3] as Json;
    notifyListeners();
  }

  Future<void> favorite(Inventory item) async {
    await api.request(
      item.isFavorite ? 'DELETE' : 'PUT',
      '/items/${item.id}/favorite',
    );
    await refresh();
  }

  Future<Loan> submitLoan(Json input) async {
    final result = Loan.fromJson(
      await api.request('POST', '/loans', data: input) as Json,
    );
    // A confirmed reservation is valid even if a subsequent sync fails.
    if (user != null) {
      loans = [result, ...loans.where((loan) => loan.id != result.id)];
      notifyListeners();
      await refresh().catchError((Object _) {});
    }
    return result;
  }

  Future<Loan> loanDetail(int id) async =>
      Loan.fromJson(await api.request('GET', '/loans/$id') as Json);

  Future<void> loanAction(
    int id,
    String action, {
    String note = '',
    String condition = '',
  }) async {
    await api.request(
      'POST',
      '/loans/$id/${action == 'cancel' ? 'cancel' : 'action'}',
      data: action == 'cancel'
          ? null
          : {'action': action, 'note': note, 'condition': condition},
    );
    await refresh();
  }

  Future<void> saveItem(Json input, {int? id}) async {
    await api.request(
      id == null ? 'POST' : 'PUT',
      id == null ? '/items' : '/items/$id',
      data: input,
    );
    await refresh();
  }

  Future<void> archiveItem(int id) async {
    await api.request('DELETE', '/items/$id');
    await refresh();
  }

  Future<void> saveProfile(Json input) async {
    user = User.fromJson(
      await api.request('PATCH', '/me', data: input) as Json,
    );
    try {
      await refresh();
    } on ApiFailure catch (e) {
      if (e.status != 401) startupError = e.message;
    }
    notifyListeners();
  }

  Future<void> markRead() async {
    await api.request('POST', '/notifications/read');
    await refresh();
  }

  Future<void> logout() async {
    await api.request('POST', '/auth/logout');
    await store.clear();
    api.token = null;
    user = null;
    items = [];
    loans = [];
    notices = [];
    stats = {};
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
