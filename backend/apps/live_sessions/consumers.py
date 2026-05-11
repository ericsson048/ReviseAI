import json

from asgiref.sync import sync_to_async
from channels.generic.websocket import AsyncJsonWebsocketConsumer

from .models import LiveParticipant, LiveSession
from .services import LiveSessionService


class LiveQuizConsumer(AsyncJsonWebsocketConsumer):
    async def connect(self):
        self.code = self.scope["url_route"]["kwargs"]["code"]
        self.group_name = f"live_quiz_{self.code}"
        await self.channel_layer.group_add(self.group_name, self.channel_name)
        await self.accept()

    async def disconnect(self, close_code):
        await self.channel_layer.group_discard(self.group_name, self.channel_name)

    async def receive_json(self, content, **kwargs):
        event = content.get("event")
        payload = content.get("payload", {})
        handlers = {
            "create_room": self.create_room,
            "join_room": self.join_room,
            "start_quiz": self.start_quiz,
            "next_question": self.next_question,
            "submit_answer": self.submit_answer,
            "end_quiz": self.end_quiz,
        }
        handler = handlers.get(event)
        if not handler:
            await self.send_json({"event": "error", "payload": {"message": f"Unknown event: {event}"}})
            return
        await handler(payload)

    async def create_room(self, payload):
        await self.broadcast("room_created", {"code": self.code})

    async def join_room(self, payload):
        user = self.scope.get("user")
        participant = await sync_to_async(LiveSessionService().join)(
            code=self.code,
            user=user,
            display_name=payload.get("display_name", ""),
        )
        await self.broadcast("player_joined", {"participant_id": participant.id, "display_name": participant.display_name})
        await self.send_leaderboard()

    async def start_quiz(self, payload):
        session = await self.get_session()
        session = await sync_to_async(LiveSessionService().start)(session)
        await self.broadcast_question("start_quiz", session)

    async def next_question(self, payload):
        session = await self.get_session()
        session = await sync_to_async(LiveSessionService().next_question)(session)
        if session.status == LiveSession.Status.ENDED:
            await self.end_quiz(payload)
            return
        await self.broadcast_question("next_question", session)

    async def submit_answer(self, payload):
        participant = await sync_to_async(LiveParticipant.objects.get)(id=payload["participant_id"])
        await sync_to_async(LiveSessionService().submit_answer)(
            participant=participant,
            selected_option_id=payload.get("selected_option_id"),
            text_answer=payload.get("text_answer", ""),
            response_time_ms=int(payload.get("response_time_ms", 0)),
        )
        await self.send_leaderboard()

    async def end_quiz(self, payload):
        session = await self.get_session()
        session = await sync_to_async(LiveSessionService().end)(session)
        leaderboard = await sync_to_async(LiveSessionService().leaderboard)(session)
        await self.broadcast("end_quiz", {"leaderboard": leaderboard, "winner": leaderboard[0] if leaderboard else None})

    async def send_leaderboard(self):
        session = await self.get_session()
        leaderboard = await sync_to_async(LiveSessionService().leaderboard)(session)
        await self.broadcast("update_leaderboard", {"leaderboard": leaderboard})

    async def broadcast_question(self, event: str, session: LiveSession):
        question = await sync_to_async(lambda: session.current_question)()
        options = await sync_to_async(lambda: list(question.options.values("id", "text", "order")))()
        await self.broadcast(
            event,
            {
                "session_id": session.id,
                "question_index": session.current_question_index,
                "duration": session.question_duration_seconds,
                "question": {
                    "id": question.id,
                    "text": question.text,
                    "question_type": question.question_type,
                    "points": question.points,
                    "options": options,
                },
            },
        )

    async def broadcast(self, event: str, payload: dict):
        await self.channel_layer.group_send(
            self.group_name,
            {"type": "live.event", "event": event, "payload": payload},
        )

    async def live_event(self, event):
        await self.send_json({"event": event["event"], "payload": event["payload"]})

    @sync_to_async
    def get_session(self):
        return LiveSession.objects.select_related("quiz", "current_question").get(code=self.code)
