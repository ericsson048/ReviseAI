#!/usr/bin/env python
"""Script pour tester et debugger l'authentification"""
import os
import django
import sys

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')
django.setup()

from django.contrib.auth import get_user_model
from apps.users.models import UserProfile

User = get_user_model()

# Vérifier les utilisateurs existants
print("=== Utilisateurs existants ===")
users = User.objects.all()
if not users.exists():
    print("❌ Aucun utilisateur trouvé dans la base de données!")
else:
    for user in users:
        print(f"✓ {user.username} (email: {user.email}, is_active: {user.is_active})")

# Créer un utilisateur de test
print("\n=== Création utilisateur de test ===")
test_username = "testuser"
test_email = "test@example.com"
test_password = "TestPassword123!"

try:
    # Vérifier si l'utilisateur existe déjà
    existing_user = User.objects.filter(username=test_username).first()
    if existing_user:
        print(f"Utilisateur '{test_username}' existe déjà")
        test_user = existing_user
    else:
        test_user = User.objects.create_user(
            username=test_username,
            email=test_email,
            password=test_password
        )
        # Créer le profil utilisateur
        UserProfile.objects.create(user=test_user, role=UserProfile.Role.STUDENT)
        print(f"✓ Utilisateur '{test_username}' créé avec succès")
    
    print(f"\nVous pouvez maintenant vous connecter avec:")
    print(f"  Username: {test_username}")
    print(f"  Password: {test_password}")
    
    # Tester l'authentification
    from django.contrib.auth import authenticate
    print("\n=== Test d'authentification ===")
    auth_user = authenticate(username=test_username, password=test_password)
    if auth_user:
        print(f"✓ Authentification réussie pour {test_username}")
    else:
        print(f"❌ Échec de l'authentification")
        
except Exception as e:
    print(f"❌ Erreur: {e}")
    import traceback
    traceback.print_exc()
