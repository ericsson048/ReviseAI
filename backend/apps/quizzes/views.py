from rest_framework import permissions, status, viewsets
from rest_framework.decorators import action
from rest_framework.response import Response
from django.db import models as django_models
from django.shortcuts import get_object_or_404

from apps.courses.models import Course

from .models import (
    Quiz,
    SnowboardCharacter,
    SnowboardQuiz,
    SnowboardQuestion,
    SnowboardPath,
    SnowboardGameSession,
    SnowboardUserAnswer,
)
from .serializers import (
    QuizSerializer,
    SnowboardCharacterSerializer,
    SnowboardQuizDetailSerializer,
    SnowboardQuizListSerializer,
    SnowboardGameSessionSerializer,
    SnowboardQuestionDetailSerializer,
)
from .services import QuizGenerator, SnowboardQuizService, SnowboardQuizGenerator


class QuizViewSet(viewsets.ModelViewSet):
    queryset = Quiz.objects.none()
    serializer_class = QuizSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Quiz.objects.filter(owner=self.request.user).prefetch_related("questions__options")

    @action(detail=False, methods=["post"])
    def generate(self, request):
        course_id = request.data.get("course_id")
        count = int(request.data.get("count", 8))
        try:
            course = Course.objects.get(id=course_id, owner=request.user)
        except Course.DoesNotExist:
            return Response(
                {"error": "Cours introuvable. Vérifiez que ce cours vous appartient."},
                status=status.HTTP_404_NOT_FOUND,
            )
        quiz = QuizGenerator().generate_from_course(course=course, owner=request.user, count=count)
        return Response(self.get_serializer(quiz).data, status=201)


# ============= Snowboard Quiz ViewSets =============

class SnowboardQuizViewSet(viewsets.ModelViewSet):
    """ViewSet pour les quiz Snowboard"""
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return SnowboardQuiz.objects.filter(owner=self.request.user)

    def get_serializer_class(self):
        if self.action in ["list"]:
            return SnowboardQuizListSerializer
        return SnowboardQuizDetailSerializer

    def perform_create(self, serializer):
        serializer.save(owner=self.request.user)

    @action(detail=True, methods=["get"])
    def questions(self, request, pk=None):
        """Récupère toutes les questions du quiz avec leurs chemins"""
        quiz = self.get_object()
        questions = quiz.questions.prefetch_related("paths__answer")
        serializer = SnowboardQuestionDetailSerializer(questions, many=True)
        return Response(serializer.data)

    @action(detail=True, methods=["post"])
    def add_question(self, request, pk=None):
        """Ajoute une question au quiz"""
        quiz = self.get_object()
        service = SnowboardQuizService()

        try:
            question = service.add_question_with_paths(
                quiz=quiz,
                question_text=request.data.get("question_text"),
                correct_path_data=request.data.get("correct_path_data"),
                wrong_path_labels=request.data.get("wrong_path_labels"),
                order=request.data.get("order", 0),
                explanation=request.data.get("explanation", ""),
            )
            serializer = SnowboardQuestionDetailSerializer(question)
            return Response(serializer.data, status=status.HTTP_201_CREATED)
        except Exception as e:
            return Response({"error": str(e)}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["post"])
    def publish(self, request, pk=None):
        """Publie le quiz"""
        quiz = self.get_object()
        quiz.is_published = True
        quiz.save()
        return Response({"status": "Quiz publié"}, status=status.HTTP_200_OK)

    @action(detail=True, methods=["post"])
    def start_game(self, request, pk=None):
        """Démarre une session de jeu"""
        quiz = self.get_object()
        if not quiz.is_published:
            return Response({"error": "Le quiz n'est pas publié"}, status=status.HTTP_400_BAD_REQUEST)

        service = SnowboardQuizService()
        session = service.start_game_session(user=request.user, quiz=quiz)
        serializer = SnowboardGameSessionSerializer(session)
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    @action(detail=False, methods=["post"])
    def generate_from_course(self, request):
        """Génère un quiz Snowboard complet depuis un cours via l'IA"""
        course_id = request.data.get("course_id")
        count = int(request.data.get("count", 5))
        difficulty = request.data.get("difficulty", "medium")

        if not course_id:
            return Response({"error": "course_id est requis"}, status=status.HTTP_400_BAD_REQUEST)

        try:
            course = Course.objects.get(id=course_id, owner=request.user)
        except Course.DoesNotExist:
            return Response(
                {"error": "Cours introuvable. Vérifiez que ce cours vous appartient."},
                status=status.HTTP_404_NOT_FOUND,
            )

        try:
            quiz = SnowboardQuizGenerator().generate_from_course(
                course=course,
                owner=request.user,
                count=count,
                difficulty=difficulty,
            )
            serializer = SnowboardQuizListSerializer(quiz)
            return Response(serializer.data, status=status.HTTP_201_CREATED)
        except Exception as e:
            return Response({"error": str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)


class SnowboardGameSessionViewSet(viewsets.ModelViewSet):
    """ViewSet pour les sessions de jeu Snowboard"""
    permission_classes = [permissions.IsAuthenticated]
    serializer_class = SnowboardGameSessionSerializer

    def get_queryset(self):
        return SnowboardGameSession.objects.filter(user=self.request.user)

    @action(detail=True, methods=["get"])
    def next_question(self, request, pk=None):
        """Récupère la prochaine question de la session"""
        session = self.get_object()
        
        # Trouver la première question non répondue
        answered_question_ids = session.user_answers.values_list("question_id", flat=True)
        next_question = (
            session.quiz.questions.exclude(id__in=answered_question_ids).first()
        )

        if not next_question:
            # Toutes les questions ont été répondues
            service = SnowboardQuizService()
            service.complete_session(session)
            stats = service.get_game_stats(session)
            return Response({"status": "quiz_completed", "stats": stats}, status=status.HTTP_200_OK)

        serializer = SnowboardQuestionDetailSerializer(next_question)
        return Response(serializer.data, status=status.HTTP_200_OK)

    @action(detail=True, methods=["post"])
    def submit_answer(self, request, pk=None):
        """Soumet une réponse"""
        session = self.get_object()
        
        question_id = request.data.get("question_id")
        path_id = request.data.get("path_id")
        selected_option = request.data.get("selected_option")  # A, B, C
        time_taken = request.data.get("time_taken", 0)

        question = get_object_or_404(SnowboardQuestion, id=question_id, quiz=session.quiz)
        path = get_object_or_404(SnowboardPath, id=path_id, question=question)

        service = SnowboardQuizService()
        result = service.submit_answer(
            session=session,
            question=question,
            path=path,
            selected_option=selected_option,
            time_taken=time_taken,
        )

        return Response(result, status=status.HTTP_200_OK)

    @action(detail=True, methods=["post"])
    def skip_question(self, request, pk=None):
        """Saute une question"""
        session = self.get_object()
        question_id = request.data.get("question_id")
        
        question = get_object_or_404(SnowboardQuestion, id=question_id, quiz=session.quiz)
        
        # Enregistrer comme non répondue
        SnowboardUserAnswer.objects.create(
            session=session,
            question=question,
            path_taken=None,
            selected_option="X",
            is_correct=False,
            points_earned=0,
            time_taken=0,
        )
        
        session.questions_answered += 1
        session.save()
        
        return Response({"status": "Question sautée"}, status=status.HTTP_200_OK)

    @action(detail=True, methods=["get"])
    def stats(self, request, pk=None):
        """Récupère les stats de la session"""
        session = self.get_object()
        service = SnowboardQuizService()
        stats = service.get_game_stats(session)
        return Response(stats, status=status.HTTP_200_OK)


class SnowboardHistoryViewSet(viewsets.ViewSet):
    """Historique des parties et leaderboard."""
    permission_classes = [permissions.IsAuthenticated]

    @action(detail=False, methods=["get"])
    def my_history(self, request):
        """Historique des parties de l'utilisateur connecté."""
        sessions = (
            SnowboardGameSession.objects
            .filter(user=request.user, status=SnowboardGameSession.Status.COMPLETED)
            .select_related("quiz", "quiz__course")
            .prefetch_related("user_answers")
            .order_by("-completed_at")[:50]
        )
        data = []
        for s in sessions:
            correct = s.user_answers.filter(is_correct=True).count()
            total = s.questions_answered or 1
            data.append({
                "id": s.id,
                "quiz_id": s.quiz_id,
                "quiz_title": s.quiz.title if s.quiz else "",
                "course_title": s.quiz.course.title if s.quiz and s.quiz.course else "",
                "difficulty": s.quiz.difficulty if s.quiz else "",
                "score": s.score,
                "total_possible": s.total_points_possible,
                "correct_answers": correct,
                "questions_answered": total,
                "accuracy": round(correct / total * 100, 1),
                "completed_at": s.completed_at.isoformat() if s.completed_at else None,
            })
        return Response({"results": data, "count": len(data)})

    @action(detail=False, methods=["get"])
    def leaderboard(self, request):
        """Classement global des meilleurs scores par quiz."""
        quiz_id = request.query_params.get("quiz_id")
        limit = min(int(request.query_params.get("limit", 20)), 50)

        from django.contrib.auth import get_user_model
        from django.db.models import Max, Count, Avg

        User = get_user_model()

        qs = SnowboardGameSession.objects.filter(
            status=SnowboardGameSession.Status.COMPLETED
        ).select_related("user__profile", "quiz")

        if quiz_id:
            qs = qs.filter(quiz_id=quiz_id)

        # Meilleur score par utilisateur
        from django.db.models import OuterRef, Subquery
        best_sessions = (
            qs.values("user")
            .annotate(best_score=Max("score"), games_played=Count("id"))
            .order_by("-best_score")[:limit]
        )

        results = []
        for i, entry in enumerate(best_sessions, 1):
            try:
                user = User.objects.select_related("profile").get(id=entry["user"])
                profile = getattr(user, "profile", None)
                results.append({
                    "rank": i,
                    "user_id": user.id,
                    "username": user.username,
                    "display_name": f"{user.first_name} {user.last_name}".strip() or user.username,
                    "avatar_url": profile.avatar_url if profile else "",
                    "xp_points": profile.xp_points if profile else 0,
                    "best_score": entry["best_score"],
                    "games_played": entry["games_played"],
                    "is_me": user.id == request.user.id,
                })
            except User.DoesNotExist:
                pass

        return Response({"results": results, "count": len(results)})


# ============= Snowboard Character ViewSet =============

class SnowboardCharacterViewSet(viewsets.ReadOnlyModelViewSet):
    """
    Exposes snowboard characters with unlock status for the requesting user.

    GET /quizzes/snowboard-characters/
        Returns all characters with `is_unlocked` flag computed from the
        user's current xp_points.

    GET /quizzes/snowboard-characters/my_characters/
        Returns only the characters that are unlocked for the requesting user
        (default characters + those whose xp_threshold <= user's xp_points).
    """

    queryset = SnowboardCharacter.objects.all()
    serializer_class = SnowboardCharacterSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_serializer_context(self):
        # Ensure the request is forwarded so the serializer can compute is_unlocked.
        context = super().get_serializer_context()
        context["request"] = self.request
        return context

    @action(detail=False, methods=["get"], url_path="my_characters")
    def my_characters(self, request):
        """Returns only the characters unlocked for the requesting user."""
        profile = getattr(request.user, "profile", None)
        user_xp = profile.xp_points if profile else 0

        unlocked_qs = SnowboardCharacter.objects.filter(
            django_models.Q(is_default=True) | django_models.Q(xp_threshold__lte=user_xp)
        )
        serializer = self.get_serializer(unlocked_qs, many=True)
        return Response(serializer.data)
