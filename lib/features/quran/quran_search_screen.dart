import 'dart:async';

import 'package:amarislam/app/routes.dart';
import 'package:amarislam/core/app_log.dart';
import 'package:amarislam/core/widgets/state_views.dart';
import 'package:amarislam/features/quran/quran_controller.dart';
import 'package:amarislam/features/quran/quran_repository.dart';
import 'package:amarislam/features/quran/quran_search.dart';
import 'package:amarislam/features/quran/surah_name.dart';
import 'package:amarislam/localization/locale_controller.dart';
import 'package:amarislam/theme/app_fonts.dart';
import 'package:amarislam/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Searches the text of every verse: Arabic (with or without vowel marks),
/// Bangla or English, or a reference such as 2:255.
class QuranSearchScreen extends StatefulWidget {
  const QuranSearchScreen({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  State<QuranSearchScreen> createState() => _QuranSearchScreenState();
}

class _QuranSearchScreenState extends State<QuranSearchScreen> {
  static const _limit = 100;

  final _repository = Get.find<QuranRepository>();
  final _surahs = Get.put(QuranController());
  late final _input = TextEditingController(text: widget.initialQuery);

  Timer? _debounce;
  String _query = '';
  List<SearchHit>? _hits;
  bool _searching = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery.trim().isNotEmpty) _search(widget.initialQuery);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _input.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(value));
  }

  Future<void> _search(String value) async {
    final query = value.trim();
    _query = query;
    if (query.isEmpty) {
      setState(() {
        _hits = null;
        _searching = false;
        _failed = false;
      });
      return;
    }
    setState(() {
      _searching = true;
      _failed = false;
    });
    try {
      final index = await _repository.searchIndex();
      // A newer search may have started while the index was being built.
      if (!mounted || _query != query) return;
      setState(() {
        _hits = index.search(query, limit: _limit);
        _searching = false;
      });
    } catch (e) {
      AppLog.error('quran_search', e);
      if (!mounted || _query != query) return;
      setState(() {
        _searching = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: TextField(
        controller: _input,
        autofocus: widget.initialQuery.isEmpty,
        textInputAction: TextInputAction.search,
        onChanged: _onChanged,
        onSubmitted: _search,
        decoration: InputDecoration(
          hintText: 'search_ayah_hint'.tr,
          border: InputBorder.none,
        ),
      ),
    ),
    body: _body(),
  );

  Widget _body() {
    if (_failed) return ErrorStateView(onRetry: () => _search(_input.text));
    if (_searching) return const LoadingView();
    final hits = _hits;
    if (hits == null) return EmptyView(message: 'search_help'.tr);
    if (hits.isEmpty) return EmptyView(message: 'no_results'.tr);
    final more = hits.length == _limit;
    return ListView.separated(
      itemCount: hits.length + (more ? 1 : 0),
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) => i == hits.length
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'results_limit'.trParams({'n': l10n.number(_limit)}),
                textAlign: TextAlign.center,
              ),
            )
          : _hit(hits[i]),
    );
  }

  Widget _hit(SearchHit hit) => Obx(() {
    final name = _surahs.surah(hit.surah)?.localName ?? '';
    return ListTile(
      title: Text(
        hit.text,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        textDirection: hit.arabic ? TextDirection.rtl : TextDirection.ltr,
        style: hit.arabic
            ? const TextStyle(
                fontFamily: AppFonts.quran,
                fontSize: 22,
                height: 1.8,
              )
            : const TextStyle(fontSize: 15),
      ),
      subtitle: Text(
        '$name ${l10n.number('${hit.surah}:${hit.ayah}')}',
        style: TextStyle(color: context.colors.primary),
      ),
      onTap: () => Get.toNamed(Routes.surahPath(hit.surah, ayah: hit.ayah)),
    );
  });
}
