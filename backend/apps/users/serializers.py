from django.contrib.auth import get_user_model
from django.contrib.auth.password_validation import validate_password
from rest_framework import serializers

from apps.quizzes.models import SnowboardQuiz

from .models import ActivityFeed, Badge, Challenge, Friendship, Notification, UserAchievement, UserProfile

User = get_user_model()


class UserProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model = UserProfile
        fields = ["role", "avatar_url", "xp_points", "streak_days"]


class UserSerializer(serializers.ModelSerializer):
    profile = UserProfileSerializer(read_only=True)

    class Meta:
        model = User
        fields = ["id", "username", "email", "first_name", "last_name", "profile"]


class PublicUserSerializer(serializers.ModelSerializer):
    """Serializer public pour afficher un utilisateur dans la liste d'amis."""
    profile = UserProfileSerializer(read_only=True)

    class Meta:
        model = User
        fields = ["id", "username", "first_name", "last_name", "profile"]


class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True)
    role = serializers.ChoiceField(choices=UserProfile.Role.choices, default=UserProfile.Role.STUDENT)

    class Meta:
        model = User
        fields = ["id", "username", "email", "password", "first_name", "last_name", "role"]

    def validate_password(self, value: str) -> str:
        validate_password(value)
        return value

    def create(self, validated_data):
        role = validated_data.pop("role", UserProfile.Role.STUDENT)
        password = validated_data.pop("password")
        user = User(**validated_data)
        user.set_password(password)
        user.save()
        UserProfile.objects.create(user=user, role=role)
        return user


class FriendshipSerializer(serializers.ModelSerializer):
    from_user = PublicUserSerializer(read_only=True)
    to_user = PublicUserSerializer(read_only=True)

    class Meta:
        model = Friendship
        fields = ["id", "from_user", "to_user", "status", "created_at"]


class NotificationSerializer(serializers.ModelSerializer):
    sender = PublicUserSerializer(read_only=True)
    recipient = serializers.PrimaryKeyRelatedField(
        queryset=User.objects.all(), write_only=True
    )

    class Meta:
        model = Notification
        fields = [
            "id",
            "recipient",
            "sender",
            "notif_type",
            "title",
            "message",
            "is_read",
            "data",
            "created_at",
        ]


class ChallengeSerializer(serializers.ModelSerializer):
    challenger = PublicUserSerializer(read_only=True)
    challenged = PublicUserSerializer(read_only=True)
    quiz = serializers.PrimaryKeyRelatedField(
        queryset=SnowboardQuiz.objects.all(),
        write_only=True,
    )
    quiz_title = serializers.SerializerMethodField()

    class Meta:
        model = Challenge
        fields = [
            "id",
            "challenger",
            "challenged",
            "quiz",
            "quiz_title",
            "status",
            "challenger_score",
            "challenged_score",
            "message",
            "expires_at",
            "created_at",
        ]

    def get_quiz_title(self, obj) -> str:
        return obj.quiz.title if obj.quiz else ""


class ActivityFeedSerializer(serializers.ModelSerializer):
    user = PublicUserSerializer(read_only=True)

    class Meta:
        model = ActivityFeed
        fields = [
            "id",
            "user",
            "activity_type",
            "title",
            "description",
            "data",
            "created_at",
        ]


class BadgeSerializer(serializers.ModelSerializer):
    class Meta:
        model = Badge
        fields = ["id", "key", "name", "description", "emoji", "xp_reward"]


class UserAchievementSerializer(serializers.ModelSerializer):
    badge = BadgeSerializer(read_only=True)

    class Meta:
        model = UserAchievement
        fields = ["id", "badge", "earned_at"]


class UserProfileDetailSerializer(serializers.ModelSerializer):
    """Profil enrichi avec niveau et progression."""
    level = serializers.IntegerField(read_only=True)
    xp_to_next_level = serializers.IntegerField(read_only=True)
    level_progress = serializers.FloatField(read_only=True)

    class Meta:
        model = UserProfile
        fields = ["role", "avatar_url", "xp_points", "streak_days", "level", "xp_to_next_level", "level_progress"]
