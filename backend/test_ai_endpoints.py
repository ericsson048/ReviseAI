#!/usr/bin/env python
"""Script de test complet pour les endpoints IA"""
import os
import django
import json
import requests
from pathlib import Path

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')
django.setup()

from django.conf import settings
from django.contrib.auth import get_user_model
from apps.courses.models import Course
from apps.ai.services.openrouter import OpenRouterClient

User = get_user_model()

print("="*60)
print("TEST DES ENDPOINTS IA - ReviseAI Live")
print("="*60)

# 1. Vérifier la configuration OpenRouter
print("\n1️⃣ VÉRIFICATION DE LA CONFIGURATION OPENROUTER")
print("-" * 60)
api_key = settings.OPENROUTER_API_KEY
print(f"✓ OPENROUTER_API_KEY: {'***' + api_key[-20:] if api_key else '❌ NON CONFIGURÉE'}")
print(f"✓ OPENROUTER_MODEL: {settings.OPENROUTER_MODEL}")
print(f"✓ OPENROUTER_BASE_URL: {settings.OPENROUTER_BASE_URL}")

if not api_key:
    print("❌ ERREUR: API KEY MANQUANTE!")
    exit(1)

# 2. Tester la connexion OpenRouter
print("\n2️⃣ TEST DE CONNEXION OPENROUTER")
print("-" * 60)
try:
    client = OpenRouterClient()
    test_response = client.chat([
        {"role": "system", "content": "Tu es un assistant d'IA utile."},
        {"role": "user", "content": "Dis juste 'OK' en une seule ligne."},
    ])
    print(f"✓ Connexion OpenRouter réussie!")
    print(f"  Réponse: {test_response[:100]}...")
except Exception as e:
    print(f"❌ Erreur de connexion OpenRouter: {e}")
    exit(1)

# 3. Vérifier les cours avec contenu
print("\n3️⃣ RECHERCHE DE COURS AVEC CONTENU EXTRAIT")
print("-" * 60)
courses = Course.objects.filter(extracted_text__isnull=False).exclude(extracted_text='')[:3]
print(f"Cours trouvés avec contenu extrait: {courses.count()}")
for course in courses:
    text_len = len(course.extracted_text) if course.extracted_text else 0
    print(f"  ✓ {course.title} (propriétaire: {course.owner.username}, texte: {text_len} chars)")

# Chercher n'importe quel cours
all_courses = Course.objects.all()[:3]
if not courses.exists() and all_courses.exists():
    print(f"\n⚠️ {all_courses.count()} cours trouvés au total (mais sans contenu extrait)")
    for course in all_courses:
        print(f"  - {course.title} (status: {course.status})")

# 4. Tester l'endpoint de chat si un cours existe
if courses.exists():
    print("\n4️⃣ TEST DE L'ENDPOINT /ai/courses/{id}/chat/")
    print("-" * 60)
    course = courses.first()
    user = course.owner
    
    # Obtenir le token - utiliser testuser
    login_response = requests.post(
        "http://localhost:8000/api/v1/auth/login/",
        json={"username": "testuser", "password": "TestPassword123!"},
        timeout=10
    )
    
    if login_response.status_code != 200:
        print(f"⚠️ Login échoué, essai avec le propriétaire du cours: {user.username}")
        # Essayer avec un autre utilisateur ou créer un token
        print(f"⚠️ Cours appartient à: {user.username}")
    else:
        token = login_response.json()['access']
        print(f"✓ Token obtenu")
        
        # Test du chat - on teste juste l'accès
        chat_response = requests.post(
            f"http://localhost:8000/api/v1/ai/courses/{course.id}/chat/",
            json={"question": "Qu'est-ce que tu as compris de ce cours?"},
            headers={"Authorization": f"Bearer {token}"},
            timeout=30
        )
        
        print(f"\nStatut de la réponse: {chat_response.status_code}")
        if chat_response.status_code == 200:
            print("✓ Endpoint /chat/ fonctionne!")
            data = chat_response.json()
            answer = data.get('answer', '')
            print(f"  Réponse IA: {answer[:200]}...")
        elif chat_response.status_code == 404:
            print(f"⚠️ Cours non trouvé (l'utilisateur n'en est pas propriétaire)")
        else:
            print(f"❌ Erreur: {chat_response.text}")
else:
    print("\n❌ AUCUN COURS AVEC CONTENU EXTRAIT")
    print("Les endpoints de chat ne peuvent pas être testés sans cours avec contenu.")
    print("Veuillez d'abord télécharger un cours.")

# 5. Tester la génération de contenu
print("\n5️⃣ RÉSUMÉ DES CAPACITÉS IA")
print("-" * 60)
print("✓ OpenRouter est correctement configuré et fonctionnel")
print("✓ Endpoints disponibles:")
print("  - POST /api/v1/ai/courses/{id}/summary/  (Générer résumé du cours)")
print("  - POST /api/v1/ai/courses/{id}/chat/     (Poser une question)")
print("\nEndpoints requièrent:")
print("  - Un JWT token valide (Authorization: Bearer <token>)")
print("  - Un cours existant avec contenu extrait")
print("  - L'utilisateur doit être propriétaire du cours")

print("\n" + "="*60)
print("✅ TEST TERMINÉ")
print("="*60)
