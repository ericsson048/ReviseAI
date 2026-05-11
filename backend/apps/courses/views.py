import threading

from django.db import transaction
from rest_framework import permissions, viewsets
from rest_framework.decorators import action
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.response import Response
from rest_framework import status

from apps.ai.services.content_generation import CourseContentGenerator

from .models import Course
from .serializers import CourseSerializer


class CourseViewSet(viewsets.ModelViewSet):
    queryset = Course.objects.none()
    serializer_class = CourseSerializer
    permission_classes = [permissions.IsAuthenticated]
    parser_classes = [MultiPartParser, FormParser]

    def get_queryset(self):
        return Course.objects.filter(owner=self.request.user)

    def perform_create(self, serializer):
        uploaded_file = self.request.FILES.get("file")
        course = serializer.save(
            owner=self.request.user,
            original_filename=getattr(uploaded_file, "name", ""),
            content_type=getattr(uploaded_file, "content_type", ""),
        )
        transaction.on_commit(lambda: self._process_course_async(course.id))

    @action(detail=True, methods=["post"])
    def reprocess(self, request, pk=None):
        course = self.get_object()
        course.status = Course.Status.PROCESSING
        course.save(update_fields=["status", "updated_at"])
        self._process_course_async(course.id)
        return Response(self.get_serializer(course).data, status=status.HTTP_202_ACCEPTED)

    def _process_course_async(self, course_id: int) -> None:
        thread = threading.Thread(target=self._process_course, args=(course_id,), daemon=True)
        thread.start()

    def _process_course(self, course_id: int) -> None:
        course = Course.objects.get(id=course_id)
        CourseContentGenerator().process_course(course)
