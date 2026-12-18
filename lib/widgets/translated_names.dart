import 'package:flutter/material.dart';
import '../core/services/name_translation_service.dart';

/// Construit son enfant en fournissant une table de traduction
/// FR → langue courante pour une liste de noms (catégories, continents,
/// pays…).
///
/// - première visite : traduit en asynchrone (le widget s'affiche
///   immédiatement puis se met à jour) ;
/// - visites suivantes : lecture synchrone du cache ⇒ aucun clignotement ;
/// - re-traduit automatiquement si la langue change pendant la vie du
///   widget, ou si la liste de noms change.
class TranslatedNames extends StatefulWidget {
  final List<String> names;
  final Widget Function(BuildContext context, Map<String, String> translations)
      builder;

  const TranslatedNames({
    super.key,
    required this.names,
    required this.builder,
  });

  @override
  State<TranslatedNames> createState() => _TranslatedNamesState();
}

class _TranslatedNamesState extends State<TranslatedNames> {
  Map<String, String> _translations = {};
  String? _lang;
  String? _namesSignature;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync(Localizations.localeOf(context).languageCode);
  }

  @override
  void didUpdateWidget(covariant TranslatedNames oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync(_lang ?? Localizations.localeOf(context).languageCode);
  }

  void _sync(String lang) {
    final signature = NameTranslationService.namesSignature(widget.names);
    if (lang == _lang && signature == _namesSignature) return;
    _lang = lang;
    _namesSignature = signature;

    final cached = NameTranslationService().cachedNames(widget.names, lang);
    if (cached != null) {
      // Cache complet : application synchrone, pas de clignotement.
      _translations = cached;
      return;
    }
    _loadAsync(lang, signature);
  }

  Future<void> _loadAsync(String lang, String signature) async {
    final translations = await NameTranslationService().translateNames(
      names: widget.names,
      targetLang: lang,
    );
    if (!mounted || _lang != lang || _namesSignature != signature) return;
    setState(() => _translations = translations);
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _translations);
  }
}
