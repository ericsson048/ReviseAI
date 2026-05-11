# Snowboard Quiz Adventure - Architecture Complète

## 📋 Vue d'ensemble

Le système "Snowboard Quiz Adventure" est un jeu éducatif interactif intégrant l'apprentissage par gamification. L'utilisateur descend une pente enneigée virtuelle en répondant à des questions pour progresser.

## 🏗️ Architecture

### Backend (Django)

#### Modèles Django (`backend/apps/quizzes/models.py`)

1. **SnowboardQuiz**
   - Quiz de base avec paramètres de difficulté
   - Lié aux cours existants
   - Contient les paramètres du jeu (limite de temps, points)
   - Statut de publication

2. **SnowboardQuestion**
   - Questions du quiz
   - Chaque question a jusqu'à 3 chemins (obstacles)
   - Ordre et explication

3. **SnowboardPath**
   - Les 3 chemins (obstacles) sur la pente
   - Positions: 0 (gauche), 1 (centre), 2 (droite)
   - Type: `correct` ou `wrong`

4. **SnowboardAnswer**
   - Options MCQ pour les chemins corrects
   - Contient les 3 options (A, B, C)
   - Option correcte et explication

5. **SnowboardGameSession**
   - Suivi d'une partie
   - Score, questions répondues
   - Statut: in_progress, completed, abandoned

6. **SnowboardUserAnswer**
   - Réponses données par l'utilisateur
   - Tracking du temps, du chemin pris
   - Validation de la réponse

#### API Endpoints

```
POST   /api/v1/quizzes/snowboard/                    # Créer un quiz
GET    /api/v1/quizzes/snowboard/                    # Lister les quiz
GET    /api/v1/quizzes/snowboard/{id}/               # Détails du quiz
POST   /api/v1/quizzes/snowboard/{id}/publish/       # Publier un quiz
POST   /api/v1/quizzes/snowboard/{id}/add_question/  # Ajouter une question

GET    /api/v1/quizzes/snowboard/{id}/questions/     # Obtenir les questions

POST   /api/v1/quizzes/snowboard/{id}/start_game/           # Démarrer une session
GET    /api/v1/quizzes/snowboard-sessions/{id}/next_question/
POST   /api/v1/quizzes/snowboard-sessions/{id}/submit_answer/
POST   /api/v1/quizzes/snowboard-sessions/{id}/skip_question/
GET    /api/v1/quizzes/snowboard-sessions/{id}/stats/
```

### Frontend (Flutter)

#### Fichiers

1. **`lib/screens/snowboard_quizzes_screen.dart`**
   - Affiche la liste des quiz disponibles
   - Permet de sélectionner et démarrer un quiz
   - Charge les détails du quiz avant de lancer le jeu

2. **`lib/screens/snowboard_game_screen.dart`**
   - Écran principal du jeu
   - Gère l'animation du snowboarder
   - Affichage des chemins et des questions
   - Gestion de la logique de gameplay

3. **`lib/services/snowboard_game_service.dart`**
   - Service pour communiquer avec l'API
   - Models Dart pour les données
   - Méthodes pour créer des quiz, démarrer des sessions, soumettre des réponses

## 🎮 Mécanique de Jeu

### Flux d'une Question

1. **Phase de descente** (0-0.7 de la pente)
   - Le snowboarder descend à grande vitesse
   - Pas d'interaction possible

2. **Phase d'obstacles** (apparition des 3 chemins)
   - 3 chemins s'affichent (gauche, centre, droite)
   - Joueur sélectionne un chemin
   - Limite de temps: 30 secondes (configurable)

3. **Vérification du chemin**
   - Si le chemin est INCORRECT → Message d'erreur, réessayer
   - Si le chemin est CORRECT → Afficher la question

4. **Répondre à la question** (sur le bon chemin)
   - Affichage des 3 options (A, B, C)
   - Joueur sélectionne sa réponse
   - Vérification et feedback immédiat

5. **Score et progression**
   - Réponse correcte: +100 points (configurable)
   - Passage à la question suivante

### Éléments Visuels

- **Pente enneigée**: Dégradé bleu-blanc
- **Snowboarder**: Emoji 🏂 avec rotation dynamique
- **Chemins**: 3 lignes blanches (gauche, centre, droite)
- **Obstacles**: Cercles orange avec `?`
- **Timer**: Affichage du temps restant (rouge si ≤10s)

## 📝 Exemple d'Utilisation (API)

### 1. Créer un Quiz Snowboard

```bash
POST /api/v1/quizzes/snowboard/
{
  "title": "Comprendre la physique du snowboard",
  "description": "Descends la pente et réponds aux questions!",
  "difficulty": "medium",
  "total_questions": 5,
  "course": 1
}
```

### 2. Ajouter une Question

```bash
POST /api/v1/quizzes/snowboard/1/add_question/
{
  "question_text": "Quel est le bon geste pour contrôler la vitesse?",
  "order": 0,
  "correct_path_data": {
    "position": 1,
    "option_a": "Se pencher en avant",
    "option_b": "Plier les genoux et utiliser les bords",
    "option_c": "Rester rigide",
    "correct_option": "B",
    "explanation": "Plier les genoux permet de contrôler efficacement."
  },
  "wrong_path_labels": ["Fausse technique", "Technique dangereuse"]
}
```

### 3. Publier le Quiz

```bash
POST /api/v1/quizzes/snowboard/1/publish/
```

### 4. Démarrer une Partie

```bash
POST /api/v1/quizzes/snowboard/1/start_game/
→ Retourne SnowboardGameSessionModel avec session.id
```

### 5. Soumettre une Réponse

```bash
POST /api/v1/quizzes/snowboard-sessions/123/submit_answer/
{
  "question_id": 1,
  "path_id": 5,
  "selected_option": "B",
  "time_taken": 45
}
→ Retourne:
{
  "is_correct": true,
  "points_earned": 100,
  "message": "Bravo! Bonne réponse! 🎉",
  "explanation": "..."
}
```

## 🔧 Configuration

### Paramètres du Quiz

| Paramètre | Défaut | Description |
|-----------|--------|-------------|
| `difficulty` | `medium` | Facile, Moyen, Difficile |
| `total_questions` | 5 | Nombre de questions |
| `time_limit_per_question` | 30 | Secondes |
| `points_per_correct_answer` | 100 | Points |

## 🚀 Fonctionnalités Futures

- [ ] Son et effets sonores
- [ ] Animations de particules (neige)
- [ ] Classement/Leaderboard
- [ ] Débloquer des costumes
- [ ] Mode multijoueur
- [ ] Génération IA de questions
- [ ] Statistiques détaillées par utilisateur
- [ ] Badges et récompenses

## 📊 Statistiques de Session

```
GET /api/v1/quizzes/snowboard-sessions/123/stats/
→ 
{
  "score": 400,
  "total_possible": 500,
  "accuracy": "80.0%",
  "questions_answered": 5,
  "correct_answers": 4
}
```

## 🛠️ Installation et Lancement

### Backend
```bash
cd backend
python manage.py migrate quizzes
python manage.py runserver
```

### Frontend
```bash
cd frontend
flutter pub get
flutter run --dart-define=API_BASE_URL=http://192.168.88.84:8000/api/v1
```

## 🎯 Prochaines Étapes

1. ✅ Créer un quiz via Django admin
2. ✅ Publier le quiz
3. ✅ Naviguer vers "Snowboard Quiz Adventure" dans l'app
4. ✅ Sélectionner un quiz et jouer!

Profitez du jeu! 🏂❄️
