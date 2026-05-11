from apps.courses.models import Course

from .openrouter import OpenRouterClient
from .rag_anything import RAGAnythingService


class CourseContentGenerator:
    def __init__(self) -> None:
        self.rag = RAGAnythingService()
        self.llm = OpenRouterClient()

    def process_course(self, course: Course) -> Course:
        course.status = Course.Status.PROCESSING
        course.save(update_fields=["status", "updated_at"])

        try:
            rag_result = self.rag.process_document(course.file.path)
            extracted_text = rag_result.get("text", "")
            generated = self.generate_learning_content(course.title, extracted_text)

            course.extracted_text = extracted_text
            course.short_summary = generated.get("short_summary", "")
            course.detailed_summary = generated.get("detailed_summary", "")
            course.key_points = generated.get("key_points", [])
            course.formulas = generated.get("formulas", [])
            course.flashcards = generated.get("flashcards", [])
            course.revision_recommendations = generated.get("revision_recommendations", [])
            course.rag_metadata = rag_result
            warning = str(rag_result.get("warning", "")).strip()
            course.status = Course.Status.PARTIAL if warning else Course.Status.READY
            course.error_message = warning
        except Exception as exc:
            course.status = Course.Status.FAILED
            course.error_message = str(exc)

        course.save()
        return course

    def generate_learning_content(self, title: str, extracted_text: str) -> dict:
        prompt = f"""
Tu es le moteur IA de ReviseAI Live.
A partir du cours ci-dessous, retourne uniquement du JSON valide.

Titre: {title}

Contenu:
{extracted_text[:12000]}

Schema JSON obligatoire:
{{
  "short_summary": "...",
  "detailed_summary": "...",
  "key_points": ["..."],
  "formulas": [{{"formula": "...", "explanation": "..."}}],
  "flashcards": [{{"front": "...", "back": "..."}}],
  "revision_recommendations": ["..."]
}}
"""
        try:
            return self.llm.json_chat(
                [
                    {"role": "system", "content": "Tu generes du contenu pedagogique structure en JSON strict."},
                    {"role": "user", "content": prompt},
                ]
            )
        except Exception:
            return self._fallback_learning_content(title, extracted_text)

    def chat_with_course(self, course: Course, question: str) -> str:
        try:
            return self.llm.chat(
                [
                    {
                        "role": "system",
                        "content": "Reponds uniquement a partir du cours fourni. Si l'information manque, dis-le clairement.",
                    },
                    {
                        "role": "user",
                        "content": f"Cours:\n{course.extracted_text[:12000]}\n\nQuestion: {question}",
                    },
                ]
            )
        except Exception:
            excerpt = self._sentences(course.extracted_text, limit=3)
            if not excerpt:
                return "Je n'ai pas encore assez de contenu extrait pour repondre correctement a cette question."
            return "Voici ce que le cours permet deja d'expliquer: " + " ".join(excerpt)

    def _fallback_learning_content(self, title: str, extracted_text: str) -> dict:
        sentences = self._sentences(extracted_text, limit=8)
        short_summary = sentences[0] if sentences else f"Document de cours importe: {title}."
        detailed_summary = " ".join(sentences[:4]) if sentences else short_summary
        key_points = sentences[1:6] or [short_summary]
        return {
            "short_summary": short_summary,
            "detailed_summary": detailed_summary,
            "key_points": key_points,
            "formulas": [],
            "flashcards": [
                {"front": f"Quel est le sujet principal de {title} ?", "back": short_summary},
                {"front": "Quels elements faut-il reviser en priorite ?", "back": " ; ".join(key_points[:3])},
            ],
            "revision_recommendations": [
                "Relire le resume du cours.",
                "Transformer chaque point cle en question.",
                "Lancer un quiz pour verifier la comprehension.",
            ],
        }

    def _sentences(self, text: str, *, limit: int) -> list[str]:
        normalized = " ".join(text.split())
        if not normalized:
            return []
        raw_sentences = normalized.replace("?", ".").replace("!", ".").split(".")
        sentences = [sentence.strip() for sentence in raw_sentences if len(sentence.strip()) > 30]
        return sentences[:limit]
