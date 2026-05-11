"""
Gamification service — XP, badges, activité.
Appelé après chaque session snowboard complétée.
"""
from __future__ import annotations

from django.contrib.auth import get_user_model
from django.db import transaction

from .models import ActivityFeed, Badge, UserAchievement, UserProfile

User = get_user_model()

# ─────────────────────────────────────────────
#  XP REWARDS
# ─────────────────────────────────────────────
XP_QUIZ_COMPLETE = 30
XP_PERFECT_SCORE = 50       # 100% bonnes réponses
XP_FIRST_QUIZ = 100         # premier quiz ever
XP_PER_CORRECT = 5          # par bonne réponse

# ─────────────────────────────────────────────
#  BADGE DEFINITIONS
# ─────────────────────────────────────────────
BADGE_DEFINITIONS = [
    {
        "key": "first_quiz",
        "name": "Premier pas",
        "description": "Terminer ton premier quiz Snowboard",
        "emoji": "🎿",
        "xp_reward": 100,
    },
    {
        "key": "perfect_score",
        "name": "Parfait!",
        "description": "Obtenir 100% de bonnes réponses dans un quiz",
        "emoji": "⭐",
        "xp_reward": 150,
    },
    {
        "key": "quiz_5",
        "name": "Habitué",
        "description": "Terminer 5 quiz Snowboard",
        "emoji": "🏂",
        "xp_reward": 75,
    },
    {
        "key": "quiz_20",
        "name": "Vétéran",
        "description": "Terminer 20 quiz Snowboard",
        "emoji": "🏆",
        "xp_reward": 200,
    },
    {
        "key": "streak_3",
        "name": "En feu",
        "description": "Jouer 3 jours consécutifs",
        "emoji": "🔥",
        "xp_reward": 60,
    },
    {
        "key": "streak_7",
        "name": "Semaine parfaite",
        "description": "Jouer 7 jours consécutifs",
        "emoji": "💎",
        "xp_reward": 150,
    },
    {
        "key": "xp_500",
        "name": "Montée en puissance",
        "description": "Atteindre 500 XP",
        "emoji": "⚡",
        "xp_reward": 0,
    },
    {
        "key": "xp_1000",
        "name": "Expert",
        "description": "Atteindre 1000 XP",
        "emoji": "🌟",
        "xp_reward": 0,
    },
    {
        "key": "social_first_friend",
        "name": "Pas seul",
        "description": "Ajouter ton premier ami",
        "emoji": "👥",
        "xp_reward": 50,
    },
]


def ensure_badges_exist():
    """Crée les badges manquants en base (idempotent)."""
    for defn in BADGE_DEFINITIONS:
        Badge.objects.get_or_create(key=defn["key"], defaults=defn)


# ─────────────────────────────────────────────
#  MAIN ENTRY POINT
# ─────────────────────────────────────────────

@transaction.atomic
def award_session_xp(session) -> dict:
    """
    Appelé quand une session snowboard est complétée.
    Retourne un dict avec les XP gagnés et les badges débloqués.
    """
    ensure_badges_exist()

    user = session.user
    profile, _ = UserProfile.objects.get_or_create(user=user)

    correct = session.user_answers.filter(is_correct=True).count()
    total = session.questions_answered or 1
    accuracy = correct / total

    # ── Calcul XP ──────────────────────────────
    xp_earned = XP_QUIZ_COMPLETE + correct * XP_PER_CORRECT
    is_perfect = accuracy == 1.0 and total > 0
    if is_perfect:
        xp_earned += XP_PERFECT_SCORE

    # Premier quiz ever ?
    completed_count = _completed_sessions_count(user)
    is_first = completed_count == 1
    if is_first:
        xp_earned += XP_FIRST_QUIZ

    old_xp = profile.xp_points
    old_level = profile.level
    profile.xp_points += xp_earned
    profile.save(update_fields=["xp_points"])

    new_level = profile.level
    leveled_up = new_level > old_level

    # ── Badges ─────────────────────────────────
    new_badges = []

    if is_first:
        badge = _try_award_badge(user, "first_quiz")
        if badge:
            new_badges.append(badge)

    if is_perfect:
        badge = _try_award_badge(user, "perfect_score")
        if badge:
            new_badges.append(badge)

    if completed_count >= 5:
        badge = _try_award_badge(user, "quiz_5")
        if badge:
            new_badges.append(badge)

    if completed_count >= 20:
        badge = _try_award_badge(user, "quiz_20")
        if badge:
            new_badges.append(badge)

    if profile.xp_points >= 500:
        badge = _try_award_badge(user, "xp_500")
        if badge:
            new_badges.append(badge)

    if profile.xp_points >= 1000:
        badge = _try_award_badge(user, "xp_1000")
        if badge:
            new_badges.append(badge)

    # XP des badges
    for badge in new_badges:
        if badge.xp_reward > 0:
            profile.xp_points += badge.xp_reward
            xp_earned += badge.xp_reward
    if new_badges:
        profile.save(update_fields=["xp_points"])

    # ── Activité ───────────────────────────────
    quiz_title = session.quiz.title if session.quiz else "Quiz"
    ActivityFeed.objects.create(
        user=user,
        activity_type=ActivityFeed.ActivityType.QUIZ_COMPLETED,
        title=f"Quiz terminé : {quiz_title}",
        description=f"Score : {session.score} pts • {correct}/{total} bonnes réponses • +{xp_earned} XP",
        data={
            "session_id": session.id,
            "quiz_id": session.quiz_id,
            "score": session.score,
            "correct": correct,
            "total": total,
            "xp_earned": xp_earned,
        },
    )

    return {
        "xp_earned": xp_earned,
        "total_xp": profile.xp_points,
        "level": profile.level,
        "leveled_up": leveled_up,
        "old_level": old_level,
        "new_badges": [
            {"key": b.key, "name": b.name, "emoji": b.emoji, "xp_reward": b.xp_reward}
            for b in new_badges
        ],
    }


@transaction.atomic
def award_friend_badge(user) -> None:
    """Appelé quand un utilisateur accepte sa première amitié."""
    ensure_badges_exist()
    profile, _ = UserProfile.objects.get_or_create(user=user)
    badge = _try_award_badge(user, "social_first_friend")
    if badge and badge.xp_reward > 0:
        profile.xp_points += badge.xp_reward
        profile.save(update_fields=["xp_points"])

    ActivityFeed.objects.create(
        user=user,
        activity_type=ActivityFeed.ActivityType.FRIEND_ADDED,
        title="Nouvel ami ajouté!",
        description="Tu as accepté une demande d'amitié.",
        data={},
    )


# ─────────────────────────────────────────────
#  HELPERS
# ─────────────────────────────────────────────

def _try_award_badge(user, key: str) -> Badge | None:
    """Attribue un badge si pas encore obtenu. Retourne le badge ou None."""
    try:
        badge = Badge.objects.get(key=key)
    except Badge.DoesNotExist:
        return None
    _, created = UserAchievement.objects.get_or_create(user=user, badge=badge)
    return badge if created else None


def _completed_sessions_count(user) -> int:
    from apps.quizzes.models import SnowboardGameSession
    return SnowboardGameSession.objects.filter(
        user=user,
        status=SnowboardGameSession.Status.COMPLETED,
    ).count()
