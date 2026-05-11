from django.contrib.auth import get_user_model
from django.db.models import Q
from drf_spectacular.utils import extend_schema
from rest_framework import generics, permissions, status
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework_simplejwt.tokens import RefreshToken

from apps.quizzes.models import SnowboardGameSession, SnowboardQuiz

from .models import ActivityFeed, Badge, Challenge, Friendship, Notification, UserAchievement
from .serializers import (
    ActivityFeedSerializer,
    BadgeSerializer,
    ChallengeSerializer,
    FriendshipSerializer,
    NotificationSerializer,
    PublicUserSerializer,
    RegisterSerializer,
    UserAchievementSerializer,
    UserProfileDetailSerializer,
    UserSerializer,
)

User = get_user_model()


# ─────────────────────────────────────────────
#  AUTH
# ─────────────────────────────────────────────

class RegisterView(generics.CreateAPIView):
    serializer_class = RegisterSerializer
    permission_classes = [permissions.AllowAny]

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()
        refresh = RefreshToken.for_user(user)
        return Response(
            {
                "user": UserSerializer(user).data,
                "refresh": str(refresh),
                "access": str(refresh.access_token),
            },
            status=201,
        )


class MeView(APIView):
    @extend_schema(tags=["users"], responses=UserSerializer)
    def get(self, request):
        return Response(UserSerializer(request.user).data)


# ─────────────────────────────────────────────
#  SEARCH USERS
# ─────────────────────────────────────────────

class UserSearchView(APIView):
    """Recherche d'utilisateurs par username ou nom."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        query = request.query_params.get("q", "").strip()
        if len(query) < 2:
            return Response({"results": []})

        users = (
            User.objects.filter(
                Q(username__icontains=query)
                | Q(first_name__icontains=query)
                | Q(last_name__icontains=query)
            )
            .exclude(id=request.user.id)
            .select_related("profile")[:20]
        )

        results = []
        for user in users:
            friendship_status = self._get_friendship_status(request.user, user)
            data = PublicUserSerializer(user).data
            data["friendship_status"] = friendship_status
            results.append(data)

        return Response({"results": results})

    def _get_friendship_status(self, me, other):
        """Retourne: 'none', 'pending_sent', 'pending_received', 'accepted'"""
        friendship = Friendship.objects.filter(
            Q(from_user=me, to_user=other) | Q(from_user=other, to_user=me)
        ).first()
        if not friendship:
            return "none"
        if friendship.status == Friendship.Status.ACCEPTED:
            return "accepted"
        if friendship.status == Friendship.Status.PENDING:
            if friendship.from_user == me:
                return "pending_sent"
            return "pending_received"
        return "none"


# ─────────────────────────────────────────────
#  FRIENDS LIST
# ─────────────────────────────────────────────

class FriendsListView(APIView):
    """Liste des amis acceptés."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        friendships = Friendship.objects.filter(
            Q(from_user=request.user) | Q(to_user=request.user),
            status=Friendship.Status.ACCEPTED,
        ).select_related("from_user__profile", "to_user__profile")

        friends = []
        for f in friendships:
            friend = f.to_user if f.from_user == request.user else f.from_user
            data = PublicUserSerializer(friend).data
            data["friendship_id"] = f.id
            friends.append(data)

        return Response({"results": friends, "count": len(friends)})


# ─────────────────────────────────────────────
#  PENDING REQUESTS
# ─────────────────────────────────────────────

class PendingRequestsView(APIView):
    """Demandes d'amitié reçues en attente."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        requests = Friendship.objects.filter(
            to_user=request.user,
            status=Friendship.Status.PENDING,
        ).select_related("from_user__profile")

        serializer = FriendshipSerializer(requests, many=True)
        return Response({"results": serializer.data, "count": requests.count()})


# ─────────────────────────────────────────────
#  SEND FRIEND REQUEST
# ─────────────────────────────────────────────

class SendFriendRequestView(APIView):
    """Envoyer une demande d'amitié."""
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        to_user_id = request.data.get("user_id")
        if not to_user_id:
            return Response({"error": "user_id est requis"}, status=status.HTTP_400_BAD_REQUEST)

        try:
            to_user = User.objects.get(id=to_user_id)
        except User.DoesNotExist:
            return Response({"error": "Utilisateur introuvable"}, status=status.HTTP_404_NOT_FOUND)

        if to_user == request.user:
            return Response({"error": "Tu ne peux pas t'ajouter toi-même"}, status=status.HTTP_400_BAD_REQUEST)

        existing = Friendship.objects.filter(
            Q(from_user=request.user, to_user=to_user)
            | Q(from_user=to_user, to_user=request.user)
        ).first()

        if existing:
            if existing.status == Friendship.Status.ACCEPTED:
                return Response({"error": "Vous êtes déjà amis"}, status=status.HTTP_400_BAD_REQUEST)
            if existing.status == Friendship.Status.PENDING:
                return Response({"error": "Une demande est déjà en attente"}, status=status.HTTP_400_BAD_REQUEST)
            existing.status = Friendship.Status.PENDING
            existing.from_user = request.user
            existing.to_user = to_user
            existing.save()
            # Notify the recipient
            Notification.objects.create(
                recipient=to_user,
                sender=request.user,
                notif_type=Notification.Type.FRIEND_REQUEST,
                title="Nouvelle demande d'amitié",
                message=f"{request.user.username} vous a envoyé une demande d'amitié.",
                data={"friendship_id": existing.id},
            )
            return Response(FriendshipSerializer(existing).data, status=status.HTTP_200_OK)

        friendship = Friendship.objects.create(
            from_user=request.user,
            to_user=to_user,
        )
        Notification.objects.create(
            recipient=to_user,
            sender=request.user,
            notif_type=Notification.Type.FRIEND_REQUEST,
            title="Nouvelle demande d'amitié",
            message=f"{request.user.username} vous a envoyé une demande d'amitié.",
            data={"friendship_id": friendship.id},
        )
        return Response(FriendshipSerializer(friendship).data, status=status.HTTP_201_CREATED)


# ─────────────────────────────────────────────
#  RESPOND TO REQUEST (accept / decline)
# ─────────────────────────────────────────────

class RespondFriendRequestView(APIView):
    """Accepter ou refuser une demande d'amitié."""
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, friendship_id):
        action = request.data.get("action")
        if action not in ("accept", "decline"):
            return Response(
                {"error": "action doit être 'accept' ou 'decline'"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            friendship = Friendship.objects.get(
                id=friendship_id,
                to_user=request.user,
                status=Friendship.Status.PENDING,
            )
        except Friendship.DoesNotExist:
            return Response({"error": "Demande introuvable"}, status=status.HTTP_404_NOT_FOUND)

        friendship.status = (
            Friendship.Status.ACCEPTED if action == "accept" else Friendship.Status.DECLINED
        )
        friendship.save()

        if action == "accept":
            # Notify the original requester
            Notification.objects.create(
                recipient=friendship.from_user,
                sender=request.user,
                notif_type=Notification.Type.FRIEND_ACCEPTED,
                title="Demande d'amitié acceptée",
                message=f"{request.user.username} a accepté votre demande d'amitié.",
                data={"friendship_id": friendship.id},
            )
            # Activity feed entries for both users
            ActivityFeed.objects.create(
                user=request.user,
                activity_type=ActivityFeed.ActivityType.FRIEND_ADDED,
                title=f"Nouvel ami : {friendship.from_user.username}",
                description=f"Vous êtes maintenant amis avec {friendship.from_user.username}.",
                data={"friend_id": friendship.from_user.id},
            )
            ActivityFeed.objects.create(
                user=friendship.from_user,
                activity_type=ActivityFeed.ActivityType.FRIEND_ADDED,
                title=f"Nouvel ami : {request.user.username}",
                description=f"Vous êtes maintenant amis avec {request.user.username}.",
                data={"friend_id": request.user.id},
            )

        return Response(FriendshipSerializer(friendship).data)


# ─────────────────────────────────────────────
#  REMOVE FRIEND
# ─────────────────────────────────────────────

class RemoveFriendView(APIView):
    """Supprimer un ami."""
    permission_classes = [permissions.IsAuthenticated]

    def delete(self, request, friendship_id):
        try:
            friendship = Friendship.objects.get(
                Q(from_user=request.user) | Q(to_user=request.user),
                id=friendship_id,
            )
        except Friendship.DoesNotExist:
            return Response({"error": "Relation introuvable"}, status=status.HTTP_404_NOT_FOUND)

        friendship.delete()
        return Response(status=status.HTTP_204_NO_CONTENT)


# ─────────────────────────────────────────────
#  NOTIFICATIONS
# ─────────────────────────────────────────────

class NotificationsView(APIView):
    """Liste des notifications non lues et récentes."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        notifications = (
            Notification.objects.filter(recipient=request.user)
            .select_related("sender__profile")
            .order_by("-created_at")[:50]
        )
        unread_count = Notification.objects.filter(
            recipient=request.user, is_read=False
        ).count()
        serializer = NotificationSerializer(notifications, many=True)
        return Response({"results": serializer.data, "unread_count": unread_count})


class MarkNotificationsReadView(APIView):
    """Marquer des notifications comme lues."""
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        ids = request.data.get("ids", None)
        qs = Notification.objects.filter(recipient=request.user, is_read=False)
        if ids:
            qs = qs.filter(id__in=ids)
        updated = qs.update(is_read=True)
        return Response({"marked_read": updated})


# ─────────────────────────────────────────────
#  CHALLENGES
# ─────────────────────────────────────────────

def _are_friends(user_a, user_b) -> bool:
    return Friendship.objects.filter(
        Q(from_user=user_a, to_user=user_b) | Q(from_user=user_b, to_user=user_a),
        status=Friendship.Status.ACCEPTED,
    ).exists()


class SendChallengeView(APIView):
    """Envoyer un défi snowboard à un ami."""
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request):
        friend_id = request.data.get("friend_id")
        quiz_id = request.data.get("quiz_id")
        message = request.data.get("message", "")

        if not friend_id or not quiz_id:
            return Response(
                {"error": "friend_id et quiz_id sont requis"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            friend = User.objects.get(id=friend_id)
        except User.DoesNotExist:
            return Response({"error": "Utilisateur introuvable"}, status=status.HTTP_404_NOT_FOUND)

        if not _are_friends(request.user, friend):
            return Response(
                {"error": "Vous devez être amis pour envoyer un défi"},
                status=status.HTTP_403_FORBIDDEN,
            )

        try:
            quiz = SnowboardQuiz.objects.get(id=quiz_id, is_published=True)
        except SnowboardQuiz.DoesNotExist:
            return Response(
                {"error": "Quiz introuvable ou non publié"},
                status=status.HTTP_404_NOT_FOUND,
            )

        challenge = Challenge.objects.create(
            challenger=request.user,
            challenged=friend,
            quiz=quiz,
            message=message,
        )

        Notification.objects.create(
            recipient=friend,
            sender=request.user,
            notif_type=Notification.Type.CHALLENGE_RECEIVED,
            title="Nouveau défi reçu !",
            message=f"{request.user.username} vous défie sur le quiz « {quiz.title} ».",
            data={"challenge_id": challenge.id, "quiz_id": quiz.id},
        )

        ActivityFeed.objects.create(
            user=request.user,
            activity_type=ActivityFeed.ActivityType.QUIZ_COMPLETED,
            title=f"Défi envoyé à {friend.username}",
            description=f"Vous avez défié {friend.username} sur « {quiz.title} ».",
            data={"challenge_id": challenge.id, "quiz_id": quiz.id},
        )

        return Response(ChallengeSerializer(challenge).data, status=status.HTTP_201_CREATED)


class RespondChallengeView(APIView):
    """Accepter ou refuser un défi."""
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, challenge_id):
        action = request.data.get("action")
        if action not in ("accept", "decline"):
            return Response(
                {"error": "action doit être 'accept' ou 'decline'"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            challenge = Challenge.objects.get(
                id=challenge_id,
                challenged=request.user,
                status=Challenge.Status.PENDING,
            )
        except Challenge.DoesNotExist:
            return Response({"error": "Défi introuvable"}, status=status.HTTP_404_NOT_FOUND)

        challenge.status = (
            Challenge.Status.ACCEPTED if action == "accept" else Challenge.Status.DECLINED
        )
        challenge.save()

        notif_title = (
            "Défi accepté !" if action == "accept" else "Défi refusé"
        )
        notif_message = (
            f"{request.user.username} a accepté votre défi sur « {challenge.quiz.title} »."
            if action == "accept"
            else f"{request.user.username} a refusé votre défi sur « {challenge.quiz.title} »."
        )
        Notification.objects.create(
            recipient=challenge.challenger,
            sender=request.user,
            notif_type=Notification.Type.CHALLENGE_RECEIVED,
            title=notif_title,
            message=notif_message,
            data={"challenge_id": challenge.id},
        )

        return Response(ChallengeSerializer(challenge).data)


class CompleteChallengeView(APIView):
    """Soumettre le score final d'un défi."""
    permission_classes = [permissions.IsAuthenticated]

    def post(self, request, challenge_id):
        session_id = request.data.get("session_id")
        score = request.data.get("score")

        if score is None:
            return Response({"error": "score est requis"}, status=status.HTTP_400_BAD_REQUEST)

        try:
            challenge = Challenge.objects.select_related(
                "challenger", "challenged", "quiz"
            ).get(id=challenge_id)
        except Challenge.DoesNotExist:
            return Response({"error": "Défi introuvable"}, status=status.HTTP_404_NOT_FOUND)

        # Determine if the current user is challenger or challenged
        if request.user == challenge.challenged:
            if challenge.status != Challenge.Status.ACCEPTED:
                return Response(
                    {"error": "Le défi doit être accepté avant de soumettre un score"},
                    status=status.HTTP_400_BAD_REQUEST,
                )
            challenge.challenged_score = int(score)
            if session_id:
                try:
                    session = SnowboardGameSession.objects.get(
                        id=session_id, user=request.user
                    )
                    challenge.challenged_session = session
                except SnowboardGameSession.DoesNotExist:
                    pass
            challenge.status = Challenge.Status.COMPLETED
            challenge.save()

            # Determine winner
            challenger_score = challenge.challenger_score
            challenged_score = challenge.challenged_score
            if challenger_score > challenged_score:
                winner = challenge.challenger
                loser = challenge.challenged
            elif challenged_score > challenger_score:
                winner = challenge.challenged
                loser = challenge.challenger
            else:
                winner = None
                loser = None

            # Notifications for both
            Notification.objects.create(
                recipient=challenge.challenger,
                sender=request.user,
                notif_type=Notification.Type.CHALLENGE_COMPLETED,
                title="Défi terminé !",
                message=(
                    f"Le défi sur « {challenge.quiz.title} » est terminé. "
                    f"Score : vous {challenger_score} - {challenged_score} {challenge.challenged.username}."
                ),
                data={"challenge_id": challenge.id},
            )
            Notification.objects.create(
                recipient=challenge.challenged,
                sender=challenge.challenger,
                notif_type=Notification.Type.CHALLENGE_COMPLETED,
                title="Défi terminé !",
                message=(
                    f"Le défi sur « {challenge.quiz.title} » est terminé. "
                    f"Score : vous {challenged_score} - {challenger_score} {challenge.challenger.username}."
                ),
                data={"challenge_id": challenge.id},
            )

            # Activity feed entries
            if winner:
                ActivityFeed.objects.create(
                    user=winner,
                    activity_type=ActivityFeed.ActivityType.CHALLENGE_WON,
                    title=f"Défi gagné contre {loser.username}",
                    description=f"Vous avez gagné le défi sur « {challenge.quiz.title} ».",
                    data={"challenge_id": challenge.id},
                )
                ActivityFeed.objects.create(
                    user=loser,
                    activity_type=ActivityFeed.ActivityType.CHALLENGE_LOST,
                    title=f"Défi perdu contre {winner.username}",
                    description=f"Vous avez perdu le défi sur « {challenge.quiz.title} ».",
                    data={"challenge_id": challenge.id},
                )
            else:
                # Draw
                for u in [challenge.challenger, challenge.challenged]:
                    ActivityFeed.objects.create(
                        user=u,
                        activity_type=ActivityFeed.ActivityType.QUIZ_COMPLETED,
                        title=f"Défi terminé (égalité) sur « {challenge.quiz.title} »",
                        description="Le défi s'est terminé sur une égalité.",
                        data={"challenge_id": challenge.id},
                    )

        elif request.user == challenge.challenger:
            # Challenger submits their score before challenged plays
            challenge.challenger_score = int(score)
            if session_id:
                try:
                    session = SnowboardGameSession.objects.get(
                        id=session_id, user=request.user
                    )
                    challenge.challenger_session = session
                except SnowboardGameSession.DoesNotExist:
                    pass
            challenge.save()
        else:
            return Response(
                {"error": "Vous n'êtes pas participant à ce défi"},
                status=status.HTTP_403_FORBIDDEN,
            )

        return Response(ChallengeSerializer(challenge).data)


class ChallengesView(APIView):
    """Liste des défis envoyés et reçus."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        sent = Challenge.objects.filter(
            challenger=request.user
        ).select_related("challenger__profile", "challenged__profile", "quiz")
        received = Challenge.objects.filter(
            challenged=request.user
        ).select_related("challenger__profile", "challenged__profile", "quiz")

        return Response(
            {
                "sent": ChallengeSerializer(sent, many=True).data,
                "received": ChallengeSerializer(received, many=True).data,
            }
        )


# ─────────────────────────────────────────────
#  FRIEND LEADERBOARD
# ─────────────────────────────────────────────

class FriendLeaderboardView(APIView):
    """Classement parmi les amis."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        friendships = Friendship.objects.filter(
            Q(from_user=request.user) | Q(to_user=request.user),
            status=Friendship.Status.ACCEPTED,
        ).select_related("from_user__profile", "to_user__profile")

        friend_ids = set()
        for f in friendships:
            friend_ids.add(f.to_user_id if f.from_user == request.user else f.from_user_id)

        # Include current user
        friend_ids.add(request.user.id)

        users = (
            User.objects.filter(id__in=friend_ids)
            .select_related("profile")
            .order_by("-profile__xp_points")
        )

        leaderboard = []
        for rank, user in enumerate(users, start=1):
            profile = getattr(user, "profile", None)
            leaderboard.append(
                {
                    "rank": rank,
                    "user": PublicUserSerializer(user).data,
                    "xp_points": profile.xp_points if profile else 0,
                    "streak_days": profile.streak_days if profile else 0,
                }
            )

        return Response({"results": leaderboard, "count": len(leaderboard)})


# ─────────────────────────────────────────────
#  ACTIVITY FEED
# ─────────────────────────────────────────────

class ActivityFeedView(APIView):
    """Fil d'activité des amis et de soi-même."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        friendships = Friendship.objects.filter(
            Q(from_user=request.user) | Q(to_user=request.user),
            status=Friendship.Status.ACCEPTED,
        )

        friend_ids = set()
        for f in friendships:
            friend_ids.add(f.to_user_id if f.from_user == request.user else f.from_user_id)
        friend_ids.add(request.user.id)

        activities = (
            ActivityFeed.objects.filter(user_id__in=friend_ids)
            .select_related("user__profile")
            .order_by("-created_at")[:30]
        )

        serializer = ActivityFeedSerializer(activities, many=True)
        return Response({"results": serializer.data})


# ─────────────────────────────────────────────
#  PUBLIC PROFILE
# ─────────────────────────────────────────────

class PublicProfileView(APIView):
    """Profil public d'un utilisateur."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request, user_id):
        try:
            user = User.objects.select_related("profile").get(id=user_id)
        except User.DoesNotExist:
            return Response({"error": "Utilisateur introuvable"}, status=status.HTTP_404_NOT_FOUND)

        profile = getattr(user, "profile", None)

        # Friendship status with current user
        friendship = Friendship.objects.filter(
            Q(from_user=request.user, to_user=user)
            | Q(from_user=user, to_user=request.user)
        ).first()

        if not friendship:
            friendship_status = "none"
        elif friendship.status == Friendship.Status.ACCEPTED:
            friendship_status = "accepted"
        elif friendship.status == Friendship.Status.PENDING:
            friendship_status = (
                "pending_sent" if friendship.from_user == request.user else "pending_received"
            )
        else:
            friendship_status = "none"

        recent_activities = ActivityFeed.objects.filter(user=user).order_by("-created_at")[:5]

        data = {
            "id": user.id,
            "username": user.username,
            "first_name": user.first_name,
            "last_name": user.last_name,
            "xp_points": profile.xp_points if profile else 0,
            "streak_days": profile.streak_days if profile else 0,
            "role": profile.role if profile else None,
            "avatar_url": profile.avatar_url if profile else "",
            "friendship_status": friendship_status,
            "recent_activities": ActivityFeedSerializer(recent_activities, many=True).data,
        }

        return Response(data)


# ─────────────────────────────────────────────
#  BADGES & NIVEAU
# ─────────────────────────────────────────────

class MyBadgesView(APIView):
    """Badges obtenus par l'utilisateur connecté."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        from .gamification import ensure_badges_exist
        ensure_badges_exist()

        achievements = (
            UserAchievement.objects.filter(user=request.user)
            .select_related("badge")
            .order_by("-earned_at")
        )
        all_badges = Badge.objects.all()
        earned_keys = set(a.badge.key for a in achievements)

        earned = UserAchievementSerializer(achievements, many=True).data
        locked = BadgeSerializer(
            [b for b in all_badges if b.key not in earned_keys], many=True
        ).data

        return Response({
            "earned": earned,
            "locked": locked,
            "total_earned": len(earned),
            "total_badges": all_badges.count(),
        })


class MyLevelView(APIView):
    """Niveau et progression XP de l'utilisateur connecté."""
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request):
        from .models import UserProfile
        profile, _ = UserProfile.objects.get_or_create(user=request.user)
        return Response(UserProfileDetailSerializer(profile).data)
