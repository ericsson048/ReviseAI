from django.urls import path

from .views import (
    ActivityFeedView,
    ChallengesView,
    CompleteChallengeView,
    FriendLeaderboardView,
    FriendsListView,
    MarkNotificationsReadView,
    MeView,
    MyBadgesView,
    MyLevelView,
    NotificationsView,
    PendingRequestsView,
    PublicProfileView,
    RemoveFriendView,
    RespondChallengeView,
    RespondFriendRequestView,
    SendChallengeView,
    SendFriendRequestView,
    UserSearchView,
)

urlpatterns = [
    path("me/", MeView.as_view(), name="me"),
    path("search/", UserSearchView.as_view(), name="user-search"),
    # Friends
    path("friends/", FriendsListView.as_view(), name="friends-list"),
    path("friends/requests/", PendingRequestsView.as_view(), name="friend-requests"),
    path("friends/send/", SendFriendRequestView.as_view(), name="send-friend-request"),
    path("friends/leaderboard/", FriendLeaderboardView.as_view(), name="friend-leaderboard"),
    path("friends/<int:friendship_id>/respond/", RespondFriendRequestView.as_view(), name="respond-friend-request"),
    path("friends/<int:friendship_id>/remove/", RemoveFriendView.as_view(), name="remove-friend"),
    # Notifications
    path("notifications/", NotificationsView.as_view(), name="notifications"),
    path("notifications/read/", MarkNotificationsReadView.as_view(), name="notifications-read"),
    # Challenges
    path("challenges/", ChallengesView.as_view(), name="challenges"),
    path("challenges/send/", SendChallengeView.as_view(), name="send-challenge"),
    path("challenges/<int:challenge_id>/respond/", RespondChallengeView.as_view(), name="respond-challenge"),
    path("challenges/<int:challenge_id>/complete/", CompleteChallengeView.as_view(), name="complete-challenge"),
    # Gamification
    path("badges/", MyBadgesView.as_view(), name="my-badges"),
    path("level/", MyLevelView.as_view(), name="my-level"),
    # Feed & profiles
    path("feed/", ActivityFeedView.as_view(), name="activity-feed"),
    path("<int:user_id>/profile/", PublicProfileView.as_view(), name="public-profile"),
]
