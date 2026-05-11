import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [
    Locale('fr'),
    Locale('en'),
  ];

  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = [
    _AppLocalizationsDelegate(),
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const _values = {
    'fr': {
      'appTitle': 'ReviseAI Live',
      'loginRequired': 'Connexion requise',
      'signIn': 'Se connecter',
      'addCourse': 'Ajouter un cours',
      'noDynamicCourse': 'Aucun cours dynamique disponible.',
      'selectOrAddCourse': 'Ajoute ou selectionne un cours pour afficher ses donnees reelles.',
      'noDynamicSummary': 'Aucun resume dynamique disponible.',
      'selectOrAddCourseForSummary': 'Selectionne ou ajoute un cours pour generer son resume IA.',
      'courseOverview': 'Apercu du cours',
      'resources': 'Ressources',
      'owner': 'Proprietaire',
      'keyPoints': 'Points cles',
      'definitions': 'Definitions',
      'liveSessions': 'Sessions live',
      'enterQuizCode': 'Entrer le code du quiz',
      'joinGame': 'Rejoindre',
      'recentSessions': 'Sessions recentes',
      'noLiveSession': 'Aucune session live creee pour le moment.',
      'leaderboard': 'Classement live',
      'noLiveScore': 'Aucun score live pour le moment.',
      'refresh': 'Actualiser',
      'aiTutor': 'Tuteur IA',
      'askTutorHint': 'Pose une question au tuteur IA...',
      'courseProcessingPending': 'Le contenu IA est en attente de traitement.',
      'generateQuiz': 'Generer un quiz',
      'startFlashQuiz': 'Demarrer le quiz',
      'nextQuestion': 'Question suivante',
      'startLive': 'Demarrer le live',
    },
    'en': {
      'appTitle': 'ReviseAI Live',
      'loginRequired': 'Sign-in required',
      'signIn': 'Sign in',
      'addCourse': 'Add a course',
      'noDynamicCourse': 'No dynamic course available.',
      'selectOrAddCourse': 'Add or select a course to display real data.',
      'noDynamicSummary': 'No dynamic summary available.',
      'selectOrAddCourseForSummary': 'Select or add a course to generate its AI summary.',
      'courseOverview': 'Course overview',
      'resources': 'Resources',
      'owner': 'Owner',
      'keyPoints': 'Key points',
      'definitions': 'Definitions',
      'liveSessions': 'Live sessions',
      'enterQuizCode': 'Enter quiz code',
      'joinGame': 'Join game',
      'recentSessions': 'Recent sessions',
      'noLiveSession': 'No live session has been created yet.',
      'leaderboard': 'Live leaderboard',
      'noLiveScore': 'No live score yet.',
      'refresh': 'Refresh',
      'aiTutor': 'AI Tutor',
      'askTutorHint': 'Ask your AI Tutor anything...',
      'courseProcessingPending': 'AI content is waiting to be processed.',
      'generateQuiz': 'Generate quiz',
      'startFlashQuiz': 'Start flash quiz',
      'nextQuestion': 'Next question',
      'startLive': 'Start live',
    },
  };

  String _text(String key) {
    return _values[locale.languageCode]?[key] ?? _values['fr']![key] ?? key;
  }

  String get appTitle => _text('appTitle');
  String get loginRequired => _text('loginRequired');
  String get signIn => _text('signIn');
  String get addCourse => _text('addCourse');
  String get noDynamicCourse => _text('noDynamicCourse');
  String get selectOrAddCourse => _text('selectOrAddCourse');
  String get noDynamicSummary => _text('noDynamicSummary');
  String get selectOrAddCourseForSummary => _text('selectOrAddCourseForSummary');
  String get courseOverview => _text('courseOverview');
  String get resources => _text('resources');
  String get owner => _text('owner');
  String get keyPoints => _text('keyPoints');
  String get definitions => _text('definitions');
  String get liveSessions => _text('liveSessions');
  String get enterQuizCode => _text('enterQuizCode');
  String get joinGame => _text('joinGame');
  String get recentSessions => _text('recentSessions');
  String get noLiveSession => _text('noLiveSession');
  String get leaderboard => _text('leaderboard');
  String get noLiveScore => _text('noLiveScore');
  String get refresh => _text('refresh');
  String get aiTutor => _text('aiTutor');
  String get askTutorHint => _text('askTutorHint');
  String get courseProcessingPending => _text('courseProcessingPending');
  String get generateQuiz => _text('generateQuiz');
  String get startFlashQuiz => _text('startFlashQuiz');
  String get nextQuestion => _text('nextQuestion');
  String get startLive => _text('startLive');
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return AppLocalizations.supportedLocales.any((supported) => supported.languageCode == locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture(AppLocalizations(locale));
  }

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppLocalizations> old) => false;
}
