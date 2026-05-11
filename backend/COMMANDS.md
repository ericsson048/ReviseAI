# Commandes Backend

```powershell
cd "D:\app\RéviseAI\backend"
```

Créer l'environnement Python:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

Installer les dépendances:

```powershell
pip install -r requirements.txt
```

Créer le fichier d'environnement:

```powershell
copy .env.example .env
```

Créer les migrations:

```powershell
python manage.py makemigrations
```

Appliquer les migrations:

```powershell
python manage.py migrate
```

Créer un admin:

```powershell
python manage.py createsuperuser
```

Lancer l'API REST:

```powershell
python manage.py runserver
```

Lancer ASGI/WebSocket:

```powershell
daphne config.asgi:application
```

Vérifier la syntaxe Python:

```powershell
python -m compileall .
```
