from rest_framework import permissions, viewsets
from rest_framework.decorators import action
from rest_framework.response import Response

from .models import LiveParticipant, LiveSession
from .serializers import LiveParticipantSerializer, LiveSessionSerializer
from .services import LiveSessionService


class LiveSessionViewSet(viewsets.ModelViewSet):
    queryset = LiveSession.objects.none()
    serializer_class = LiveSessionSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return LiveSession.objects.filter(host=self.request.user).select_related("quiz").prefetch_related("participants", "quiz__questions__options")

    def perform_create(self, serializer):
        serializer.save(host=self.request.user)

    @action(detail=False, methods=["post"])
    def join(self, request):
        participant = LiveSessionService().join(
            code=request.data["code"],
            user=request.user,
            display_name=request.data.get("display_name", ""),
        )
        return Response(LiveParticipantSerializer(participant).data)

    @action(detail=True, methods=["post"])
    def start(self, request, pk=None):
        session = LiveSessionService().start(self.get_object())
        return Response(self.get_serializer(session).data)

    @action(detail=True, methods=["post"])
    def next_question(self, request, pk=None):
        session = LiveSessionService().next_question(self.get_object())
        return Response(self.get_serializer(session).data)

    @action(detail=True, methods=["get"])
    def leaderboard(self, request, pk=None):
        return Response(LiveSessionService().leaderboard(self.get_object()))


class PublicLiveSessionViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = LiveSession.objects.none()
    serializer_class = LiveSessionSerializer
    permission_classes = [permissions.IsAuthenticated]
    lookup_field = "code"

    def get_queryset(self):
        return LiveSession.objects.all().select_related("quiz").prefetch_related("participants", "quiz__questions__options")
