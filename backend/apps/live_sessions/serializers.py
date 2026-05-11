from rest_framework import serializers

from apps.quizzes.serializers import QuizSerializer

from .models import LiveAnswer, LiveParticipant, LiveSession


class LiveParticipantSerializer(serializers.ModelSerializer):
    class Meta:
        model = LiveParticipant
        fields = ["id", "display_name", "score", "correct_answers", "joined_at"]


class LiveSessionSerializer(serializers.ModelSerializer):
    quiz = QuizSerializer(read_only=True)
    quiz_id = serializers.IntegerField(write_only=True)
    participants = LiveParticipantSerializer(many=True, read_only=True)

    class Meta:
        model = LiveSession
        fields = [
            "id",
            "quiz",
            "quiz_id",
            "code",
            "status",
            "current_question_index",
            "question_duration_seconds",
            "participants",
            "created_at",
            "started_at",
            "ended_at",
        ]
        read_only_fields = ["code", "status", "current_question_index", "created_at", "started_at", "ended_at"]


class LiveAnswerSerializer(serializers.ModelSerializer):
    class Meta:
        model = LiveAnswer
        fields = ["id", "participant", "question", "selected_option", "text_answer", "is_correct", "points_awarded", "response_time_ms"]
        read_only_fields = ["is_correct", "points_awarded"]
