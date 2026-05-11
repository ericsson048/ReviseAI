import 'package:flutter/widgets.dart';

import '../screens/ai_chat_tutor_screen.dart';
import '../screens/ai_summary_screen.dart';
import '../screens/course_detail_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/join_quiz_screen.dart';
import '../screens/leaderboard_screen.dart';
import '../screens/library_screen.dart';
import '../screens/live_quiz_session_screen.dart';
import '../screens/login_register_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/quiz_interface_screen.dart';
import '../screens/r_viseai_live_logo_screen.dart';
import '../screens/friends_screen.dart';
import '../screens/snowboard_quizzes_screen.dart';
import '../screens/stats_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/upload_course_screen.dart';

class AppRoutes {
  static const splash = '/';
  static const logo = '/logo';
  static const login = '/login';
  static const register = '/register';
  static const dashboard = '/dashboard';
  static const uploadCourse = '/upload-course';
  static const library = '/library';
  static const courseDetail = '/course-detail';
  static const aiSummary = '/ai-summary';
  static const joinQuiz = '/join-quiz';
  static const liveQuiz = '/live-quiz';
  static const quizInterface = '/quiz-interface';
  static const leaderboard = '/leaderboard';
  static const aiChatTutor = '/ai-chat-tutor';
  static const profile = '/profile';
  static const snowboardQuizzes = '/snowboard-quizzes';
  static const friends = '/friends';
  static const stats = '/stats';

  static final Map<String, WidgetBuilder> routes = {
    splash: (_) => const SplashScreen(),
    logo: (_) => const ReviseAiLiveLogoScreen(),
    login: (_) => const LoginScreen(),
    register: (_) => const RegisterScreen(),
    dashboard: (_) => const DashboardScreen(),
    uploadCourse: (_) => const UploadCourseScreen(),
    library: (_) => const LibraryScreen(),
    courseDetail: (_) => const CourseDetailScreen(),
    aiSummary: (_) => const AiSummaryScreen(),
    joinQuiz: (_) => const JoinQuizScreen(),
    liveQuiz: (_) => const LiveQuizScreen(),
    quizInterface: (_) => const QuizInterfaceScreen(),
    leaderboard: (_) => const LeaderboardScreen(),
    aiChatTutor: (_) => const TutorScreen(),
    profile: (_) => const ProfileScreen(),
    snowboardQuizzes: (_) => const SnowboardQuizzesScreen(),
    friends: (_) => const FriendsScreen(),
    stats: (_) => const StatsScreen(),
  };
}
