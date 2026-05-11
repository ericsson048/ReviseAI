import json
from urllib.parse import parse_qs

from asgiref.sync import sync_to_async
from channels.generic.websocket import AsyncJsonWebsocketConsumer


class NotificationConsumer(AsyncJsonWebsocketConsumer):
    """
    WebSocket consumer for real-time notifications.

    Connects to ws/notifications/?token=<jwt>
    Each user gets their own group: notifications_<user_id>
    """

    async def connect(self):
        user = await self._get_user_from_token()
        if user is None or not user.is_authenticated:
            await self.close(code=4001)
            return

        self.user = user
        self.group_name = f"notifications_{user.id}"

        await self.channel_layer.group_add(self.group_name, self.channel_name)
        await self.accept()

        # Send unread count on connect
        unread_count = await self._get_unread_count(user)
        await self.send_json({"type": "connected", "unread_count": unread_count})

    async def disconnect(self, close_code):
        if hasattr(self, "group_name"):
            await self.channel_layer.group_discard(self.group_name, self.channel_name)

    async def receive_json(self, content, **kwargs):
        event_type = content.get("type")

        if event_type == "mark_read":
            ids = content.get("ids", None)
            marked = await self._mark_notifications_read(ids)
            unread_count = await self._get_unread_count(self.user)
            await self.send_json(
                {"type": "notifications_read", "marked": marked, "unread_count": unread_count}
            )
        else:
            await self.send_json({"type": "error", "message": f"Unknown event type: {event_type}"})

    # ── Channel layer event handlers ──────────────────────────────────────

    async def notification_message(self, event):
        """Handles messages sent to the group via send_notification()."""
        await self.send_json(
            {
                "type": "notification",
                "notification": event["notification"],
            }
        )

    # ── Class-level helper to push notifications ──────────────────────────

    @classmethod
    async def send_notification(cls, user_id: int, notification_data: dict):
        """
        Push a notification to a specific user's WebSocket group.

        Usage (from sync code, wrap with async_to_sync):
            from asgiref.sync import async_to_sync
            async_to_sync(NotificationConsumer.send_notification)(user_id, data)
        """
        from channels.layers import get_channel_layer

        channel_layer = get_channel_layer()
        group_name = f"notifications_{user_id}"
        await channel_layer.group_send(
            group_name,
            {
                "type": "notification.message",
                "notification": notification_data,
            },
        )

    # ── Private helpers ───────────────────────────────────────────────────

    async def _get_user_from_token(self):
        """Extract and validate JWT token from query string."""
        try:
            from rest_framework_simplejwt.tokens import AccessToken

            query_string = self.scope.get("query_string", b"").decode()
            params = parse_qs(query_string)
            token_list = params.get("token", [])
            if not token_list:
                return None

            raw_token = token_list[0]
            validated_token = AccessToken(raw_token)
            user_id = validated_token["user_id"]

            from django.contrib.auth import get_user_model

            User = get_user_model()
            user = await sync_to_async(User.objects.select_related("profile").get)(id=user_id)
            return user
        except Exception:
            return None

    @sync_to_async
    def _get_unread_count(self, user) -> int:
        from .models import Notification

        return Notification.objects.filter(recipient=user, is_read=False).count()

    @sync_to_async
    def _mark_notifications_read(self, ids=None) -> int:
        from .models import Notification

        qs = Notification.objects.filter(recipient=self.user, is_read=False)
        if ids:
            qs = qs.filter(id__in=ids)
        return qs.update(is_read=True)
