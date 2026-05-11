from drf_spectacular.utils import OpenApiExample, extend_schema, inline_serializer
from rest_framework import permissions, serializers, status
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.courses.models import Course
from apps.courses.serializers import CourseSerializer

from .services.content_generation import CourseContentGenerator


class CourseSummaryView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(
        tags=["ai"],
        request=None,
        responses=CourseSerializer,
        examples=[OpenApiExample("Processed", value={"status": "ready"})],
    )
    def post(self, request, course_id: int):
        try:
            course = Course.objects.get(id=course_id, owner=request.user)
        except Course.DoesNotExist:
            return Response(
                {"error": "Cours introuvable."},
                status=status.HTTP_404_NOT_FOUND,
            )
        # Regénère le contenu IA synchroniquement
        CourseContentGenerator().process_course(course)
        # Retourne le cours complet avec toutes les données générées
        return Response(CourseSerializer(course, context={"request": request}).data)


class CourseChatView(APIView):
    permission_classes = [permissions.IsAuthenticated]

    @extend_schema(
        tags=["ai"],
        request=inline_serializer(
            name="CourseChatRequest",
            fields={"question": serializers.CharField()},
        ),
        responses=inline_serializer(
            name="CourseChatResponse",
            fields={"answer": serializers.CharField()},
        ),
        examples=[
            OpenApiExample(
                "Question",
                request_only=True,
                value={"question": "Explique ce cours simplement."},
            ),
            OpenApiExample(
                "Answer",
                response_only=True,
                value={"answer": "Voici une explication basee sur le document..."},
            ),
        ],
    )
    def post(self, request, course_id: int):
        try:
            course = Course.objects.get(id=course_id, owner=request.user)
        except Course.DoesNotExist:
            return Response(
                {"error": "Cours introuvable."},
                status=status.HTTP_404_NOT_FOUND,
            )
        question = request.data.get("question", "")
        if not question.strip():
            return Response(
                {"error": "La question ne peut pas être vide."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        answer = CourseContentGenerator().chat_with_course(course, question)
        return Response({"answer": answer})