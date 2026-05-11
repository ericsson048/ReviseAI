#!/usr/bin/env python
import requests
import json

API_URL = "http://localhost:8000/api/v1"

users_to_test = [
    {"username": "Ericsson", "password": "Ericsson123"},
    {"username": "Ericssonish", "password": "Ericssonish123"},
    {"username": "bourik", "password": "Bourik123"},
]

print("=== Test d'authentification avec les nouveaux mots de passe ===\n")

for creds in users_to_test:
    try:
        response = requests.post(
            f"{API_URL}/auth/login/",
            json=creds,
            timeout=5
        )
        
        if response.status_code == 200:
            data = response.json()
            print(f"✓ {creds['username']}: Login réussi!")
            print(f"  Access Token: {data['access'][:50]}...\n")
        else:
            print(f"❌ {creds['username']}: Status {response.status_code}")
            print(f"  Response: {response.text}\n")
    except Exception as e:
        print(f"❌ {creds['username']}: Erreur - {e}\n")
