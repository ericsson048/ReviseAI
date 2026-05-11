from django.conf import settings
from django.db import models


class UserProfile(models.Model):

    class Role(models.TextChoices):
        STUDENT = "student", "Étudiant"
        TEACHER = "teacher", "Professeur"

    user = models.OneToOneField(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="profile")
    role = models.CharField(max_length=20, choices=Role.choices, default=Role.STUDENT)
    avatar_url = models.URLField(blank=True)
    xp_points = models.PositiveIntegerField(default=0)
    streak_days = models.PositiveIntegerField(default=0)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self) -> str:
        return f"{self.user.username} ({self.role})"

    @property
    def level(self) -> int:
        """Niveau basé sur les XP : 1 niveau tous les 200 XP."""
        return max(1, self.xp_points // 200 + 1)

    @property
    def xp_to_next_level(self) -> int:
        return 200 - (self.xp_points % 200)

    @property
    def level_progress(self) -> float:
        return (self.xp_points % 200) / 200


class Badge(models.Model):
    """Badge débloquable par les utilisateurs."""
    key = models.CharField(max_length=50, unique=True)
    name = models.CharField(max_length=100)
    description = models.TextField()
    emoji = models.CharField(max_length=10, default="🏅")
    xp_reward = models.PositiveIntegerField(default=50)

    def __str__(self) -> str:
        return f"{self.emoji} {self.name}"


class UserAchievement(models.Model):
    """Badge obtenu par un utilisateur."""
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="achievements")
    badge = models.ForeignKey(Badge, on_delete=models.CASCADE)
    earned_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-earned_at"]
        unique_together = [("user", "badge")]

    def __str__(self) -> str:
        return f"{self.user.username} — {self.badge.name}"


class Friendship(models.Model):
    class Status(models.TextChoices):
        PENDING = "pending", "En attente"
        ACCEPTED = "accepted", "Accepté"
        DECLINED = "declined", "Refusé"

    from_user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="sent_requests",
    )
    to_user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="received_requests",
    )
    status = models.CharField(
        max_length=20,
        choices=Status.choices,
        default=Status.PENDING,
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-created_at"]
        unique_together = [("from_user", "to_user")]

    def __str__(self) -> str:
        return f"{self.from_user.username} → {self.to_user.username} ({self.status})"


class Notification(models.Model):
    class Type(models.TextChoices):
        FRIEND_REQUEST = "friend_request", "Demande d'amitié"
        FRIEND_ACCEPTED = "friend_accepted", "Amitié acceptée"
        CHALLENGE_RECEIVED = "challenge_received", "Défi reçu"
        CHALLENGE_COMPLETED = "challenge_completed", "Défi terminé"
        ACTIVITY = "activity", "Activité"

    recipient = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="notifications",
    )
    sender = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="sent_notifications",
    )
    notif_type = models.CharField(max_length=30, choices=Type.choices)
    title = models.CharField(max_length=200)
    message = models.TextField()
    is_read = models.BooleanField(default=False)
    data = models.JSONField(default=dict)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self) -> str:
        return f"[{self.notif_type}] → {self.recipient.username}"


class Challenge(models.Model):
    class Status(models.TextChoices):
        PENDING = "pending", "En attente"
        ACCEPTED = "accepted", "Accepté"
        COMPLETED = "completed", "Terminé"
        DECLINED = "declined", "Refusé"
        EXPIRED = "expired", "Expiré"

    challenger = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="sent_challenges",
    )
    challenged = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="received_challenges",
    )
    quiz = models.ForeignKey(
        "quizzes.SnowboardQuiz",
        on_delete=models.CASCADE,
        related_name="challenges",
    )
    status = models.CharField(
        max_length=20,
        choices=Status.choices,
        default=Status.PENDING,
    )
    challenger_score = models.PositiveIntegerField(default=0)
    challenged_score = models.PositiveIntegerField(null=True, blank=True)
    challenger_session = models.ForeignKey(
        "quizzes.SnowboardGameSession",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="challenger_challenges",
    )
    challenged_session = models.ForeignKey(
        "quizzes.SnowboardGameSession",
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name="challenged_challenges",
    )
    message = models.CharField(max_length=200, blank=True)
    expires_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self) -> str:
        return f"{self.challenger.username} → {self.challenged.username} ({self.status})"


class ActivityFeed(models.Model):
    class ActivityType(models.TextChoices):
        QUIZ_COMPLETED = "quiz_completed", "Quiz terminé"
        CHALLENGE_WON = "challenge_won", "Défi gagné"
        CHALLENGE_LOST = "challenge_lost", "Défi perdu"
        FRIEND_ADDED = "friend_added", "Ami ajouté"
        STREAK_MILESTONE = "streak_milestone", "Série de jours"
        XP_MILESTONE = "xp_milestone", "Palier XP"

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="activities",
    )
    activity_type = models.CharField(max_length=30, choices=ActivityType.choices)
    title = models.CharField(max_length=200)
    description = models.TextField(blank=True)
    data = models.JSONField(default=dict)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self) -> str:
        return f"{self.user.username} - {self.activity_type}"
