# 🏂 Guide d'Intégration - Snowboard Quiz Adventure

## Step 1: Vérifier la structure du backend ✅

Le backend est COMPLÈTEMENT READY avec:
- ✅ Modèles Django configurés
- ✅ Migrations appliquées
- ✅ ViewSets et Sérializers
- ✅ Endpoints API fonctionnels
- ✅ Admin Django configuré

## Step 2: Créer un quiz d'exemple

```bash
cd backend

# Option 1: Via le script automatisé
python manage.py shell < create_sample_snowboard_quiz.py

# Option 2: Via Django Admin
python manage.py runserver
# → Aller sur http://localhost:8000/admin/
# → Connectez-vous avec votre compte admin
# → Créez un SnowboardQuiz manuellement
```

## Step 3: Intégrer au Frontend

### Option A: Ajouter au menu de navigation (recommandé)

Modifiez [frontend/lib/screens/dashboard_screen.dart](../lib/screens/dashboard_screen.dart):

```dart
import 'package:reviseai_live/screens/snowboard_quizzes_screen.dart';

// Dans votre widget de navigation ou menu:
ListTile(
  leading: const Icon(Icons.snowboard),
  title: const Text('Snowboard Quiz'),
  subtitle: const Text('Jeu educatif interactif'),
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SnowboardQuizzesScreen(),
      ),
    );
  },
),
```

### Option B: Ajouter comme tab indépendant

Modifiez le widget de navigation principal pour ajouter un nouvel onglet.

### Option C: Test rapide via debug

```dart
// main.dart
import 'package:reviseai_live/screens/snowboard_quizzes_screen.dart';

void main() {
  // Pour tester directement le jeu:
  runApp(
    MaterialApp(
      home: const SnowboardQuizzesScreen(),
    ),
  );
}
```

## Step 4: Configuration Flutter

### Vérifier les dépendances (pubspec.yaml)

```yaml
dependencies:
  flutter:
    sdk: flutter
  http: ^1.2.2  # ✅ Déjà présent
```

### Lancer l'app

```bash
cd frontend

# Avec URL du backend
flutter run --dart-define=API_BASE_URL=http://192.168.88.84:8000/api/v1

# Ou sur le port configuré
flutter run
```

## Step 5: Tester le flux complet

### 1. Backend

```bash
cd backend
python manage.py runserver 192.168.88.84:8000
```

Vérifier:
- ✅ http://192.168.88.84:8000/admin/ → Django Admin
- ✅ http://192.168.88.84:8000/api/v1/quizzes/snowboard/ → Liste des quiz

### 2. Frontend

```bash
cd frontend
flutter run --dart-define=API_BASE_URL=http://192.168.88.84:8000/api/v1
```

Tester le flux:
1. Naviguez vers "Snowboard Quiz"
2. Vous voyez la liste des quiz
3. Sélectionnez un quiz
4. Cliquez "Jouer maintenant"
5. Jouez une partie complète!

## Step 6: Troubleshooting

### L'app ne peut pas se connecter au backend

**Erreur:** `Connection refused` ou `Failed to connect`

**Solutions:**
1. Vérifier que Django tourne:
   ```bash
   netstat -an | grep 8000  # Windows: netstat -ano | findstr :8000
   ```

2. Vérifier l'adresse IP:
   ```bash
   ipconfig  # Prendre l'adresse IPv4
   ```

3. Modifier `API_BASE_URL` au lancement:
   ```bash
   flutter run --dart-define=API_BASE_URL=http://YOUR_IP:8000/api/v1
   ```

### La requête API retourne 404

**Erreur:** `404 Not found` sur `/quizzes/snowboard/`

**Solutions:**
1. Vérifier que les URL sont bien configurées:
   ```python
   # backend/config/urls.py
   # Vérifiez que les paths incluent les quizzes
   ```

2. Vérifier les migrations:
   ```bash
   python manage.py migrate
   python manage.py migrate quizzes
   ```

### Le quiz n'a pas de questions

**Erreur:** Quiz vide dans l'app

**Solutions:**
1. Créer des questions via le script:
   ```bash
   python manage.py shell < create_sample_snowboard_quiz.py
   ```

2. Ou via Django Admin et ajouter manuellement

## Architecture Finale

```
ReviseAI Live (Frontend)
  ├── Dashboard (accueil)
  ├── Courses
  ├── Quizzes
  └── 🏂 Snowboard Quiz ← Nouveau!
      ├── Sélection du quiz
      └── Jeu interactif
          ├── Descente pente
          ├── Sélection chemin
          └── Réponse question

Backend (API)
  ├── /auth/ (login/logout)
  ├── /courses/ (cours)
  ├── /quizzes/
  │   ├── (quizzes classiques)
  │   └── snowboard/
  │       ├── GET / (list)
  │       ├── POST / (create)
  │       ├── GET /{id}/ (detail)
  │       ├── POST /{id}/start_game/
  │       └── snowboard-sessions/
  │           ├── GET /{id}/next_question/
  │           ├── POST /{id}/submit_answer/
  │           └── GET /{id}/stats/
  └── /ai/ (IA)
```

## Fichiers Créés/Modifiés

### Backend
- ✅ `apps/quizzes/models.py` - Modèles Snowboard
- ✅ `apps/quizzes/serializers.py` - Sérializers
- ✅ `apps/quizzes/views.py` - ViewSets
- ✅ `apps/quizzes/services.py` - Logique métier
- ✅ `apps/quizzes/urls.py` - Routage
- ✅ `apps/quizzes/admin.py` - Admin
- ✅ `apps/quizzes/migrations/` - Migrations

### Frontend
- ✅ `lib/screens/snowboard_quizzes_screen.dart` - Liste et sélection
- ✅ `lib/screens/snowboard_game_screen.dart` - Jeu
- ✅ `lib/services/snowboard_game_service.dart` - API client

### Documentation & Tests
- ✅ `SNOWBOARD_QUIZ_README.md` - Documentation technique
- ✅ `create_sample_snowboard_quiz.py` - Script création
- ✅ `test_snowboard_api.py` - Tests API
- ✅ `SNOWBOARD_INTEGRATION_GUIDE.md` - Ce fichier

## 🎉 Prochaines Étapes

1. **Immédiat:**
   - Vérifier que les migrations sont appliquées
   - Créer un quiz d'exemple
   - Tester l'app Flutter

2. **Court terme:**
   - Ajouter le lien dans la navigation principale
   - Polir l'UI/UX
   - Ajouter des sons

3. **Moyen terme:**
   - Génération IA de questions
   - Leaderboard
   - Mode multijoueur
   - Badges et récompenses

## 📚 Documentation Supplémentaire

- [SNOWBOARD_QUIZ_README.md](SNOWBOARD_QUIZ_README.md) - Architecture complète
- [test_snowboard_api.py](test_snowboard_api.py) - Tests API détaillés
- [create_sample_snowboard_quiz.py](create_sample_snowboard_quiz.py) - Créer des données

## ⚠️ Attention

- L'API requiert l'authentification (Bearer token)
- Les migrations doivent être appliquées
- Le backend doit tourner sur `0.0.0.0:8000` pour être accessible depuis un téléphone

## 🆘 Support

Si vous rencontrez des problèmes:
1. Vérifiez les logs Django: `python manage.py runserver 192.168.88.84:8000 --verbosity 2`
2. Vérifiez les logs Flutter: `flutter run -v`
3. Testez l'API directement: `curl http://192.168.88.84:8000/api/v1/quizzes/snowboard/`

Bon jeu! 🏂❄️
