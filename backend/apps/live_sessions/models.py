import random
import string

from django.conf import settings
from django.db import models

from apps.quizzes.models import AnswerOption, Question, Quiz


def generate_session_code(length: int = 6) -> str:
    return "".join(random.choices(string.ascii_uppercase + string.digits, k=length))


class LiveSession(models.Model):
    class Status(models.TextChoices):
        WAITING = "waiting", "En attente"
        RUNNING = "running", "En cours"
        ENDED = "ended", "Terminée"

    host = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="hosted_live_sessions")
    quiz = models.ForeignKey(Quiz, on_delete=models.CASCADE, related_name="live_sessions")
    code = models.CharField(max_length=12, unique=True, default=generate_session_code)
    status = models.CharField(max_length=20, choices=Status.choices, default=Status.WAITING)
    current_question = models.ForeignKey(Question, null=True, blank=True, on_delete=models.SET_NULL)
    current_question_index = models.PositiveIntegerField(default=0)
    question_duration_seconds = models.PositiveIntegerField(default=20)
    started_at = models.DateTimeField(null=True, blank=True)
    ended_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]


class LiveParticipant(models.Model):
    session = models.ForeignKey(LiveSession, on_delete=models.CASCADE, related_name="participants")
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, null=True, blank=True)
    display_name = models.CharField(max_length=120)
    score = models.PositiveIntegerField(default=0)
    correct_answers = models.PositiveIntegerField(default=0)
    joined_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = [("session", "user")]
        ordering = ["-score", "joined_at"]


class LiveAnswer(models.Model):
    participant = models.ForeignKey(LiveParticipant, on_delete=models.CASCADE, related_name="answers")
    question = models.ForeignKey(Question, on_delete=models.CASCADE)
    selected_option = models.ForeignKey(AnswerOption, null=True, blank=True, on_delete=models.SET_NULL)
    text_answer = models.TextField(blank=True)
    is_correct = models.BooleanField(default=False)
    points_awarded = models.PositiveIntegerField(default=0)
    response_time_ms = models.PositiveIntegerField(default=0)
    submitted_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        unique_together = [("participant", "question")]
