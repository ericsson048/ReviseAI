from django.contrib import admin

from .models import (
    AnswerOption,
    Question,
    Quiz,
    SnowboardQuiz,
    SnowboardQuestion,
    SnowboardPath,
    SnowboardAnswer,
    SnowboardGameSession,
    SnowboardUserAnswer,
    SnowboardCharacter,
    SnowboardCharacterUnlock,
)

admin.site.register(Quiz)
admin.site.register(Question)
admin.site.register(AnswerOption)


# Snowboard Quiz Admin
@admin.register(SnowboardQuiz)
class SnowboardQuizAdmin(admin.ModelAdmin):
    list_display = ["title", "difficulty", "total_questions", "is_published", "created_at"]
    list_filter = ["difficulty", "is_published", "created_at"]
    search_fields = ["title"]


@admin.register(SnowboardQuestion)
class SnowboardQuestionAdmin(admin.ModelAdmin):
    list_display = ["text", "quiz", "order"]
    list_filter = ["quiz"]


@admin.register(SnowboardPath)
class SnowboardPathAdmin(admin.ModelAdmin):
    list_display = ["question", "position", "path_type", "label"]
    list_filter = ["path_type"]


@admin.register(SnowboardAnswer)
class SnowboardAnswerAdmin(admin.ModelAdmin):
    list_display = ["path", "correct_option"]


@admin.register(SnowboardGameSession)
class SnowboardGameSessionAdmin(admin.ModelAdmin):
    list_display = ["user", "quiz", "status", "score", "started_at"]
    list_filter = ["status", "quiz"]
    search_fields = ["user__username"]


@admin.register(SnowboardUserAnswer)
class SnowboardUserAnswerAdmin(admin.ModelAdmin):
    list_display = ["session", "question", "selected_option", "is_correct", "points_earned"]
    list_filter = ["is_correct"]


@admin.register(SnowboardCharacter)
class SnowboardCharacterAdmin(admin.ModelAdmin):
    list_display = ["emoji", "name", "key", "xp_threshold", "is_default"]
    list_filter = ["is_default"]
    search_fields = ["name", "key"]
    prepopulated_fields = {"key": ("name",)}


@admin.register(SnowboardCharacterUnlock)
class SnowboardCharacterUnlockAdmin(admin.ModelAdmin):
    list_display = ["user", "character", "unlocked_at"]
    list_filter = ["character"]
    search_fields = ["user__username", "character__name"]
