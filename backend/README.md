# RéviseAI Live Backend

Backend Django pour l'application RéviseAI Live.

## Stack

- Django + Django REST Framework
- JWT avec `djangorestframework-simplejwt`
- PostgreSQL
- Django Channels + Redis pour WebSocket
- OpenRouter pour l'IA
- RAG-Anything pour l'extraction multimodale des documents

## Modules

- `users`: inscription, login JWT, profil étudiant/professeur
- `courses`: upload de cours, extraction, résumé, flashcards
- `quizzes`: création manuelle et génération IA de quiz
- `live_sessions`: sessions live, participants, réponses, leaderboard
- `ai`: OpenRouter, chat avec cours, RAG-Anything adapter

## Installation

```powershell
cd "D:\app\RéviseAI\backend"
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
copy .env.example .env
```

Configure `.env`, puis:

```powershell
python manage.py makemigrations
python manage.py migrate
python manage.py createsuperuser
python manage.py runserver
```

Pour WebSocket:

```powershell
daphne config.asgi:application
```

## PostgreSQL rapide

```sql
CREATE DATABASE reviseai_live;
CREATE USER reviseai WITH PASSWORD 'reviseai';
GRANT ALL PRIVILEGES ON DATABASE reviseai_live TO reviseai;
```

## Endpoints principaux

- `POST /api/auth/register/`
- `POST /api/auth/login/`
- `POST /api/auth/refresh/`
- `GET /api/users/me/`
- `POST /api/courses/`
- `GET /api/courses/`
- `GET /api/courses/{id}/`
- `POST /api/quizzes/`
- `POST /api/quizzes/generate/`
- `POST /api/live/sessions/`
- `POST /api/live/sessions/join/`
- `POST /api/live/sessions/{id}/start/`
- `POST /api/live/sessions/{id}/next_question/`
- `GET /api/live/sessions/{id}/leaderboard/`
- `POST /api/ai/courses/{course_id}/summary/`
- `POST /api/ai/courses/{course_id}/chat/`

## WebSocket

URL:

```text
ws://localhost:8000/ws/live/{CODE}/
```

Events entrants:

- `create_room`
- `join_room`
- `start_quiz`
- `next_question`
- `submit_answer`
- `end_quiz`

Events sortants:

- `room_created`
- `player_joined`
- `start_quiz`
- `next_question`
- `update_leaderboard`
- `end_quiz`

## Flux complet

1. Étudiant/professeur crée un compte via `/api/auth/register/`
2. Upload d'un cours via `/api/courses/`
3. Le backend appelle RAG-Anything puis OpenRouter
4. Résumé, points clés, flashcards et recommandations sont stockés sur le cours
5. Génération quiz via `/api/quizzes/generate/`
6. Professeur crée une session live via `/api/live/sessions/`
7. Étudiants rejoignent avec le code
8. WebSocket diffuse questions, réponses et leaderboard en temps réel

## API versioning

Version officielle actuelle: `v1`.

Documentation:

- Swagger v1: `GET /api/v1/docs/`
- OpenAPI schema v1: `GET /api/v1/schema/`
- Redoc v1: `GET /api/v1/redoc/`

Routes recommandees:

- `POST /api/v1/auth/register/`
- `POST /api/v1/auth/login/`
- `POST /api/v1/auth/refresh/`
- `GET /api/v1/users/me/`
- `POST /api/v1/courses/`
- `GET /api/v1/courses/`
- `GET /api/v1/courses/{id}/`
- `POST /api/v1/quizzes/`
- `POST /api/v1/quizzes/generate/`
- `POST /api/v1/live/sessions/`
- `POST /api/v1/live/sessions/join/`
- `POST /api/v1/live/sessions/{id}/start/`
- `POST /api/v1/live/sessions/{id}/next_question/`
- `GET /api/v1/live/sessions/{id}/leaderboard/`
- `POST /api/v1/ai/courses/{course_id}/summary/`
- `POST /api/v1/ai/courses/{course_id}/chat/`

Les anciennes routes `/api/...` restent exposees temporairement comme alias de compatibilite pour le developpement.
## RAG-Anything complet

Le backend contient un adapter RAG-Anything tolerant:

- si `raganything` et MinerU sont installes, il execute `process_document_complete`, puis interroge le document en mode `hybrid`;
- si les dependances lourdes ne sont pas encore installees, il garde un fallback texte pour `.txt`, `.md`, `.csv`, `.json` afin que l'API reste utilisable.

Installation minimale:

```powershell
cd D:\app\ReviseAI\backend
.\.venv\Scripts\activate
pip install raganything
```

Installation complete multimodale:

```powershell
pip install "raganything[all]"
```

Verification:

```powershell
mineru --version
python -c "from raganything import RAGAnything; rag = RAGAnything(); print(rag.check_parser_installation())"
```

Pour les documents Office (`.doc`, `.docx`, `.ppt`, `.pptx`, `.xls`, `.xlsx`), installer LibreOffice separement. Les variables RAG principales sont dans `.env.example`: `RAG_PARSER`, `RAG_PARSE_METHOD`, `RAG_OUTPUT_DIR`, `RAG_QUERY_MODE`, `RAG_VISION_MODEL`, `RAG_EMBEDDING_MODEL`.