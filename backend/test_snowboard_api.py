"""
Test Script pour l'API Snowboard Quiz Adventure
Utilisation: python test_snowboard_api.py
"""

import requests
import json
import time
from typing import Dict, Any

# Configuration
API_BASE_URL = "http://192.168.88.84:8000/api/v1"
BEARER_TOKEN = "your_token_here"  # À remplir après login

HEADERS = {
    "Content-Type": "application/json",
    "Accept": "application/json",
}

if BEARER_TOKEN != "your_token_here":
    HEADERS["Authorization"] = f"Bearer {BEARER_TOKEN}"


class SnowboardAPITester:
    def __init__(self):
        self.quiz_id = None
        self.session_id = None
        self.question_ids = []

    def test_list_quizzes(self):
        """Récupérer la liste des quiz"""
        print("\n📋 TEST: Récupérer les quiz Snowboard...")
        response = requests.get(f"{API_BASE_URL}/quizzes/snowboard/", headers=HEADERS)
        print(f"Status: {response.status_code}")
        
        if response.status_code == 200:
            quizzes = response.json()
            print(f"✅ {len(quizzes)} quiz trouvé(s)")
            if quizzes:
                for q in quizzes[:3]:  # Afficher les 3 premiers
                    print(f"  - ID: {q['id']}, Titre: {q['title']}, Difficultés: {q['difficulty']}")
                return quizzes[0]['id']
        else:
            print(f"❌ Erreur: {response.text}")
        return None

    def test_get_quiz_details(self, quiz_id: int):
        """Récupérer les détails d'un quiz avec ses questions"""
        print(f"\n📖 TEST: Récupérer détails du quiz {quiz_id}...")
        response = requests.get(f"{API_BASE_URL}/quizzes/snowboard/{quiz_id}/", headers=HEADERS)
        print(f"Status: {response.status_code}")
        
        if response.status_code == 200:
            data = response.json()
            print(f"✅ Quiz: {data['title']}")
            print(f"   - Questions: {len(data['questions'])}")
            print(f"   - Temps par question: {data['time_limit_per_question']}s")
            print(f"   - Points par réponse: {data['points_per_correct_answer']}")
            
            if data['questions']:
                q = data['questions'][0]
                print(f"\n   Première question:")
                print(f"   - Texte: {q['text'][:60]}...")
                print(f"   - Chemins: {len(q['paths'])}")
                for p in q['paths']:
                    print(f"     * Pos {p['position']}: {p['path_type']} - {p['label']}")
            
            return data
        else:
            print(f"❌ Erreur: {response.text}")
        return None

    def test_start_game(self, quiz_id: int):
        """Démarrer une nouvelle partie"""
        print(f"\n🎮 TEST: Démarrer une partie du quiz {quiz_id}...")
        response = requests.post(
            f"{API_BASE_URL}/quizzes/snowboard/{quiz_id}/start_game/",
            headers=HEADERS,
            json={}
        )
        print(f"Status: {response.status_code}")
        
        if response.status_code == 201:
            data = response.json()
            print(f"✅ Session créée!")
            print(f"   - Session ID: {data['id']}")
            print(f"   - Score initial: {data['score']}")
            print(f"   - Statut: {data['status']}")
            return data['id']
        else:
            print(f"❌ Erreur: {response.text}")
        return None

    def test_get_next_question(self, session_id: int):
        """Récupérer la prochaine question"""
        print(f"\n❓ TEST: Récupérer prochaine question pour session {session_id}...")
        response = requests.get(
            f"{API_BASE_URL}/quizzes/snowboard-sessions/{session_id}/next_question/",
            headers=HEADERS
        )
        print(f"Status: {response.status_code}")
        
        if response.status_code == 200:
            data = response.json()
            if data.get('status') == 'quiz_completed':
                print(f"⭐ Quiz terminé!")
                print(f"Stats: {data['stats']}")
                return None
            
            print(f"✅ Question trouvée!")
            print(f"   - ID: {data['id']}")
            print(f"   - Texte: {data['text'][:60]}...")
            print(f"   - Chemins disponibles: {len(data['paths'])}")
            
            for p in data['paths']:
                has_answer = bool(p.get('answer'))
                print(f"     * Chemin {p['position']}: {p['path_type']} (Réponse: {'Oui' if has_answer else 'Non'})")
            
            return data
        else:
            print(f"❌ Erreur: {response.text}")
        return None

    def test_submit_answer(self, session_id: int, question_id: int, path_id: int, option: str):
        """Soumettre une réponse"""
        print(f"\n📤 TEST: Soumettre réponse (Option {option})...")
        response = requests.post(
            f"{API_BASE_URL}/quizzes/snowboard-sessions/{session_id}/submit_answer/",
            headers=HEADERS,
            json={
                "question_id": question_id,
                "path_id": path_id,
                "selected_option": option,
                "time_taken": 15
            }
        )
        print(f"Status: {response.status_code}")
        
        if response.status_code == 200:
            data = response.json()
            print(f"{'✅ Correct!' if data['is_correct'] else '❌ Incorrect'}")
            print(f"   - Message: {data['message']}")
            print(f"   - Points gagnés: {data['points_earned']}")
            if data.get('explanation'):
                print(f"   - Explication: {data['explanation'][:80]}...")
            return data
        else:
            print(f"❌ Erreur: {response.text}")
        return None

    def test_get_stats(self, session_id: int):
        """Récupérer les statistiques de la session"""
        print(f"\n📊 TEST: Récupérer stats de session {session_id}...")
        response = requests.get(
            f"{API_BASE_URL}/quizzes/snowboard-sessions/{session_id}/stats/",
            headers=HEADERS
        )
        print(f"Status: {response.status_code}")
        
        if response.status_code == 200:
            data = response.json()
            print(f"✅ Stats:")
            print(f"   - Score: {data['score']}/{data['total_possible']}")
            print(f"   - Précision: {data['accuracy']}")
            print(f"   - Questions répondues: {data['questions_answered']}")
            print(f"   - Bonnes réponses: {data['correct_answers']}")
            return data
        else:
            print(f"❌ Erreur: {response.text}")
        return None

    def run_full_test(self):
        """Exécuter un test complet du flux de jeu"""
        print("=" * 60)
        print("🏂 TEST COMPLET - SNOWBOARD QUIZ API 🏂")
        print("=" * 60)
        
        # 1. Récupérer les quiz
        quiz_id = self.test_list_quizzes()
        if not quiz_id:
            print("❌ Pas de quiz disponible. Créez-en un d'abord!")
            return
        
        # 2. Récupérer détails
        self.test_get_quiz_details(quiz_id)
        
        # 3. Démarrer une partie
        session_id = self.test_start_game(quiz_id)
        if not session_id:
            return
        
        # 4. Jouer 2 questions
        for i in range(2):
            print(f"\n\n{'='*40}")
            print(f"🎮 QUESTION {i+1}")
            print(f"{'='*40}")
            
            # Récupérer la question
            question = self.test_get_next_question(session_id)
            if not question:
                break
            
            # Attendre simulation de jeu
            print(f"⏳ Simulation du jeu (2s)...")
            time.sleep(2)
            
            # Trouver le chemin correct
            correct_path = None
            for p in question['paths']:
                if p['path_type'] == 'correct':
                    correct_path = p
                    break
            
            if correct_path and correct_path.get('answer'):
                # Soumettre la bonne réponse
                self.test_submit_answer(
                    session_id,
                    question['id'],
                    correct_path['id'],
                    correct_path['answer']['correct_option']
                )
            else:
                # Soumettre une mauvaise réponse (tester le chemin wrong)
                wrong_path = next((p for p in question['paths'] if p['path_type'] == 'wrong'), None)
                if wrong_path:
                    self.test_submit_answer(
                        session_id,
                        question['id'],
                        wrong_path['id'],
                        'A'
                    )
        
        # 5. Récupérer les stats finales
        self.test_get_stats(session_id)
        
        print("\n" + "=" * 60)
        print("✅ TEST COMPLET TERMINÉ!")
        print("=" * 60)


if __name__ == "__main__":
    print("""
╔════════════════════════════════════════════════════╗
║ 🏂 SNOWBOARD QUIZ API - TEST SCRIPT 🏂             ║
╠════════════════════════════════════════════════════╣
║                                                     ║
║ IMPORTANT: Avant de lancer ce test:                ║
║                                                     ║
║ 1. Vérifiez que le backend Django tourne          ║
║    python manage.py runserver 192.168.88.84:8000 ║
║                                                     ║
║ 2. Créez un quiz via ce script:                    ║
║    python manage.py shell < create_sample_snowboard_quiz.py
║                                                     ║
║ 3. Obtenez votre token JWT (login):               ║
║    POST /api/v1/auth/login/                       ║
║    Puis mettez-le dans BEARER_TOKEN ci-dessus    ║
║                                                     ║
╚════════════════════════════════════════════════════╝
    """)
    
    if BEARER_TOKEN == "your_token_here":
        print("⚠️  ATTENTION: Vous devez définir votre BEARER_TOKEN!")
        print("Voir les instructions ci-dessus.\n")
    
    tester = SnowboardAPITester()
    tester.run_full_test()
