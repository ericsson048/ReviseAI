# 🏂 SNOWBOARD QUIZ - QUICK REFERENCE CARD

## 🚀 DÉMARRAGE (3 étapes)

```bash
# 1. Démarrer le backend
cd backend
python manage.py runserver 192.168.88.84:8000

# 2. Créer un quiz d'exemple
python manage.py shell < create_sample_snowboard_quiz.py

# 3. Lancer Flutter
cd frontend
flutter run --dart-define=API_BASE_URL=http://192.168.88.84:8000/api/v1
```

## 🎮 FLUX DU JEU

```
1. 🏂 DESCENTE (2s)      → Animation snowboarder
2. 🛣️ CHOIX CHEMIN (30s)  → 3 chemins (seul bon mène à Q)
3. ❓ QUESTION (30s)      → 3 options MCQ
4. 📊 SCORE              → +100 si correct
5. ⏭️ SUIVANT             → Question n+1 ou Fin
```

## 📡 API ENDPOINTS

### Quiz Management
| Methode | Endpoint | Description |
|---------|----------|-------------|
| GET | `/quizzes/snowboard/` | Lister quiz publiés |
| GET | `/quizzes/snowboard/{id}/` | Détails quiz |
| POST | `/quizzes/snowboard/{id}/publish/` | Publier |

### Game Flow
| Methode | Endpoint | Description |
|---------|----------|-------------|
| POST | `/quizzes/snowboard/{id}/start_game/` | Démarrer partie |
| GET | `/quizzes/snowboard-sessions/{id}/next_question/` | Question suivante |
| POST | `/quizzes/snowboard-sessions/{id}/submit_answer/` | Soumettre réponse |
| GET | `/quizzes/snowboard-sessions/{id}/stats/` | Stats finales |

## 🗂️ STRUCTURE MODÈLES

```
SnowboardQuiz
├── title, description, difficulty
├── total_questions, time_limit_per_question
└── is_published

SnowboardQuestion
├── quiz (FK)
├── text, order, explanation
└── paths (3 x SnowboardPath)

SnowboardPath (3 par question)
├── question (FK)
├── position (0=left, 1=center, 2=right)
├── path_type ('correct' ou 'wrong')
└── answer (SnowboardAnswer si correct)

SnowboardAnswer (1 par bon chemin)
├── path (FK)
├── options_a, options_b, options_c
└── correct_option ('A'/'B'/'C')

SnowboardGameSession
├── quiz (FK)
├── user (FK)
├── status ('in_progress'/'completed')
├── score
└── user_answers (list)

SnowboardUserAnswer
├── session (FK)
├── question (FK)
├── selected_option, is_correct
└── points_earned
```

## 📁 FICHIERS CLÉS

### Backend
```
apps/quizzes/
├── models.py           ← 7 nouveaux modèles
├── serializers.py      ← Nested serializers
├── views.py            ← ViewSets + actions
├── services.py         ← Business logic
└── admin.py            ← Admin interface
```

### Frontend
```
lib/
├── screens/
│   ├── snowboard_quizzes_screen.dart    ← Quiz listing
│   └── snowboard_game_screen.dart       ← Game UI
└── services/
    └── snowboard_game_service.dart      ← API + models
```

## 🧪 TESTER

### Créer données
```bash
python manage.py shell < create_sample_snowboard_quiz.py
```

### Tester API
```bash
python test_snowboard_api.py
```

### Vérifier endpoints
```bash
curl http://192.168.88.84:8000/api/v1/quizzes/snowboard/
```

## 🎮 CONFIGURER UN QUIZ

### Via Admin Django
1. Aller à http://localhost:8000/admin/
2. Quizzes → Snowboard Quizzes
3. Add Quiz
4. Définir: titre, difficulté, temps, points
5. Ajouter 3 questions avec chemins

### Via API (POST /quizzes/snowboard/)
```json
{
  "title": "Mon Quiz",
  "difficulty": "easy",
  "total_questions": 5,
  "time_limit_per_question": 30,
  "points_per_correct_answer": 100
}
```

## ⚙️ PARAMÈTRES CONFIGURABLES

| Paramètre | Défaut | Type |
|-----------|--------|------|
| `difficulty` | medium | easy/medium/hard |
| `total_questions` | 5 | int |
| `time_limit_per_question` | 30 | int (secondes) |
| `points_per_correct_answer` | 100 | int |

## 🐛 TROUBLESHOOTING

### Erreur: Connection refused
```
Solution: Vérifier Django tourne
netstat -ano | findstr :8000
```

### Erreur: 404 Not found
```
Solution: Vérifier migrations appliquées
python manage.py migrate quizzes
```

### Erreur: Quiz vide
```
Solution: Créer quiz d'exemple
python manage.py shell < create_sample_snowboard_quiz.py
```

## 📊 DONNÉES EXEMPLE

### Quiz
```
"Snowboard 101 - Les Bases"
- Difficulté: easy
- 3 questions
- 30s par question
- 100 points par réponse
```

### Question 1
```
"Quel est le geste correct pour contrôler la vitesse?"
Chemin Gauche: Wrong
Chemin Centre: ✓ Correct
  Q: Option A/B/C?
  A: "Pencher en avant"
  B: "Plier les genoux" ← CORRECT
  C: "Rester rigide"
Chemin Droite: Wrong
```

## 📱 INTÉGRATION FRONTEND

Ajouter au menu principal:
```dart
import 'package:reviseai_live/screens/snowboard_quizzes_screen.dart';

ListTile(
  leading: Icon(Icons.snowboard),
  title: Text('Snowboard Quiz'),
  onTap: () => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => const SnowboardQuizzesScreen(),
    ),
  ),
),
```

## 🎯 SCORES & STATS

### Scoring
- Bonne réponse: +100 points (configurable)
- Mauvaise réponse: 0 points
- Hors délai: 0 points
- Mauvais chemin: +0, recommencer

### Statistiques Affichées
- Score final
- Questions répondues
- Bonnes réponses
- Précision (%)

## 🔗 RESSOURCES

- 📖 `SNOWBOARD_QUIZ_README.md` - Architecture technique
- 🔧 `SNOWBOARD_INTEGRATION_GUIDE.md` - Guide d'intégration
- 📋 `IMPLEMENTATION_SUMMARY.md` - Résumé complet
- 🧪 `test_snowboard_api.py` - Tests API
- 💾 `create_sample_snowboard_quiz.py` - Données test

## ✅ CHECKLIST PRE-PRODUCTION

- [ ] Migrations appliquées
- [ ] Quiz d'exemple créé
- [ ] Backend testé via curl/Postman
- [ ] Frontend compile sans erreur
- [ ] Écran de jeu accessible depuis menu
- [ ] Flux complet testable
- [ ] Scores affichés correctement
- [ ] API documentation complète

## 🎓 EXEMPLE COMPLET

### Créer un quiz de Mathématiques

```bash
# 1. Via admin Django
# 2. Créer "Algebra 101" avec 5 questions
# 3. Q1: "Résoudre x+2=5?"
#    A: x=3 ✓ (bon chemin)
#    B: x=2 (mauvais chemin)
#    C: x=7 (mauvais chemin)
# 4. Publier
# 5. Tester dans app Flutter
```

---

**Version:** v1.0
**Status:** ✅ Production Ready
**Última Actualización:** [Date]
