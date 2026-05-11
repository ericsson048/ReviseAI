from rest_framework import serializers

from .models import (
    AnswerOption,
    Question,
    Quiz,
    SnowboardCharacter,
    SnowboardQuiz,
    SnowboardQuestion,
    SnowboardPath,
    SnowboardAnswer,
    SnowboardGameSession,
    SnowboardUserAnswer,
)


class AnswerOptionSerializer(serializers.ModelSerializer):
    class Meta:
        model = AnswerOption
        fields = ["id", "text", "is_correct", "order"]


class QuestionSerializer(serializers.ModelSerializer):
    options = AnswerOptionSerializer(many=True)

    class Meta:
        model = Question
        fields = ["id", "text", "question_type", "explanation", "points", "order", "options"]

    def create(self, validated_data):
        options_data = validated_data.pop("options", [])
        question = Question.objects.create(**validated_data)
        for option in options_data:
            AnswerOption.objects.create(question=question, **option)
        return question


class QuizSerializer(serializers.ModelSerializer):
    questions = QuestionSerializer(many=True, required=False)

    class Meta:
        model = Quiz
        fields = ["id", "course", "title", "description", "is_ai_generated", "created_at", "questions"]
        read_only_fields = ["is_ai_generated", "created_at"]

    def create(self, validated_data):
        questions_data = validated_data.pop("questions", [])
        quiz = Quiz.objects.create(owner=self.context["request"].user, **validated_data)
        for question_data in questions_data:
            options_data = question_data.pop("options", [])
            question = Question.objects.create(quiz=quiz, **question_data)
            for option_data in options_data:
                AnswerOption.objects.create(question=question, **option_data)
        return quiz


# ============= Snowboard Quiz Serializers =============

class SnowboardAnswerSerializer(serializers.ModelSerializer):
    class Meta:
        model = SnowboardAnswer
        fields = ["id", "option_a", "option_b", "option_c", "correct_option", "explanation"]


class SnowboardPathSerializer(serializers.ModelSerializer):
    answer = SnowboardAnswerSerializer(read_only=True)

    class Meta:
        model = SnowboardPath
        fields = ["id", "position", "label", "path_type", "answer", "order"]


class SnowboardQuestionDetailSerializer(serializers.ModelSerializer):
    paths = SnowboardPathSerializer(many=True, read_only=True)

    class Meta:
        model = SnowboardQuestion
        fields = ["id", "text", "explanation", "order", "paths"]


class SnowboardQuestionListSerializer(serializers.ModelSerializer):
    class Meta:
        model = SnowboardQuestion
        fields = ["id", "text", "order"]


class SnowboardQuizListSerializer(serializers.ModelSerializer):
    class Meta:
        model = SnowboardQuiz
        fields = ["id", "title", "description", "difficulty", "total_questions", "is_published", "created_at"]


class SnowboardQuizDetailSerializer(serializers.ModelSerializer):
    questions = SnowboardQuestionDetailSerializer(many=True, read_only=True)

    class Meta:
        model = SnowboardQuiz
        fields = [
            "id",
            "title",
            "description",
            "difficulty",
            "total_questions",
            "time_limit_per_question",
            "points_per_correct_answer",
            "is_published",
            "created_at",
            "questions",
        ]


class SnowboardUserAnswerSerializer(serializers.ModelSerializer):
    class Meta:
        model = SnowboardUserAnswer
        fields = ["id", "question", "path_taken", "selected_option", "is_correct", "points_earned", "time_taken"]


class SnowboardGameSessionSerializer(serializers.ModelSerializer):
    user_answers = SnowboardUserAnswerSerializer(many=True, read_only=True)

    class Meta:
        model = SnowboardGameSession
        fields = [
            "id",
            "quiz",
            "status",
            "score",
            "total_points_possible",
            "questions_answered",
            "started_at",
            "completed_at",
            "user_answers",
        ]
        read_only_fields = ["started_at", "completed_at"]


# ============= Snowboard Character Serializers =============

class SnowboardCharacterSerializer(serializers.ModelSerializer):
    """
    Serializes a SnowboardCharacter with an `is_unlocked` computed field.

    A character is considered unlocked for the requesting user when:
      - it is the default character (is_default=True), OR
      - the user's xp_points >= the character's xp_threshold.

    The serializer expects the request to be available via `context['request']`.
    """

    is_unlocked = serializers.SerializerMethodField()

    class Meta:
        model = SnowboardCharacter
        fields = ["id", "key", "name", "emoji", "xp_threshold", "is_default", "is_unlocked"]

    def get_is_unlocked(self, obj: SnowboardCharacter) -> bool:
        if obj.is_default:
            return True
        request = self.context.get("request")
        if request is None or not request.user.is_authenticated:
            return False
        profile = getattr(request.user, "profile", None)
        if profile is None:
            return False
        return profile.xp_points >= obj.xp_threshold
