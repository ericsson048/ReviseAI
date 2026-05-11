from django.urls import path

from apps.users.consumers import NotificationConsumer

from .consumers import LiveQuizConsumer

websocket_urlpatterns = [
    path("ws/live/<str:code>/", LiveQuizConsumer.as_asgi()),
    path("ws/notifications/", NotificationConsumer.as_asgi()),
]
