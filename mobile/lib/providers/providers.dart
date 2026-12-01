import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/analytics.dart';
import '../models/ranking.dart';
import '../services/data_service.dart';

String _msg(Object e) => e is ApiException ? e.message : 'Erro inesperado: $e';

/// Aba atual da navegação inferior (permite que o dashboard abra o ranking completo).
class NavProvider extends ChangeNotifier {
  int index = 0;
  void go(int i) {
    index = i;
    notifyListeners();
  }
}

/// Visão geral (usada pelo Dashboard e pela tela de Análises).
class OverviewProvider extends ChangeNotifier {
  OverviewProvider(this._api);
  final DataService _api;
  Overview? overview;
  bool loading = false, fromCache = false;
  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final r = await _api.overview();
      overview = r.data;
      fromCache = r.fromCache;
    } catch (e) {
      error = _msg(e);
    }
    loading = false;
    notifyListeners();
  }
}

/// Top do dashboard por dimensão.
class DashboardProvider extends ChangeNotifier {
  DashboardProvider(this._api);
  final DataService _api;
  String dimension = 'geral';
  List<RankingItem> top = [];
  bool loading = false, fromCache = false;
  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final r = await _api.ranking(dimension: dimension, limit: 10, cache: true);
      top = r.data.items;
      fromCache = r.fromCache;
    } catch (e) {
      error = _msg(e);
      top = [];
    }
    loading = false;
    notifyListeners();
  }

  void setDimension(String d) {
    if (d == dimension) return;
    dimension = d;
    load();
  }
}

/// Ranking completo com busca, filtros, ordenação e paginação infinita.
class RankingProvider extends ChangeNotifier {
  RankingProvider(this._api);
  final DataService _api;
  static const pageSize = 20;

  String dimension = 'geral', order = 'desc', search = '';
  String? department;
  List<RankingItem> items = [];
  List<Department> departments = [];
  int total = 0, _page = 0;
  bool loading = false, loadingMore = false, hasMore = false;
  String? error;
  Timer? _debounce;
  int _request = 0; // descarta respostas de buscas antigas

  Future<void> init() async {
    _loadDepartments();
    await reload();
  }

  Future<void> _loadDepartments() async {
    try {
      departments = (await _api.departments()).data;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> reload() async {
    final req = ++_request;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final r = await _api.ranking(
          dimension: dimension, search: search, department: department, order: order, limit: pageSize);
      if (req != _request) return;
      items = r.data.items;
      total = r.data.meta.total;
      hasMore = r.data.meta.hasMore;
      _page = 1;
    } catch (e) {
      if (req != _request) return;
      error = _msg(e);
      items = [];
    }
    loading = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (loading || loadingMore || !hasMore) return;
    final req = _request;
    loadingMore = true;
    notifyListeners();
    try {
      final r = await _api.ranking(
          dimension: dimension,
          search: search,
          department: department,
          order: order,
          page: _page + 1,
          limit: pageSize);
      if (req == _request) {
        items = [...items, ...r.data.items];
        hasMore = r.data.meta.hasMore;
        _page++;
      }
    } catch (_) {
      // mantém a lista atual; o usuário pode rolar novamente para tentar
    }
    loadingMore = false;
    notifyListeners();
  }

  void setSearch(String v) {
    search = v;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), reload);
  }

  void setDimension(String d) {
    dimension = d;
    reload();
  }

  void setDepartment(String? d) {
    department = d;
    reload();
  }

  void toggleOrder() {
    order = order == 'desc' ? 'asc' : 'desc';
    reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

class MethodologyProvider extends ChangeNotifier {
  MethodologyProvider(this._api);
  final DataService _api;
  Methodology? methodology;
  List<SourceInfo> sources = [];
  bool loading = false, fromCache = false;
  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final r = await Future.wait([_api.methodology(), _api.sources()]);
      final m = r[0] as Fetched<Methodology>;
      final s = r[1] as Fetched<List<SourceInfo>>;
      methodology = m.data;
      sources = s.data;
      fromCache = m.fromCache || s.fromCache;
    } catch (e) {
      error = _msg(e);
    }
    loading = false;
    notifyListeners();
  }
}
