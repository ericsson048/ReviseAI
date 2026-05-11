#!/usr/bin/env python
"""Script pour tester directement l'endpoint JWT"""
import requests
import json

API_URL = "http://localhost:8000/api/v1"

# Test avec l'utilisateur créé
test_credentials = {
    "username": "testuser",
    "password": "TestPassword123!"
}

print("=== Test du endpoint /auth/login/ ===")
print(f"POST {API_URL}/auth/login/")
print(f"Body: {json.dumps(test_credentials, indent=2)}\n")

try:
    response = requests.post(
        f"{API_URL}/auth/login/",
        json=test_credentials,
        timeout=10
    )
    
    print(f"Status Code: {response.status_code}")
    print(f"Headers: {dict(response.headers)}")
    print(f"Response: {response.text}\n")
    
    if response.status_code == 200:
        data = response.json()
        print("✓ Login réussi!")
        print(f"Access Token: {data.get('access', '')[:50]}...")
        print(f"Refresh Token: {data.get('refresh', '')[:50]}...")
    else:
        print(f"❌ Erreur de login (Status {response.status_code})")
        
except Exception as e:
    print(f"❌ Erreur de connexion: {e}")

# Test avec un utilisateur existant
print("\n" + "="*50)
print("=== Test avec un utilisateur existant ===")
existing_user = {
    "username": "Ericsson",
    "password": "Ericsson123"  # À adapter selon le vrai mot de passe
}
print(f"Username: {existing_user['username']}")
try:
    response = requests.post(
        f"{API_URL}/auth/login/",
        json=existing_user,
        timeout=10
    )
    print(f"Status Code: {response.status_code}")
    if response.status_code == 200:
        print("✓ Login réussi!")
    else:
        print(f"Response: {response.text}")
except Exception as e:
    print(f"Erreur: {e}")
