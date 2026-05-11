#!/usr/bin/env python
"""Script pour réinitialiser les mots de passe des utilisateurs"""
import os
import django

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')
django.setup()

from django.contrib.auth import get_user_model

User = get_user_model()

# Mots de passe pour chaque utilisateur
users_passwords = {
    "Ericsson": "Ericsson123",
    "Ericssonish": "Ericssonish123",
    "bourik": "Bourik123",
}

print("=== Réinitialisation des mots de passe ===\n")

for username, new_password in users_passwords.items():
    try:
        user = User.objects.get(username=username)
        user.set_password(new_password)
        user.save()
        print(f"✓ {username}: mot de passe réinitialisé à '{new_password}'")
    except User.DoesNotExist:
        print(f"❌ {username}: utilisateur non trouvé")
    except Exception as e:
        print(f"❌ {username}: erreur - {e}")

print("\n=== Identifiants de test ===")
print("Vous pouvez maintenant vous connecter avec:")
for username in users_passwords.keys():
    print(f"  - Username: {username}")
    print(f"    Password: {users_passwords[username]}\n")
