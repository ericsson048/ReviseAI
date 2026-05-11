"""
Script pour créer un quiz Snowboard d'exemple avec les bonnes données.
Exécuter: python manage.py shell < create_sample_snowboard_quiz.py
"""

from django.contrib.auth import get_user_model
from apps.quizzes.models import SnowboardQuiz, SnowboardQuestion, SnowboardPath, SnowboardAnswer
from apps.quizzes.services import SnowboardQuizService

User = get_user_model()

# Récupérer ou créer un utilisateur admin
user, created = User.objects.get_or_create(
    username='admin',
    defaults={'email': 'admin@example.com', 'is_staff': True, 'is_superuser': True}
)

# Créer le service
service = SnowboardQuizService()

# Créer un quiz Snowboard
print("📝 Création du quiz Snowboard...")
quiz = service.create_snowboard_quiz(
    owner=user,
    title="Snowboard 101 - Les Bases",
    difficulty="easy",
    total_questions=3
)
print(f"✅ Quiz créé: {quiz.title} (ID: {quiz.id})")

# Ajouter Question 1
print("\n❓ Ajout Question 1...")
question_1_data = {
    "position": 0,  # Chemin gauche = correct
    "option_a": "Se pencher en avant",
    "option_b": "Plier les genoux et utiliser les bords de la planche",
    "option_c": "Rester complètement rigide",
    "correct_option": "B",
    "explanation": "Plier les genoux permet de contrôler les bords de la planche et donc la vitesse."
}
q1 = service.add_question_with_paths(
    quiz=quiz,
    question_text="Quel est le geste correct pour contrôler la vitesse en snowboard?",
    correct_path_data=question_1_data,
    wrong_path_labels=["Chemin bloqué", "Hors-piste"],
    order=0,
    explanation="Pour bien contrôler la vitesse, il faut utiliser les bords de la planche."
)
print(f"✅ Question 1 ajoutée avec 3 chemins")

# Ajouter Question 2
print("\n❓ Ajout Question 2...")
question_2_data = {
    "position": 1,  # Chemin centre = correct
    "option_a": "Les fixations",
    "option_b": "L'état de la planche et les fixations",
    "option_c": "La météo",
    "correct_option": "B",
    "explanation": "Avant de descendre, il faut vérifier l'état de la planche ET s'assurer que les fixations sont bien serrées."
}
q2 = service.add_question_with_paths(
    quiz=quiz,
    question_text="Avant de commencer une descente, qu'est-ce qu'il faut vérifier?",
    correct_path_data=question_2_data,
    wrong_path_labels=["Pente non vérifiée", "Conditions dangereuses"],
    order=1,
)
print(f"✅ Question 2 ajoutée avec 3 chemins")

# Ajouter Question 3
print("\n❓ Ajout Question 3...")
question_3_data = {
    "position": 2,  # Chemin droite = correct
    "option_a": "Vers l'avant",
    "option_b": "Vers l'arrière",
    "option_c": "Vers le bas (vers l'avant et légèrement penché)",
    "correct_option": "C",
    "explanation": "La bonne position est légèrement penchée en avant pour maintenir l'équilibre et contrôler la planche."
}
q3 = service.add_question_with_paths(
    quiz=quiz,
    question_text="Vers où doit-on pencher son corps en snowboard?",
    correct_path_data=question_3_data,
    wrong_path_labels=["Position incorrecte", "Mauvais équilibre"],
    order=2,
)
print(f"✅ Question 3 ajoutée avec 3 chemins")

# Publier le quiz
print("\n🚀 Publication du quiz...")
quiz.is_published = True
quiz.save()
print(f"✅ Quiz publié et prêt à jouer!")

print(f"""
╔════════════════════════════════════════════╗
║ 🏂 SNOWBOARD QUIZ CRÉÉ AVEC SUCCÈS 🏂      ║
╠════════════════════════════════════════════╣
║ Quiz ID: {quiz.id}                               
║ Titre: {quiz.title}
║ Questions: {quiz.total_questions}
║ Difficulté: {quiz.get_difficulty_display()}
║ Statut: {"Publié ✅" if quiz.is_published else "Brouillon"}
╚════════════════════════════════════════════╝

📱 Accédez au jeu via l'app Flutter:
   - Naviguez vers "Snowboard Quiz Adventure"
   - Sélectionnez: {quiz.title}
   - Cliquez sur "Jouer maintenant"

🎮 Mécanique:
   - Descendez la pente avec 🏂
   - Choisissez le BON chemin parmi 3 obstacles
   - Répondez à la question en 30 secondes
   - Gagnez 100 points par bonne réponse

API pour tester:
   GET  /api/v1/quizzes/snowboard/{quiz.id}/
   POST /api/v1/quizzes/snowboard/{quiz.id}/start_game/
""")
