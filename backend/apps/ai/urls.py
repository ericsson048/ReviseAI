from django.urls import path

from .views import CourseChatView, CourseSummaryView

urlpatterns = [
    path("courses/<int:course_id>/summary/", CourseSummaryView.as_view(), name="ai-course-summary"),
    path("courses/<int:course_id>/chat/", CourseChatView.as_view(), name="ai-course-chat"),
]
