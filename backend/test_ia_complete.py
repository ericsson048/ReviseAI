#!/usr/bin/env python
"""Test complet des endpoints IA avec OpenRouter"""
import os
import django
import requests

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')
django.setup()

from django.contrib.auth import get_user_model
from apps.courses.models import Course

User = get_user_model()
API_URL = "http://localhost:8000/api/v1"

print("\n" + "="*70)
print("TEST COMPLET DES ENDPOINTS IA - ReviseAI Live")
print("="*70)

# 1. Test OpenRouter direct
print("\n1️⃣  TEST DE CONNEXION OPENROUTER (Direct)")
print("-" * 70)
try:
    from apps.ai.services.openrouter import OpenRouterClient
    client = OpenRouterClient()
    response = client.chat([
        {"role": "system", "content": "Say OK only"},
        {"role": "user", "content": "Say OK"},
    ])
    print(f"✅ OpenRouter fonctionne!")
    print(f"   Réponse: {response}")
except Exception as e:
    print(f"❌ Erreur OpenRouter: {e}")
    exit(1)

# 2. Vérifier les utilisateurs
print("\n2️⃣  UTILISATEURS ET COURSES")
print("-" * 70)
users = User.objects.all()
print(f"Utilisateurs: {users.count()}")
for user in users:
    courses = user.courses.all()
    print(f"  • {user.username}: {courses.count()} course(s)")
    for course in courses[:2]:
        status = course.status
        print(f"      - {course.title} [status: {status}]")

# 3. Tester l'authentification
print("\n3️⃣  TEST DE LOGIN")
print("-" * 70)
login_creds = {
    "username": "testuser",
    "password": "TestPassword123!"
}
login_resp = requests.post(f"{API_URL}/auth/login/", json=login_creds)
if login_resp.status_code == 200:
    token = login_resp.json()['access']
    print(f"✅ Login réussi!")
    print(f"   Token: {token[:50]}...")
else:
    print(f"❌ Login échoué: {login_resp.status_code}")
    exit(1)

# 4. Chercher un cours avec le propriétaire
print("\n4️⃣  RECHERCHE DE COURS AVEC CONTENU EXTRAIT")
print("-" * 70)
courses = Course.objects.filter(extracted_text__isnull=False).exclude(extracted_text='')
print(f"Courses avec contenu: {courses.count()}")
if courses.count() > 0:
    course = courses.first()
    print(f"✅ Course trouvée: {course.title}")
    print(f"   ID: {course.id}")
    print(f"   Propriétaire: {course.owner.username}")
    print(f"   Status: {course.status}")
    print(f"   Texte extrait: {len(course.extracted_text)} caractères")
    
    # 5. Tester le login du propriétaire
    print("\n5️⃣  LOGIN DU PROPRIÉTAIRE")
    print("-" * 70)
    owner = course.owner
    # Réinitialiser le mot de passe pour le test
    owner.set_password("TestOwner123")
    owner.save()
    
    owner_login = requests.post(
        f"{API_URL}/auth/login/",
        json={"username": owner.username, "password": "TestOwner123"}
    )
    
    if owner_login.status_code == 200:
        owner_token = owner_login.json()['access']
        print(f"✅ Login propriétaire réussi!")
        
        # 6. Tester le endpoint /chat/
        print("\n6️⃣  TEST ENDPOINT /ai/courses/{id}/chat/")
        print("-" * 70)
        chat_response = requests.post(
            f"{API_URL}/ai/courses/{course.id}/chat/",
            json={"question": "Résume ce cours en 2 phrases"},
            headers={"Authorization": f"Bearer {owner_token}"},
            timeout=60
        )
        
        print(f"Status: {chat_response.status_code}")
        if chat_response.status_code == 200:
            data = chat_response.json()
            answer = data.get('answer', '')
            print(f"✅ Endpoint /chat/ fonctionne!")
            print(f"   Réponse:\n   {answer[:300]}")
        else:
            print(f"❌ Erreur: {chat_response.text}")
        
        # 7. Tester le endpoint /summary/
        print("\n7️⃣  TEST ENDPOINT /ai/courses/{id}/summary/")
        print("-" * 70)
        summary_response = requests.post(
            f"{API_URL}/ai/courses/{course.id}/summary/",
            json={},
            headers={"Authorization": f"Bearer {owner_token}"},
            timeout=120
        )
        
        print(f"Status: {summary_response.status_code}")
        if summary_response.status_code == 200:
            print(f"✅ Endpoint /summary/ fonctionne!")
            print(f"   Réponse: {summary_response.json()}")
        else:
            print(f"❌ Erreur: {summary_response.text[:200]}")
    else:
        print(f"❌ Login propriétaire échoué")
else:
    print("❌ Aucun course avec contenu extrait trouvé")
    print("\nPour tester les endpoints de chat, vous devez:")
    print("  1. Télécharger un document via /upload-course")
    print("  2. Attendre que le statut passe à 'ready' ou 'partial'")
    print("  3. Le cours aura alors du contenu extrait")

print("\n" + "="*70)
print("✅ TESTS TERMINÉS")
print("="*70 + "\n")
