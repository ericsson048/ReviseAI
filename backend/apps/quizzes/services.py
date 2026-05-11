from apps.ai.services.openrouter import OpenRouterClient
from apps.courses.models import Course

from .models import AnswerOption, Question, Quiz


class QuizGenerator:
    def __init__(self) -> None:
        self.llm = OpenRouterClient()

    def generate_from_course(self, *, course: Course, owner, count: int = 8) -> Quiz:
        data = self._generate_quiz_data(course=course, count=count)
        quiz = Quiz.objects.create(
            owner=owner,
            course=course,
            title=data.get("title", f"Quiz - {course.title}"),
            description=data.get("description", ""),
            is_ai_generated=True,
        )
        for index, item in enumerate(data.get("questions", [])):
            question = Question.objects.create(
                quiz=quiz,
                text=item.get("text", ""),
                question_type=item.get("question_type", Question.QuestionType.MCQ),
                explanation=item.get("explanation", ""),
                points=item.get("points", 100),
                order=index,
            )
            for option_index, option in enumerate(item.get("options", [])):
                AnswerOption.objects.create(
                    question=question,
                    text=option.get("text", ""),
                    is_correct=bool(option.get("is_correct", False)),
                    order=option_index,
                )
        return quiz

    def _generate_quiz_data(self, *, course: Course, count: int) -> dict:
        # Préparer le contexte : préférer le texte extrait, sinon les points clés
        context_text = course.extracted_text.strip()
        if not context_text and course.key_points:
            context_text = "\n".join(str(p) for p in course.key_points)
        if not context_text and course.short_summary:
            context_text = course.short_summary
        if not context_text:
            context_text = course.title

        try:
            return self.llm.json_chat(
                [
                    {"role": "system", "content": "Tu generes des quiz educatifs en JSON strict. Les questions doivent porter UNIQUEMENT sur le contenu fourni."},
                    {
                        "role": "user",
                        "content": f"""
Cree un quiz educatif pour ReviseAI Live a partir du cours suivant.
Les questions doivent etre basees UNIQUEMENT sur le contenu ci-dessous.
Retourne uniquement ce JSON valide:
{{
  "title": "Quiz - {course.title}",
  "description": "Quiz base sur le contenu du cours",
  "questions": [
    {{
      "text": "Question precise sur le contenu...",
      "question_type": "mcq",
      "explanation": "Explication de la bonne reponse...",
      "points": 100,
      "options": [
        {{"text": "Bonne reponse tiree du cours", "is_correct": true}},
        {{"text": "Mauvaise reponse plausible", "is_correct": false}},
        {{"text": "Autre mauvaise reponse", "is_correct": false}}
      ]
    }}
  ]
}}

Nombre de questions: {count}
Titre du cours: {course.title}
Contenu du cours:
{context_text[:12000]}
""",
                    },
                ]
            )
        except Exception:
            return self._fallback_quiz_data(course=course, count=count)

    def _fallback_quiz_data(self, *, course: Course, count: int) -> dict:
        points = [str(point).strip() for point in course.key_points if str(point).strip()]
        if not points:
            points = self._sentences(course.extracted_text, limit=max(count, 3))
        if not points:
            points = [course.short_summary or course.title]

        questions = []
        for index, point in enumerate(points[:count]):
            questions.append(
                {
                    "text": f"Quel enonce resume le mieux ce point du cours: {point[:180]} ?",
                    "question_type": Question.QuestionType.MCQ,
                    "explanation": point,
                    "points": 100,
                    "options": [
                        {"text": point[:220], "is_correct": True},
                        {"text": "Un element qui n'est pas confirme par le cours.", "is_correct": False},
                        {"text": "Une reponse sans lien direct avec le document.", "is_correct": False},
                    ],
                }
            )

        return {
            "title": f"Quiz - {course.title}",
            "description": "Quiz genere a partir du contenu extrait du cours.",
            "questions": questions,
        }

    def _sentences(self, text: str, *, limit: int) -> list[str]:
        normalized = " ".join(text.split())
        if not normalized:
            return []
        raw_sentences = normalized.replace("?", ".").replace("!", ".").split(".")
        sentences = [sentence.strip() for sentence in raw_sentences if len(sentence.strip()) > 30]
        return sentences[:limit]


# ============= Snowboard Quiz Services =============

from django.utils import timezone
from .models import (
    SnowboardQuiz,
    SnowboardQuestion,
    SnowboardPath,
    SnowboardAnswer,
    SnowboardGameSession,
    SnowboardUserAnswer,
)


class SnowboardQuizGenerator:
    """Génère un quiz Snowboard complet depuis un cours via l'IA"""

    def __init__(self) -> None:
        self.llm = OpenRouterClient()

    def generate_from_course(self, *, course: Course, owner, count: int = 5, difficulty: str = "medium") -> "SnowboardQuiz":
        """Génère un quiz Snowboard complet avec questions et chemins depuis un cours."""
        import random

        data = self._generate_quiz_data(course=course, count=count)
        service = SnowboardQuizService()

        quiz = SnowboardQuiz.objects.create(
            owner=owner,
            course=course,
            title=data.get("title", f"Snowboard Quiz - {course.title}"),
            description=data.get("description", "Dévale la pente et réponds aux questions!"),
            difficulty=difficulty,
            total_questions=count,
            is_published=True,
        )

        for idx, item in enumerate(data.get("questions", [])[:count]):
            correct_pos = random.randint(0, 2)
            service.add_question_with_paths(
                quiz=quiz,
                question_text=item.get("text", ""),
                correct_path_data={
                    "position": correct_pos,
                    "option_a": item.get("option_a", ""),
                    "option_b": item.get("option_b", ""),
                    "option_c": item.get("option_c", ""),
                    "correct_option": item.get("correct_option", "A"),
                    "explanation": item.get("explanation", ""),
                },
                wrong_path_labels=item.get("wrong_path_labels", ["Mauvais chemin", "Mauvais chemin"]),
                order=idx,
                explanation=item.get("explanation", ""),
            )

        return quiz

    def _generate_quiz_data(self, *, course: Course, count: int) -> dict:
        context_text = course.extracted_text.strip() if hasattr(course, "extracted_text") and course.extracted_text else ""
        if not context_text and course.key_points:
            context_text = "\n".join(str(p) for p in course.key_points)
        if not context_text and course.short_summary:
            context_text = course.short_summary
        if not context_text:
            context_text = course.title

        try:
            return self.llm.json_chat([
                {
                    "role": "system",
                    "content": "Tu generes des quiz educatifs Snowboard en JSON strict. Chaque question a 3 options de reponse (A, B, C) dont une seule est correcte.",
                },
                {
                    "role": "user",
                    "content": f"""
Cree un quiz Snowboard educatif pour ReviseAI Live a partir du cours suivant.
Les questions doivent etre basees UNIQUEMENT sur le contenu ci-dessous.
Retourne uniquement ce JSON valide:
{{
  "title": "Snowboard Quiz - {course.title}",
  "description": "Dévale la pente et réponds aux questions sur {course.title}!",
  "questions": [
    {{
      "text": "Question precise sur le contenu du cours...",
      "option_a": "Premiere option de reponse",
      "option_b": "Deuxieme option de reponse",
      "option_c": "Troisieme option de reponse",
      "correct_option": "A",
      "explanation": "Explication de la bonne reponse basee sur le cours",
      "wrong_path_labels": ["Mauvaise piste", "Fausse route"]
    }}
  ]
}}

Nombre de questions: {count}
Titre du cours: {course.title}
Contenu du cours:
{context_text[:12000]}
""",
                },
            ])
        except Exception:
            return self._fallback_quiz_data(course=course, count=count)

    def _fallback_quiz_data(self, *, course: Course, count: int) -> dict:
        points = [str(p).strip() for p in course.key_points if str(p).strip()] if course.key_points else []
        if not points:
            text = course.extracted_text if hasattr(course, "extracted_text") and course.extracted_text else ""
            normalized = " ".join(text.split())
            raw = normalized.replace("?", ".").replace("!", ".").split(".")
            points = [s.strip() for s in raw if len(s.strip()) > 30][:count]
        if not points:
            points = [course.short_summary or course.title]

        questions = []
        for point in points[:count]:
            questions.append({
                "text": f"Quel énoncé résume le mieux ce point du cours: {point[:180]} ?",
                "option_a": point[:220],
                "option_b": "Un élément non confirmé par le cours.",
                "option_c": "Une réponse sans lien avec le document.",
                "correct_option": "A",
                "explanation": point,
                "wrong_path_labels": ["Mauvaise piste", "Fausse route"],
            })

        return {
            "title": f"Snowboard Quiz - {course.title}",
            "description": f"Dévale la pente et réponds aux questions sur {course.title}!",
            "questions": questions,
        }


class SnowboardQuizService:
    """Service pour créer et gérer les quiz Snowboard"""

    def create_snowboard_quiz(self, owner, course=None, title=None, difficulty="medium", total_questions=5):
        """Crée un nouveau quiz Snowboard"""
        quiz = SnowboardQuiz.objects.create(
            owner=owner,
            course=course,
            title=title or f"Snowboard Quiz - {course.title if course else 'Adventure'}",
            difficulty=difficulty,
            total_questions=total_questions,
        )
        return quiz

    def add_question_with_paths(
        self,
        quiz,
        question_text,
        correct_path_data,
        wrong_path_labels=None,
        order=0,
        explanation="",
    ):
        """
        Ajoute une question avec ses chemins (obstacles).
        
        Args:
            quiz: SnowboardQuiz instance
            question_text: Texte de la question
            correct_path_data: {
                "position": 0|1|2,
                "option_a": "...",
                "option_b": "...",
                "option_c": "...",
                "correct_option": "A"|"B"|"C",
                "explanation": "..."
            }
            wrong_path_labels: List de labels pour les mauvais chemins
            order: Ordre de la question
            explanation: Explication générale
        """
        # Créer la question
        question = SnowboardQuestion.objects.create(
            quiz=quiz,
            text=question_text,
            explanation=explanation,
            order=order,
        )

        # Ajouter le chemin correct avec la réponse
        correct_pos = correct_path_data.get("position", 0)
        correct_path = SnowboardPath.objects.create(
            question=question,
            path_type=SnowboardPath.PathType.CORRECT,
            position=correct_pos,
            label=f"Chemin {correct_pos + 1}",
            order=0,
        )

        # Créer la réponse MCQ
        SnowboardAnswer.objects.create(
            path=correct_path,
            option_a=correct_path_data.get("option_a"),
            option_b=correct_path_data.get("option_b"),
            option_c=correct_path_data.get("option_c"),
            correct_option=correct_path_data.get("correct_option"),
            explanation=correct_path_data.get("explanation", ""),
        )

        # Ajouter les mauvais chemins
        wrong_positions = [i for i in range(3) if i != correct_pos]
        for idx, pos in enumerate(wrong_positions):
            label = wrong_path_labels[idx] if wrong_path_labels and idx < len(wrong_path_labels) else f"Chemin {pos + 1}"
            SnowboardPath.objects.create(
                question=question,
                path_type=SnowboardPath.PathType.WRONG,
                position=pos,
                label=label,
                order=idx + 1,
            )

        return question

    def start_game_session(self, user, quiz):
        """Démarre une nouvelle session de jeu"""
        session = SnowboardGameSession.objects.create(
            user=user,
            quiz=quiz,
            total_points_possible=quiz.total_questions * quiz.points_per_correct_answer,
        )
        return session

    def submit_answer(self, session, question, path, selected_option, time_taken):
        """
        Enregistre la réponse d'un joueur.
        
        Returns: {
            "is_correct": bool,
            "points_earned": int,
            "message": str,
            "explanation": str
        }
        """
        # Vérifier si c'est un bon chemin
        if path.path_type == SnowboardPath.PathType.WRONG:
            return {
                "is_correct": False,
                "points_earned": 0,
                "message": "Mauvais chemin! Essayez une autre route.",
                "explanation": "",
                "can_retry": True,
            }

        # C'est un bon chemin, vérifier la réponse
        answer = path.answer
        is_correct = selected_option == answer.correct_option
        points_earned = session.quiz.points_per_correct_answer if is_correct else 0

        # Enregistrer la réponse
        user_answer = SnowboardUserAnswer.objects.create(
            session=session,
            question=question,
            path_taken=path,
            selected_option=selected_option,
            is_correct=is_correct,
            points_earned=points_earned,
            time_taken=time_taken,
        )

        # Mettre à jour la session
        session.score += points_earned
        session.questions_answered += 1
        session.save()

        return {
            "is_correct": is_correct,
            "points_earned": points_earned,
            "message": "Bravo! Bonne réponse! 🎉" if is_correct else "Oups! Mauvaise réponse.",
            "explanation": answer.explanation,
            "can_retry": False,
        }

    def complete_session(self, session):
        """Termine une session de jeu et attribue les XP."""
        session.status = SnowboardGameSession.Status.COMPLETED
        session.completed_at = timezone.now()
        session.save()

        # Attribuer XP et badges
        try:
            from apps.users.gamification import award_session_xp
            from apps.users.models import UserProfile
            gamification_result = award_session_xp(session)

            # Requirement 10.4: award bonus XP equal to floor(score / 10)
            score_xp = session.score // 10
            if score_xp > 0:
                profile = UserProfile.objects.get(user=session.user)
                level_before_bonus = profile.level
                profile.xp_points += score_xp
                profile.save(update_fields=["xp_points"])

                # Update gamification result to reflect the score-based bonus
                gamification_result["xp_earned"] += score_xp
                gamification_result["total_xp"] = profile.xp_points
                gamification_result["level"] = profile.level
                if profile.level > level_before_bonus:
                    gamification_result["leveled_up"] = True

            gamification_result["score_xp"] = score_xp
            session._gamification = gamification_result
        except Exception:
            pass

        return session

    def get_game_stats(self, session):
        """Récupère les statistiques de la session"""
        total_questions = session.questions_answered
        correct_answers = session.user_answers.filter(is_correct=True).count()
        accuracy = (correct_answers / total_questions * 100) if total_questions > 0 else 0

        stats = {
            "score": session.score,
            "total_possible": session.total_points_possible,
            "accuracy": f"{accuracy:.1f}%",
            "questions_answered": total_questions,
            "correct_answers": correct_answers,
        }

        # Inclure les résultats de gamification si disponibles
        if hasattr(session, "_gamification"):
            stats["gamification"] = session._gamification

        return stats
