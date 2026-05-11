#!/usr/bin/env python
"""Test des 3 endpoints corrigés : résumé IA, quiz, chat"""
import os, sys, json, urllib.request, urllib.error

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')
import django
django.setup()

from rest_framework_simplejwt.tokens import RefreshToken
from django.contrib.auth import get_user_model

User = get_user_model()
u = User.objects.get(username='belamie')
token = str(RefreshToken.for_user(u).access_token)
BASE = 'http://127.0.0.1:8000/api/v1'
H = {'Authorization': f'Bearer {token}', 'Content-Type': 'application/json', 'Accept': 'application/json'}

def post(path, body={}):
    data = json.dumps(body).encode()
    req = urllib.request.Request(f'{BASE}{path}', data=data, headers=H, method='POST')
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            return r.status, json.loads(r.read())
    except urllib.error.HTTPError as e:
        return e.code, e.read()[:400].decode()

def get(path):
    req = urllib.request.Request(f'{BASE}{path}', headers=H)
    try:
        with urllib.request.urlopen(req, timeout=15) as r:
            return r.status, json.loads(r.read())
    except urllib.error.HTTPError as e:
        return e.code, e.read()[:400].decode()

# ── TEST 1: Résumé IA ─────────────────────────────────────────────────────────
print('\n=== TEST 1: POST /ai/courses/5/summary/ ===')
s, d = post('/ai/courses/5/summary/')
print(f'Status: {s}')
if s == 200:
    print(f'  title: {d.get("title")}')
    print(f'  status: {d.get("status")}')
    short = d.get('short_summary', '')
    print(f'  short_summary: {short[:150]}{"..." if len(short)>150 else ""}')
    kp = d.get('key_points', [])
    print(f'  key_points: {len(kp)} points')
    for k in kp[:3]:
        print(f'    • {str(k)[:100]}')
    fc = d.get('flashcards', [])
    print(f'  flashcards: {len(fc)} cartes')
    print(f'  → Retourne cours complet: {"id" in d} ✅' if 'id' in d else '  → Manque "id" ❌')
else:
    print(f'  Erreur: {d}')

# ── TEST 2: Génération quiz ───────────────────────────────────────────────────
print('\n=== TEST 2: POST /quizzes/generate/ ===')
s, d = post('/quizzes/generate/', {'course_id': 5, 'count': 3})
print(f'Status: {s}')
if s in (200, 201):
    qs = d.get('questions', [])
    print(f'  {len(qs)} questions générées')
    for i, q in enumerate(qs, 1):
        print(f'  Q{i}: {q["text"][:100]}')
        correct = [o["text"] for o in q.get("options", []) if o.get("is_correct")]
        wrong = [o["text"] for o in q.get("options", []) if not o.get("is_correct")]
        print(f'    ✓ {correct[0][:80] if correct else "?"}')
        print(f'    ✗ {wrong[0][:80] if wrong else "?"}')
else:
    print(f'  Erreur: {d}')

# ── TEST 3: Chat IA ───────────────────────────────────────────────────────────
print('\n=== TEST 3: POST /ai/courses/5/chat/ ===')
s, d = post('/ai/courses/5/chat/', {'question': 'Quelles sont les competences principales de ce profil ?'})
print(f'Status: {s}')
if s == 200:
    answer = d.get('answer', '')
    print(f'  Reponse: {answer[:300]}{"..." if len(answer)>300 else ""}')
else:
    print(f'  Erreur: {d}')

# ── TEST 4: Vérifier que le cours a bien les données ─────────────────────────
print('\n=== TEST 4: GET /courses/5/ (données complètes) ===')
s, d = get('/courses/5/')
print(f'Status: {s}')
if s == 200:
    print(f'  title: {d.get("title")}')
    print(f'  status: {d.get("status")}')
    print(f'  key_points: {len(d.get("key_points", []))}')
    print(f'  flashcards: {len(d.get("flashcards", []))}')
    print(f'  short_summary: {"✅" if d.get("short_summary") else "❌ vide"}')
    print(f'  extracted_text: {"✅" if d.get("extracted_text") else "❌ vide"} ({len(d.get("extracted_text",""))} chars)')
else:
    print(f'  Erreur: {d}')

print('\n✅ Tests terminés!')
