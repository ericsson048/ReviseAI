from django.utils import timezone

from apps.quizzes.models import AnswerOption

from .models import LiveAnswer, LiveParticipant, LiveSession


class LiveSessionService:
    def join(self, *, code: str, user=None, display_name: str = "") -> LiveParticipant:
        session = LiveSession.objects.get(code=code)
        name = display_name or getattr(user, "username", "Guest")
        participant, _ = LiveParticipant.objects.get_or_create(
            session=session,
            user=user if getattr(user, "is_authenticated", False) else None,
            defaults={"display_name": name},
        )
        return participant

    def start(self, session: LiveSession) -> LiveSession:
        first_question = session.quiz.questions.first()
        session.status = LiveSession.Status.RUNNING
        session.started_at = timezone.now()
        session.current_question = first_question
        session.current_question_index = 0
        session.save()
        return session

    def next_question(self, session: LiveSession) -> LiveSession:
        questions = list(session.quiz.questions.all())
        next_index = session.current_question_index + 1
        if next_index >= len(questions):
            return self.end(session)
        session.current_question_index = next_index
        session.current_question = questions[next_index]
        session.save(update_fields=["current_question_index", "current_question"])
        return session

    def submit_answer(
        self,
        *,
        participant: LiveParticipant,
        selected_option_id: int | None = None,
        text_answer: str = "",
        response_time_ms: int = 0,
    ) -> LiveAnswer:
        question = participant.session.current_question
        if question is None:
            raise ValueError("No active question")

        selected_option = None
        is_correct = False
        if selected_option_id:
            selected_option = AnswerOption.objects.get(id=selected_option_id, question=question)
            is_correct = selected_option.is_correct

        points = max(question.points - int(response_time_ms / 1000), 10) if is_correct else 0
        answer, created = LiveAnswer.objects.get_or_create(
            participant=participant,
            question=question,
            defaults={
                "selected_option": selected_option,
                "text_answer": text_answer,
                "is_correct": is_correct,
                "points_awarded": points,
                "response_time_ms": response_time_ms,
            },
        )
        if created and is_correct:
            participant.score += points
            participant.correct_answers += 1
            participant.save(update_fields=["score", "correct_answers"])
        return answer

    def leaderboard(self, session: LiveSession) -> list[dict]:
        return [
            {
                "participant_id": participant.id,
                "display_name": participant.display_name,
                "score": participant.score,
                "correct_answers": participant.correct_answers,
            }
            for participant in session.participants.order_by("-score", "joined_at")[:20]
        ]

    def end(self, session: LiveSession) -> LiveSession:
        session.status = LiveSession.Status.ENDED
        session.ended_at = timezone.now()
        session.save(update_fields=["status", "ended_at"])
        return session
