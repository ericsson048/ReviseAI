#!/usr/bin/env python
"""Test complet avec le compte belamie : upload PDF + génération quiz/résumé"""
import os
import sys
import json
import urllib.request
import urllib.error

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')
import django
django.setup()

from rest_framework_simplejwt.tokens import RefreshToken
from django.contrib.auth import get_user_model

User = get_user_model()
BASE = 'http://127.0.0.1:8000/api/v1'
PDF_PATH = os.path.join(os.path.dirname(__file__), 'ishaka_original.pdf')

# ── Auth ──────────────────────────────────────────────────────────────────────
u = User.objects.get(username='belamie')
token = str(RefreshToken.for_user(u).access_token)
print(f'✅ Token OK pour belamie')

HEADERS = {
    'Authorization': f'Bearer {token}',
    'Accept': 'application/json',
}

def get(path):
    req = urllib.request.Request(f'{BASE}{path}', headers=HEADERS)
    try:
        with urllib.request.urlopen(req, timeout=15) as r:
            return r.status, json.loads(r.read())
    except urllib.error.HTTPError as e:
        return e.code, e.read()[:500].decode()

def post_json(path, body):
    data = json.dumps(body).encode()
    h = {**HEADERS, 'Content-Type': 'application/json'}
    req = urllib.request.Request(f'{BASE}{path}', data=data, headers=h, method='POST')
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            return r.status, json.loads(r.read())
    except urllib.error.HTTPError as e:
        return e.code, e.read()[:500].decode()

def upload_pdf(pdf_path, title, description=''):
    """Upload multipart/form-data"""
    boundary = 'ReviseAIBoundary2026'
    with open(pdf_path, 'rb') as f:
        file_data = f.read()

    parts = []
    parts.append(
        f'--{boundary}\r\nContent-Disposition: form-data; name="title"\r\n\r\n{title}\r\n'.encode()
    )
    parts.append(
        f'--{boundary}\r\nContent-Disposition: form-data; name="description"\r\n\r\n{description}\r\n'.encode()
    )
    parts.append(
        f'--{boundary}\r\nContent-Disposition: form-data; name="file"; filename="ishaka_original.pdf"\r\nContent-Type: application/pdf\r\n\r\n'.encode()
        + file_data
        + b'\r\n'
    )
    parts.append(f'--{boundary}--\r\n'.encode())
    body = b''.join(parts)

    h = {
        **HEADERS,
        'Content-Type': f'multipart/form-data; boundary={boundary}',
    }
    req = urllib.request.Request(f'{BASE}/courses/', data=body, headers=h, method='POST')
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            return r.status, json.loads(r.read())
    except urllib.error.HTTPError as e:
        return e.code, e.read()[:500].decode()

# ── 1. Lister les cours existants ─────────────────────────────────────────────
print('\n📚 Cours existants de belamie :')
status, data = get('/courses/')
if status == 200:
    courses = data.get('results', data) if isinstance(data, dict) else data
    for c in courses:
        print(f"  - [{c['id']}] {c['title']} | status={c['status']} | file={c.get('original_filename','')}")
else:
    print(f'  Erreur {status}: {data}')

# ── 2. Upload du PDF ──────────────────────────────────────────────────────────
print(f'\n📤 Upload de {PDF_PATH}...')
if not os.path.exists(PDF_PATH):
    print(f'  ❌ Fichier introuvable: {PDF_PATH}')
    sys.exit(1)

print(f'  Taille: {os.path.getsize(PDF_PATH):,} bytes')
status, data = upload_pdf(PDF_PATH, 'CV Ericsson Ishaka', 'CV professionnel - Développeur Full Stack')
if status in (200, 201):
    course_id = data['id']
    print(f'  ✅ Cours créé! id={course_id}, status={data["status"]}')
else:
    print(f'  ❌ Erreur upload {status}: {data}')
    # Utiliser le cours existant
    status2, data2 = get('/courses/')
    courses = data2.get('results', data2) if isinstance(data2, dict) else data2
    if courses:
        course_id = courses[0]['id']
        print(f'  ↩️  Utilisation du cours existant id={course_id}')
    else:
        sys.exit(1)

# ── 3. Attendre que l'IA traite le cours ─────────────────────────────────────
import time
print(f'\n⏳ Attente du traitement IA (cours {course_id})...')
for i in range(12):  # max 60 secondes
    time.sleep(5)
    status, data = get(f'/courses/{course_id}/')
    if status == 200:
        s = data.get('status', '?')
        kp = len(data.get('key_points', []))
        print(f'  [{i*5+5}s] status={s}, key_points={kp}')
        if s in ('ready', 'partial') and kp > 0:
            print(f'  ✅ Cours prêt!')
            break
        if s == 'failed':
            print(f'  ❌ Traitement échoué: {data.get("error_message", "")}')
            break
    else:
        print(f'  Erreur {status}')

# ── 4. Afficher le résumé généré ──────────────────────────────────────────────
print(f'\n📝 Résumé du cours {course_id}:')
status, data = get(f'/courses/{course_id}/')
if status == 200:
    print(f'  Titre: {data.get("title")}')
    print(f'  Status: {data.get("status")}')
    short = data.get('short_summary', '')
    if short:
        print(f'  Résumé court: {short[:300]}...' if len(short) > 300 else f'  Résumé court: {short}')
    kp = data.get('key_points', [])
    print(f'  Points clés ({len(kp)}):')
    for k in kp[:5]:
        print(f'    • {k[:100]}')
    fc = data.get('flashcards', [])
    print(f'  Flashcards: {len(fc)}')

# ── 5. Générer un quiz ────────────────────────────────────────────────────────
print(f'\n🎯 Génération du quiz pour le cours {course_id}...')
status, data = post_json('/quizzes/generate/', {'course_id': course_id, 'count': 5})
if status in (200, 201):
    quiz_id = data.get('id')
    questions = data.get('questions', [])
    print(f'  ✅ Quiz généré! id={quiz_id}, {len(questions)} questions')
    for i, q in enumerate(questions[:3], 1):
        print(f'\n  Q{i}: {q["text"][:120]}')
        for opt in q.get('options', [])[:3]:
            mark = '✓' if opt.get('is_correct') else ' '
            print(f'    [{mark}] {opt["text"][:80]}')
else:
    print(f'  ❌ Erreur quiz {status}: {data}')

# ── 6. Générer le résumé IA ───────────────────────────────────────────────────
print(f'\n🤖 Génération du résumé IA pour le cours {course_id}...')
status, data = post_json(f'/ai/courses/{course_id}/summary/', {})
if status in (200, 201):
    print(f'  ✅ Résumé IA généré!')
    summary = data.get('detailed_summary', data.get('summary', str(data)))
    print(f'  {summary[:400]}...' if len(str(summary)) > 400 else f'  {summary}')
else:
    print(f'  ❌ Erreur résumé {status}: {data}')

print('\n✅ Tests terminés!')
