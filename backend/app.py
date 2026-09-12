import os
from flask import Flask, jsonify, request
from flask_cors import CORS
from flask_limiter import Limiter
from flask_limiter.util import get_remote_address
from dotenv import load_dotenv
from routes.auth_routes import auth_bp
from routes.amis_routes import amis_bp
from routes.notifications_routes import notifications_bp
from routes.dames_routes import dames_bp
from routes.gode_routes import gode_bp

load_dotenv()
app = Flask(__name__)
FLASK_ENV = os.environ.get("FLASK_ENV", "development")

if FLASK_ENV == "production":
    # En prod : liste explicite des origines autorisées
    ORIGINES_AUTORISEES = os.environ.get("CORS_ORIGINS", "").split(",")
    CORS(
        app,
        origins=ORIGINES_AUTORISEES,
        methods=["GET", "POST", "OPTIONS"],
        allow_headers=["Content-Type", "Authorization", "X-App-Version"],
        max_age=86400,
    )
else:
    # En dev : on accepte tout (Flutter web change de port à chaque run)
    CORS(app)

# ── Rate limiting ─────────────────────────────────────────────
limiter = Limiter(
    key_func=get_remote_address,
    app=app,
    default_limits=["200 per day", "60 per hour"],
    storage_uri=os.environ.get("REDIS_URL", "memory://"),
)

# ── Blueprints ────────────────────────────────────────────────
app.register_blueprint(auth_bp)
app.register_blueprint(amis_bp)
app.register_blueprint(notifications_bp)
app.register_blueprint(dames_bp)
app.register_blueprint(gode_bp)

# ── Headers de sécurité ───────────────────────────────────────
@app.after_request
def ajouter_headers_securite(response):
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["X-Frame-Options"] = "DENY"
    if FLASK_ENV == "production":
        response.headers["Strict-Transport-Security"] = (
            "max-age=31536000; includeSubDomains"
        )
    response.headers["Cache-Control"] = "no-store"
    return response

# ── Health check ──────────────────────────────────────────────
@app.route("/ping", methods=["GET"])
def ping():
    return jsonify({"status": "ok", "message": "Dassbet API opérationnelle"}), 200

# ── Gestion des erreurs globales ──────────────────────────────
@app.errorhandler(404)
def not_found(_):
    return jsonify({"erreur": "Route introuvable"}), 404

@app.errorhandler(405)
def method_not_allowed(_):
    return jsonify({"erreur": "Méthode non autorisée"}), 405

@app.errorhandler(429)
def too_many_requests(_):
    return jsonify({"erreur": "Trop de tentatives. Attendez quelques secondes."}), 429

@app.errorhandler(500)
def server_error(_):
    app.logger.error("Erreur 500", exc_info=True)
    return jsonify({"erreur": "Erreur interne du serveur"}), 500

if __name__ == "__main__":
    debug = FLASK_ENV != "production"
    app.run(debug=debug, host="0.0.0.0", port=5000)