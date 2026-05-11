from django.urls import include, path
from rest_framework.routers import DefaultRouter

from .views import QuizViewSet, SnowboardCharacterViewSet, SnowboardQuizViewSet, SnowboardGameSessionViewSet, SnowboardHistoryViewSet

# Routeur principal pour les quiz standards (préfixe vide en dernier)
router = DefaultRouter()
router.register("snowboard-characters", SnowboardCharacterViewSet, basename="snowboard-character")
router.register("snowboard-sessions", SnowboardGameSessionViewSet, basename="snowboard-session")
router.register("snowboard-history", SnowboardHistoryViewSet, basename="snowboard-history")
router.register("snowboard", SnowboardQuizViewSet, basename="snowboard-quiz")
router.register("", QuizViewSet, basename="quizzes")

urlpatterns = [path("", include(router.urls))]
