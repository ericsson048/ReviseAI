from django.conf import settings
from django.db import models

from apps.courses.models import Course


class Quiz(models.Model):
    owner = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="quizzes")
    course = models.ForeignKey(Course, on_delete=models.SET_NULL, null=True, blank=True, related_name="quizzes")
    title = models.CharField(max_length=255)
    description = models.TextField(blank=True)
    is_ai_generated = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self) -> str:
        return self.title


class Question(models.Model):
    class QuestionType(models.TextChoices):
        MCQ = "mcq", "QCM"
        TRUE_FALSE = "true_false", "Vrai/Faux"
        OPEN = "open", "Question ouverte"

    quiz = models.ForeignKey(Quiz, on_delete=models.CASCADE, related_name="questions")
    text = models.TextField()
    question_type = models.CharField(max_length=20, choices=QuestionType.choices, default=QuestionType.MCQ)
    explanation = models.TextField(blank=True)
    points = models.PositiveIntegerField(default=100)
    order = models.PositiveIntegerField(default=0)

    class Meta:
        ordering = ["order", "id"]


class AnswerOption(models.Model):
    question = models.ForeignKey(Question, on_delete=models.CASCADE, related_name="options")
    text = models.TextField()
    is_correct = models.BooleanField(default=False)
    order = models.PositiveIntegerField(default=0)

    class Meta:
        ordering = ["order", "id"]


class SnowboardQuiz(models.Model):
    """Quiz de snowboard interactif avec chemins d'obstacles"""
    class Difficulty(models.TextChoices):
        EASY = "easy", "Facile"
        MEDIUM = "medium", "Moyen"
        HARD = "hard", "Difficile"

    owner = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="snowboard_quizzes")
    course = models.ForeignKey(Course, on_delete=models.SET_NULL, null=True, blank=True, related_name="snowboard_quizzes")
    title = models.CharField(max_length=255, default="Snowboard Quiz Adventure")
    description = models.TextField(blank=True, default="Répondez à des questions en descendant la pente enneigée!")
    
    # Paramètres du jeu
    difficulty = models.CharField(max_length=20, choices=Difficulty.choices, default=Difficulty.MEDIUM)
    total_questions = models.PositiveIntegerField(default=5)
    time_limit_per_question = models.PositiveIntegerField(default=30, help_text="Secondes")
    points_per_correct_answer = models.PositiveIntegerField(default=100)
    
    # Progression
    is_published = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return f"{self.title} - {self.get_difficulty_display()}"


class SnowboardQuestion(models.Model):
    """Question dans un quiz de snowboard"""
    quiz = models.ForeignKey(SnowboardQuiz, on_delete=models.CASCADE, related_name="questions")
    text = models.TextField()
    explanation = models.TextField(blank=True, help_text="Explication si la réponse est fausse")
    order = models.PositiveIntegerField(default=0)
    
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["order", "id"]

    def __str__(self):
        return f"Q{self.order}: {self.text[:50]}"


class SnowboardPath(models.Model):
    """Chemin/obstacle dans le jeu. Une question peut avoir plusieurs chemins (max 3)"""
    class PathType(models.TextChoices):
        CORRECT = "correct", "Chemin correct"
        WRONG = "wrong", "Mauvais chemin"

    question = models.ForeignKey(SnowboardQuestion, on_delete=models.CASCADE, related_name="paths")
    path_type = models.CharField(max_length=20, choices=PathType.choices, default=PathType.WRONG)
    position = models.PositiveIntegerField(default=0, help_text="0=gauche, 1=centre, 2=droite")  # 0, 1, 2
    label = models.CharField(max_length=100, default="", help_text="Label visible au joueur (optionnel)")
    order = models.PositiveIntegerField(default=0)

    class Meta:
        ordering = ["order", "position"]
        unique_together = ["question", "position"]

    def __str__(self):
        return f"Path {self.position} ({self.get_path_type_display()}) - Q{self.question.order}"


class SnowboardAnswer(models.Model):
    """Réponse pour un chemin correct (contient les options de réponse MCQ)"""
    path = models.OneToOneField(SnowboardPath, on_delete=models.CASCADE, related_name="answer", limit_choices_to={"path_type": "correct"})
    
    # Les options de réponse
    option_a = models.TextField(verbose_name="Option A")
    option_b = models.TextField(verbose_name="Option B")
    option_c = models.TextField(verbose_name="Option C")
    correct_option = models.CharField(max_length=1, choices=[("A", "A"), ("B", "B"), ("C", "C")], verbose_name="Option correcte")
    
    explanation = models.TextField(blank=True)

    def __str__(self):
        return f"Answer for Path {self.path.position} - Correct: {self.correct_option}"


class SnowboardGameSession(models.Model):
    """Session de jeu d'un joueur"""
    class Status(models.TextChoices):
        IN_PROGRESS = "in_progress", "En cours"
        COMPLETED = "completed", "Terminé"
        ABANDONED = "abandoned", "Abandonné"

    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="snowboard_sessions")
    quiz = models.ForeignKey(SnowboardQuiz, on_delete=models.CASCADE, related_name="sessions")
    
    status = models.CharField(max_length=20, choices=Status.choices, default=Status.IN_PROGRESS)
    score = models.PositiveIntegerField(default=0)
    total_points_possible = models.PositiveIntegerField(default=0)
    questions_answered = models.PositiveIntegerField(default=0)
    
    started_at = models.DateTimeField(auto_now_add=True)
    completed_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ["-started_at"]

    def __str__(self):
        return f"{self.user} - {self.quiz.title} ({self.get_status_display()})"


class SnowboardUserAnswer(models.Model):
    """Réponse donnée par l'utilisateur pour une question"""
    session = models.ForeignKey(SnowboardGameSession, on_delete=models.CASCADE, related_name="user_answers")
    question = models.ForeignKey(SnowboardQuestion, on_delete=models.CASCADE)
    path_taken = models.ForeignKey(SnowboardPath, on_delete=models.CASCADE)
    
    selected_option = models.CharField(max_length=1, choices=[("A", "A"), ("B", "B"), ("C", "C"), ("X", "Pas de réponse")])
    is_correct = models.BooleanField(default=False)
    points_earned = models.PositiveIntegerField(default=0)
    time_taken = models.PositiveIntegerField(help_text="En secondes")
    
    answered_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["answered_at"]

    def __str__(self):
        return f"{self.session.user} - Q{self.question.order}: {self.selected_option} ({'✓' if self.is_correct else '✗'})"


class SnowboardCharacter(models.Model):
    """Personnage de snowboard débloquable par les joueurs"""
    key = models.SlugField(max_length=50, unique=True, help_text="Identifiant unique (slug)")
    name = models.CharField(max_length=100)
    emoji = models.CharField(max_length=10, help_text="Emoji rendu sur la pente")
    xp_threshold = models.PositiveIntegerField(default=0, help_text="XP requis pour débloquer ce personnage")
    is_default = models.BooleanField(default=False, help_text="Personnage disponible par défaut sans XP requis")

    class Meta:
        ordering = ["xp_threshold", "key"]

    def __str__(self) -> str:
        return f"{self.emoji} {self.name} (XP: {self.xp_threshold})"


class SnowboardCharacterUnlock(models.Model):
    """Personnage débloqué par un utilisateur"""
    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="unlocked_characters",
    )
    character = models.ForeignKey(
        SnowboardCharacter,
        on_delete=models.CASCADE,
        related_name="unlocks",
    )
    unlocked_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-unlocked_at"]
        unique_together = [("user", "character")]

    def __str__(self) -> str:
        return f"{self.user.username} — {self.character.name}"
